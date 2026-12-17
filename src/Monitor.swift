import SwiftUI
import AppKit
import AVFoundation
import ApplicationServices
import ServiceManagement

@MainActor final class Monitor: ObservableObject {
    static let defaults=UserDefaults.standard
    private let shortcut = Shortcut()
    @Published private(set) var shortcutBusy=false
    @Published private(set) var legacy=Setup.legacyRunning()
    @Published private(set) var ready=false
    @Published var wantsLogin=true
    func completeSetup() {
        guard !ready else { return }
        legacy=Setup.legacyRunning()
        guard !legacy else { return }
        if wantsLogin {setLogin(true)}
        Self.defaults.set(true,forKey:"setup-v2")
        ready=true
        armed=true
    }
    private var observed:NSRunningApplication?
    private var current:Session?
    private var sensor=Voice()
    private var timer:Timer?
    private let worker=DispatchQueue(label:"local.skydive-guard.labels",qos:.utility)
    private var fetching=false
    private var lastSearch=0.0
    private var lastRead=0.0
    private var lastConfig=0.0
    private var lastToken:Int?
    private var wasTyping=false
    private var firstQuit:Double?
    private var attempts=0
    private var closingReason:End?
    private var activity:NSObjectProtocol?
    private var micUsed=false
    private var detector=StartDetector()
    private var afterWork=AfterWork()
    @Published var idleExit=false {didSet {
        Self.defaults.set(idleExit,forKey:"idleExit")
        if !idleExit {afterWork.reset()}
    }}
    @Published private(set) var waitingForStart=false
    private var panel=Snapshot()
    private var lastSnapshot=0.0
    private var currentPanel:Snapshot {
        if statuses && trusted && secondsNow()-lastSnapshot < 1.65 {return panel}
        return Snapshot()
    }
    private var listening:Bool {
        let view=currentPanel
        return !view.paused && (micUsed || view.voiceActive)
    }
    private var observedMarker=false

    private var generation=0
    private var failedQuit=false
    private let logURL:URL
    var refreshed:(()->Void)?
    @Published private(set) var usage=Usage()
    @Published private(set) var todayDate=Usage.calendar.startOfDay(for:Date())
    private var writable=true
    @Published var language:Language=Language.initial {didSet {
        stopVoiceTest()
        testNote=""
        Self.defaults.set(language.rawValue,forKey:"language")
        sensor.language=language
        current?.language=language
        refreshed?()
    }}
    @Published var reset:Cycle = .month {didSet {
        Self.defaults.set(reset.rawValue,forKey:"resetCycle")
        if oldValue != reset {rollIfNeeded(force:true)}
    }}
    var entries:[RunEntry] {usage.rows}
    func local(_ message:String)->String {language.message(message)}
    #if SIMULATED
    func demo(_ data:Usage,asOf date:Date) {usage=data;todayDate=Usage.calendar.startOfDay(for:date)}
    #endif
    @Published private(set) var title="Защита включена"
    @Published private(set) var note="Таймер ждёт начала голосового ввода или работы над задачей."
    @Published private(set) var testingVoice=false
    @Published private(set) var inputAudible=false
    @Published private(set) var testNote=""
    private var probeUntil=0.0
    private var heardSound=false
    @Published private(set) var voiceNote="Ожидание сеанса"
    @Published private(set) var lastEvent=""
    @Published private(set) var left:Int?=nil
    @Published private(set) var elapsed=0
    @Published private(set) var active=false
    @Published private(set) var pending=false
    @Published private(set) var canRead=false
    @Published private(set) var login=false
    @Published private(set) var warning=""
    @Published private(set) var trusted=AXIsProcessTrusted()
    @Published private(set) var micStatus=AVCaptureDevice.authorizationStatus(for:.audio)
    @Published var duration:Int {didSet {Self.defaults.set(duration,forKey:"defaultSeconds"); if !active {refreshed?()}}}
    @Published var voiceEnabled:Bool {didSet {
        Self.defaults.set(voiceEnabled,forKey:"voiceEnabled")
        if !voiceEnabled {stopVoiceTest();sensor.stop()} else if active {sensor.start()}
    }}
    @Published var announce:Bool {didSet {Self.defaults.set(announce,forKey:"announce")}}
    @Published var statuses:Bool { didSet {Self.defaults.set(statuses,forKey:"statuses")
        if !statuses {afterWork.reset();relimit()}}}
    @Published var armed:Bool=true {didSet {
        if ready { Self.defaults.set(armed,forKey:"armed") }
        if !armed {
            stopVoiceTest()
            if current != nil {release(.off)}
            clearObservation()
        }
        if !armed {title="Защита выключена";note="Таймер отключён до включения защиты."}
        else {title="Защита включена";note="Таймер ждёт начала голосового ввода или работы над задачей."}
        refreshed?()
    }}
    init() {
        let d=Self.defaults
        // Keep the original app identity and preferences when upgrading 1.0.
        // This never grants new macOS permissions or changes login items.
        let upgrading=d.bool(forKey:"introduced") && !d.bool(forKey:"setup-v2")
        if upgrading {
            for key in ["voiceEnabled","announce","statuses"] where d.object(forKey:key)==nil {
                d.set(true,forKey:key)
            }
            d.set(true,forKey:"setup-v2")
        }
        d.register(defaults:["idleExit":false,"defaultSeconds":Setup.defaultSeconds,"voiceEnabled":false,"announce":false,"statuses":false,"armed":true])
        language=Language(rawValue:d.string(forKey:"language") ?? "") ?? .initial
        reset=Cycle(rawValue:d.string(forKey:"resetCycle") ?? "") ?? .month
        idleExit=d.bool(forKey:"idleExit")
        ready=d.bool(forKey:"setup-v2")
        armed=d.bool(forKey:"armed")
        if !d.bool(forKey:"armed") {title="Защита выключена";note="Чтобы запустить таймер, включите защиту."}
        let span=d.integer(forKey:"defaultSeconds")
        duration=Setup.durations.map({ $0 * 60 }).contains(span) ? span:Setup.defaultSeconds
        voiceEnabled=d.bool(forKey:"voiceEnabled");announce=d.bool(forKey:"announce");statuses=d.bool(forKey:"statuses")
        #if SIMULATED
        let dir=FileManager.default.temporaryDirectory.appendingPathComponent("Guard-Tests-"+UUID().uuidString,isDirectory:true)
        #else
        let dir=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask).first!.appendingPathComponent("SkydiveGuard/Unified",isDirectory:true)
        #endif
        try? FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
        logURL=dir.appendingPathComponent("usage-v2.json")
        sensor.language=language
        var legacyFile=dir.appendingPathComponent("sessions.json")
        #if !SIMULATED
        if !FileManager.default.fileExists(atPath:legacyFile.path) {
            legacyFile=dir.deletingLastPathComponent().appendingPathComponent("sessions.json")
        }
        #endif
        do {
            if FileManager.default.fileExists(atPath:logURL.path) {
                usage=try JSONDecoder().decode(Usage.self,from:Data(contentsOf:logURL))
                rollIfNeeded(force:true)
            } else if FileManager.default.fileExists(atPath:legacyFile.path) {
                let previous=try JSONDecoder().decode([RunEntry].self,from:Data(contentsOf:legacyFile))
                for row in previous.sorted(by:{$0.date < $1.date}) {usage.record(row)}
                rollIfNeeded(force:true)
            }
        } catch {
            writable=false
            warning="Ошибка чтения журнала. Исходный файл сохранён."
        }
        #if SIMULATED
        login=false
        micStatus = .notDetermined
        trusted=false
        #if IDLE_REPLAY
        trusted=true
        statuses=true
        #endif
        #else
        login=SMAppService.mainApp.status == .enabled
        #endif
        sensor.stateChanged={ [weak self] s in self?.voiceNote=s }
        sensor.signalChanged={ [weak self] sound in
            guard let m=self,m.testingVoice else {return}
            if sound {m.heardSound=true}
            if m.inputAudible != sound {m.inputAudible=sound}
        }
        sensor.unrecognized={ [weak self] in
            guard let m=self,m.testingVoice else {return}
            m.testNote=m.language.text("Слышу речь. Повторите фразу отдельно.","Speech heard. Try the phrase on its own.")
        }
        sensor.heard={ [weak self] cmd in
            guard let m=self else {return}
            if m.testingVoice {
                m.testResult(cmd)
                return
            }
            guard m.active, m.firstQuit==nil else {return}
            if let command=cmd {m.command(command)}
            else if m.pending && m.listening {m.replied()}
        }
    }
    // Independent local check. Never attach a target, log usage or run commands.
    func toggleVoiceTest() {
        if testingVoice {stopVoiceTest();return}
        guard ready,!active,!legacy,observed==nil,Target.find()==nil else {
            testNote=language.text("Сначала закройте Skydive.","Close Skydive first.")
            return
        }
        guard micStatus == .authorized else {
            testNote=language.text("Разрешите микрофон во вкладке «Таймер».","Allow the microphone on the Timer tab.")
            return
        }
        probeUntil=secondsNow()+90
        heardSound=false
        testNote=""
        testingVoice=true
        sensor.start()
    }
    func stopVoiceTest(_ message:String="") {
        guard testingVoice else {return}
        testingVoice=false
        sensor.stop()
        inputAudible=false
        testNote=message
    }
    private func testResult(_ cmd:Command?) {
        if cmd == .add(10) {
            stopVoiceTest(language.text("Распознано · +10 секунд","Recognized · +10 seconds"))
        } else if cmd != nil {
            testNote=language.text("Другая команда. Попробуйте ещё раз.","Different command. Try again.")
        } else {
            testNote=language.text("Слышу речь…","Speech detected…")
        }
    }
    private func rollIfNeeded(force:Bool=false) {
        let now=Date()
        let today=Usage.calendar.startOfDay(for:now)
        guard force || today != todayDate else {return}
        if today != todayDate {todayDate=today}
        usage.roll(reset,now)
        guard writable else {return}
        do {try JSONEncoder().encode(usage).write(to:logURL,options:.atomic)}
        catch {warning="Не удалось записать статистику."}
    }
    var today:Int {
        usage.value(todayDate).seconds+min(elapsed,max(0,Int(Date().timeIntervalSince(todayDate))))
    }
    var liveUsage:Usage {
        var copy=usage
        if active && elapsed>0 {copy.account(Date(),elapsed)}
        return copy
    }
    var progress:Double {
        guard let remaining=left else {return 1}
        if pending {return min(1,Double(remaining)/10)}
        return Double(remaining)/Double(max(1,remaining+elapsed))
    }
    func begin() {
        guard timer == nil else { return }
        let t=Timer(timeInterval:0.25,repeats:true) { [weak self] _ in
            MainActor.assumeIsolated { self?.poll() }
        }
        timer=t;RunLoop.main.add(t,forMode:.common)
        poll()
    }
    func shutdown() {
        stopVoiceTest()
        timer?.invalidate()
        if current != nil {release(.guardQuit)}
    }
    func setLogin(_ enabled:Bool) {
        #if SIMULATED
        login=enabled
        #else
        do {
            if enabled && SMAppService.mainApp.status != .enabled {try SMAppService.mainApp.register()}
            else if !enabled {try SMAppService.mainApp.unregister()}
            warning=SMAppService.mainApp.status == .requiresApproval ? "Разрешите автозапуск в «Объектах входа»." : ""
        } catch {warning="Автозапуск не изменён. Проверьте «Объекты входа»."}
        login=SMAppService.mainApp.status == .enabled
        #endif
    }
    func requestMic() {
        #if SIMULATED
        warning="В тестовом режиме микрофон выключен."
        return
        #else
        voiceEnabled=true
        if micStatus == .notDetermined {
            AVCaptureDevice.requestAccess(for:.audio) { _ in
                Task { @MainActor in self.updatePermissions() }
            }
        } else if micStatus != .authorized {openPrivacy("Microphone")}
        #endif
    }
    func requestAX() {
        #if SIMULATED
        warning="В тестовом режиме статусы недоступны."
        return
        #else
        statuses=true
        guard !trusted else {return}
        let key=kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _=AXIsProcessTrustedWithOptions([key:true] as CFDictionary)
        openPrivacy("Accessibility")
        #endif
    }
    private func openPrivacy(_ section:String) {
        if let u=URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_"+section) {NSWorkspace.shared.open(u)}
    }
    private func updatePermissions() {
        #if !SIMULATED
        let new=AVCaptureDevice.authorizationStatus(for:.audio), ax=AXIsProcessTrusted(), autostart=SMAppService.mainApp.status == .enabled
        if new != micStatus {
            micStatus=new
            if active && voiceEnabled && firstQuit == nil && new == .authorized {sensor.start()}
            if new != .authorized {stopVoiceTest();sensor.stop()}
        }
        if ax != trusted {trusted=ax;if !ax {afterWork.reset();relimit()}}
        if login != autostart { login=autostart }
        if autostart && warning.contains("автозапуск") {warning=""}
        #endif
    }
    private func relimit() {
        guard let s=current,s.end==nil else {return}
        command(.set(duration)); lastEvent="Статус недоступен. Лимит восстановлен."
    }
    func command(_ c:Command) {
        guard var s=current,active, firstQuit==nil else {return}
        let now=secondsNow()
        afterWork.reset()
        let ok=statuses && trusted && canRead && observedMarker
        let effects=s.handle(c,at:now,canRunToEnd:ok)
        if c == .unlimited && !ok {lastEvent="Сначала нужно увидеть статус Skydive. Лимит сохранён."}
        else if c == .quit {lastEvent="Завершение по команде"}
        else if c == .resume {lastEvent="Ожидание отменено"}
        else {lastEvent=s.remaining(now).map{"Осталось " + clockText($0)} ?? "До результата"}
        current=s
        display(now)
        apply(effects,answer:c == .remaining)
    }
    func retry() {
        if failedQuit {firstQuit=nil;failedQuit=false;askQuit(.user)}
    }
    private func clearObservation() {
        generation+=1
        detector=StartDetector()
        afterWork.reset()
        observed=nil;panel=Snapshot();lastSnapshot=0;lastRead=0
        lastToken=nil;micUsed=false;canRead=false
        if waitingForStart {
            waitingForStart=false
            title="Защита включена"
            note="Таймер ждёт начала голосового ввода или работы над задачей."
            refreshed?()
        }
    }
    func startManually() {
        guard ready,armed,!legacy,waitingForStart,!active,let app=observed,
              Target.verified(app),Target.visible(app.processIdentifier) else {return}
        attach(app,now:secondsNow())
    }
    private func standby(_ visible:Bool,_ snap:Snapshot) {
        if waitingForStart != visible {waitingForStart=visible}
        let head = !visible ? "Защита включена" : snap.connecting ? "Подключение" : "Ожидаю запуска"
        let hint = !visible ? "Таймер ждёт начала голосового ввода или работы над задачей." :
            statuses && trusted ? "До начала разговора или выполнения задачи время не учитывается." :
            "Голос запустит таймер. Для текста включите «Статусы Skydive» или начните отсчёт вручную."
        if title != head || note != hint {title=head;note=hint;refreshed?()}
    }
    private func attach(_ app:NSRunningApplication,now:Double) {
        guard current==nil, ready, armed, !legacy, app === observed, !app.isTerminated else {return}
        stopVoiceTest()
        testNote=""
        waitingForStart=false
        active=true;observedMarker=false;lastEvent="";wasTyping=currentPanel.draft;generation+=1
        // Ignore any status carried over from the launcher's previous result.
        lastToken=currentPanel.signature
        detector=StartDetector()
        afterWork.reset()
        if idleExit && statuses && trusted {
            _=afterWork.update(currentPanel,input:micUsed,at:now)
        }
        current=Session(now:now,seconds:duration)
        current?.language=language
        activity=ProcessInfo.processInfo.beginActivity(options:[.userInitiatedAllowingIdleSystemSleep],reason:"Таймер Skydive")
        if voiceEnabled {sensor.start()}
        let token=generation
        let result=shortcut.enable { [weak self,weak app] in
            MainActor.assumeIsolated {
                guard let self, let app, app === self.observed, self.generation == token,
                      self.active, !app.isTerminated else {return}
                self.command(.quit)
            }
        }
        shortcutBusy = result != 0
        #if SIMULATED && SCENARIO
        SessionChecks.perform(self,shortcut,app)
        #endif
        display(now)
    }
    private func release(_ reason:End) {
        afterWork.reset()
        shortcut.disable()
        shortcutBusy=false
        let now=secondsNow()
        if let s=current {
            let seconds=max(1,Int(ceil(now-s.start)))
            usage.record(RunEntry(date:Date(),duration:seconds,reason:reason))
            rollIfNeeded(force:true)
        }
        if let task=activity {ProcessInfo.processInfo.endActivity(task)}
        activity=nil
        sensor.stop();current=nil;active=false;pending=false;left=nil;elapsed=0
        firstQuit=nil;closingReason=nil;attempts=0;failedQuit=false;generation+=1
        title="Защита включена";note="Ожидание следующего запуска Skydive."
        lastEvent=reason.rawValue
        canRead=false
        refreshed?()
    }
    private func replied() {
        afterWork.reset();current?.reply();pending=false;lastEvent="Ответ получен"
    }
    private func read(_ pid:pid_t,now:Double) {
        if fetching || now-lastRead<0.42 || !trusted || !statuses {return}
        let token=generation
        lastRead=now;fetching=true
        worker.async { [weak self] in
            #if SIMULATED && IDLE_REPLAY
            let snap=IdleReplay.view(pid:pid,now:now)
            #else
            let snap=Snapshot.from(pid:pid)
            #endif
            DispatchQueue.main.async { [weak self] in
                guard let self=self else {return}
                self.fetching=false
                guard self.generation==token, self.statuses,self.observed?.processIdentifier==pid,
                      self.ready,self.armed,!self.legacy,self.trusted,
                      self.observed?.isTerminated==false,self.firstQuit==nil else {return}
                if self.canRead != snap.readable {self.canRead=snap.readable}
                let stamp=secondsNow()
                self.panel=snap;self.lastSnapshot=stamp
                // While standing by only observe the connection/work state.
                guard self.active else {return}
                if let flag=snap.flag,let fingerprint=snap.signature,fingerprint != self.lastToken {
                    self.lastToken=fingerprint
                    self.observedMarker=true
                    self.current?.status(flag,at:stamp)
                    self.lastEvent=flag.rawValue
                }
                if self.pending && snap.draft && !self.wasTyping {self.replied()}
                self.wasTyping=snap.draft
                self.observeAfterWork(snap,at:stamp)
            }
        }
    }
    private func observeAfterWork(_ snap:Snapshot,at stamp:Double) {
        guard idleExit, trusted, statuses, active, let session=current,
              session.finishing==nil, session.waiting==nil, firstQuit==nil,
              let end=session.end, end>stamp else {afterWork.reset();return}
        if afterWork.update(snap,input:micUsed,at:stamp) {
            askQuit(.idle)
        }
    }
    private func display(_ now:Double) {
        guard let s=current else {return}
        let sec=max(0,Int(now-s.start))
        var remain=s.remaining(now)
        let idle=afterWork.deadline
        if let due=idle, let limit=remain {
            remain=min(limit,max(1,Int(ceil(due-now))))
        }
        if sec != elapsed {elapsed=sec}
        if left != remain {left=remain}
        let prompt=s.waiting != nil || idle != nil
        if pending != prompt {pending=prompt}
        var h="Сеанс начался", sub="Время до запуска не учитывается. После старта таймер идёт и на паузе."
        if failedQuit {h="Проверьте Skydive";sub="Выход не подтверждён. Завершите Skydive через Dock."}
        else if firstQuit != nil {h="Завершаю Skydive";sub="Проверяю, что приложение закрылось."}
        else if let f=s.finishing {h=f.1.rawValue;sub="Скоро закрою Skydive."}
        else if idle != nil {h="Ожидаю ввода";sub="Введите ответ или продлите таймер, чтобы не закрывать Skydive."}
        else if pending {h="Жду ответа";sub="Ответьте или продлите таймер до закрытия."}
        else if s.end==nil {h="До результата";sub="Ограничение по времени снято."}
        else if currentPanel.paused {h="Пауза Skydive";sub="Проверьте уведомление о лимите. Таймер Guard продолжает идти."}
        else if currentPanel.working {h="Выполняет задачу";sub="Skydive работает. Таймер продолжает отсчёт."}
        else if listening {h="Skydive слушает";sub="Отключите его микрофон, когда закончите диктовку."}
        else if currentPanel.connecting {h="Подключение";sub="Skydive подключает голосовой ввод."}
        else if currentPanel.hasSessionControls {h="Ожидает команду";sub="Открыто поле ввода. Таймер Guard продолжает идти."}
        if h != title {title=h}
        if sub != note {note=sub}
        refreshed?()
    }
    private func apply(_ effects:[Effect],answer:Bool=false) {
        for effect in effects {
            switch effect {
            case .say(let text):if announce || answer {sensor.say(text)}
            case .close(let reason):askQuit(reason)
            }
        }
    }
    private func askQuit(_ reason:End) {
        guard let target=observed,!target.isTerminated else {release(reason);return}
        afterWork.reset()
        firstQuit=secondsNow();closingReason=reason;attempts=1
        sensor.stop()
        _=Target.quit(target)
        display(secondsNow())
    }
    private func poll() {
        let now=secondsNow()
        if testingVoice {
            if now>=probeUntil {
                stopVoiceTest(heardSound
                    ? language.text("Проверка закончена. Команда не распознана.","Test finished. Command not recognized.")
                    : language.text("Звука не было. Проверьте микрофон.","No sound detected. Check your microphone."))
            } else if !sensor.isRequested {
                stopVoiceTest(local(voiceNote))
            } else if now-lastSearch>0.42 {
                lastSearch=now
                if Target.find() != nil {stopVoiceTest();lastSearch=0}
            }
        }
        sensor.checkInput(at:now)
        if now-lastConfig>1.5 {
            lastConfig=now
            rollIfNeeded()
            updatePermissions()
            let conflict=Setup.legacyRunning()
            if conflict != legacy {
                legacy=conflict
                if conflict {
                    stopVoiceTest()
                    if active {release(.off)}
                    clearObservation()
                }
                refreshed?()
            }
        }
        guard ready, armed, !legacy else {return}
        if let app=observed,app.isTerminated {
            if active {release(closingReason ?? .outside)}
            clearObservation()
        }
        if observed==nil && now-lastSearch>0.42 {observed=Target.find();lastSearch=now}
        guard let app=observed else {return}
        let pid=app.processIdentifier
        if let t=firstQuit {
            if now-t>1.8 && attempts==1 {attempts+=1;_=Target.quit(app)}
            if now-t>4 && !failedQuit {
                failedQuit=true
                if announce {sensor.say(language.text("Не удалось закрыть Скайдайв. Проверьте приложение.","Skydive did not close. Check the app."))}
            }
            display(now);return
        }
        micUsed=Target.mic(pid)
        if now-lastSnapshot>AfterWork.maxGap || (micUsed && afterWork.deadline != nil) {
            afterWork.reset()
        }
        read(pid,now:now)
        if current==nil {
            let visible=Target.visible(pid)
            var view=currentPanel
            #if SIMULATED && SCENARIO
            (view,micUsed)=SessionChecks.sample(self,app,visible:visible,at:now)
            #endif
            let start=detector.update(view,input:micUsed,at:now)
            guard start != .wait else {
                standby(visible,view)
                return
            }
            attach(app,now:now)
        }
        let effects=current?.tick(now) ?? []
        display(now);apply(effects)
    }
}
