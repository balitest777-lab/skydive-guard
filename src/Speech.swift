import Foundation
import AVFoundation
import Speech

// An installed dictation model is mandatory. Never fall back to a network recognizer.
enum LocalModel {
    static func make(_ language:Language = .ru) async -> (DictationTranscriber,SpeechAnalyzer)? {
        guard let locale=await DictationTranscriber.supportedLocale(equivalentTo:language.locale),
              await DictationTranscriber.installedLocales.contains(where:{$0.identifier==locale.identifier}) else {return nil}
        let dict=DictationTranscriber(locale:locale,contentHints:[],transcriptionOptions:[],
                                   reportingOptions:[.frequentFinalization,.volatileResults],attributeOptions:[])
        let analyzer=SpeechAnalyzer(modules:[dict])
        let context=AnalysisContext()
        context.contextualStrings=[.general:language == .en ? ["Skydive","Timer","add ten seconds","work for five minutes","how much time is left","end session","resume"] : ["Скайдайв","Таймер","добавь десять секунд","добавь 10 секунд","таймер добавь десять секунд","работай","Заверши Скайдайв","работай 10 минут","работай минуту","работай полчаса","добавь пять минут","сколько осталось времени"]]
        try? await analyzer.setContext(context)
        return (dict,analyzer)
    }
}

final class StreamConverter: @unchecked Sendable {
    private let conv:AVAudioConverter
    private let fmt:AVAudioFormat
    init?(_ from:AVAudioFormat,_ to:AVAudioFormat) {
        guard let c=AVAudioConverter(from:from,to:to) else {return nil}
        conv=c;fmt=to
    }
    func packet(_ buffer:AVAudioPCMBuffer)->AnalyzerInput? {
        let n=UInt32(ceil(Double(buffer.frameLength)*fmt.sampleRate/buffer.format.sampleRate))+16
        guard let out=AVAudioPCMBuffer(pcmFormat:fmt,frameCapacity:n) else {return nil}
        var given=false
        var err:NSError?
        let state=conv.convert(to:out,error:&err) {_,stat in
            if given {stat.pointee = .noDataNow; return nil}
            given=true
            stat.pointee = .haveData; return buffer
        }
        if state == .error || err != nil || out.frameLength == 0 {return nil}
        return AnalyzerInput(buffer:out)
    }
}

// The Bluetooth input may change format just after the engine starts.
// Keep only times of converted packets and audible input, never a recording.
final class InputPulse: @unchecked Sendable {
    private let lock=NSLock()
    private var packetAt = -100.0
    private var soundAt = -100.0
    func received(_ b:AVAudioPCMBuffer,at now:Double) {
        var sound=false
        if let p=b.floatChannelData?.pointee {
            for n in stride(from:0,to:Int(b.frameLength),by:8) where abs(p[n])>0.008 {
                sound=true
                break
            }
        }
        guard lock.try() else {return}
        packetAt=now
        if sound {soundAt=now}
        lock.unlock()
    }
    func read()->(Double,Double) {
        lock.lock();defer {lock.unlock()}
        return (packetAt,soundAt)
    }
}

struct InputHealth {
    enum Action: Equatable {case waiting,ready,restart,giveUp}
    var attemptAt:Double
    private(set) var retries=0
    private var healthySince:Double?
    init(at now:Double) {attemptAt=now}
    mutating func check(at now:Double,running:Bool,lastPacket:Double)->Action {
        if running && lastPacket>=attemptAt && now-lastPacket<1 {
            if healthySince==nil {healthySince=now}
            if now-(healthySince ?? now)>6 {retries=0}
            return .ready
        }
        healthySince=nil
        let delay=running ? 1.75:0.65
        guard now-attemptAt >= delay+0.25*Double(retries) else {return .waiting}
        guard retries<4 else {return .giveUp}
        retries+=1;attemptAt=now;return .restart
    }
}

// The input tap calls this converter serially. Recreate it on a hardware
// format change instead of assuming the initial Bluetooth rate was final.
final class PacketSource: @unchecked Sendable {
    private let format:AVAudioFormat
    private var from:AVAudioFormat?
    private var converter:StreamConverter?
    let pulse=InputPulse()
    init(_ fmt:AVAudioFormat) {format=fmt}
    func packet(_ buffer:AVAudioPCMBuffer)->AnalyzerInput? {
        guard buffer.frameLength>0,buffer.format.sampleRate>0,buffer.format.channelCount>0 else {return nil}
        if from != buffer.format {
            from=buffer.format
            converter=StreamConverter(buffer.format,format)
        }
        guard let result=converter?.packet(buffer) else {return nil}
        pulse.received(buffer,at:secondsNow())
        return result
    }
}

@MainActor final class Voice: NSObject,AVSpeechSynthesizerDelegate {
    var language:Language = .ru {
        didSet {
            guard oldValue != language else {return}
            let restart=requested
            stop()
            if restart {start()}
        }
    }
    private let speaker=AVSpeechSynthesizer()
    private var engine:AVAudioEngine?
    private var inputHealth:InputHealth?
    private var packetSource:PacketSource?
    private var captureFormat:AVAudioFormat?
    private var micLabel=""
    var signalChanged:((Bool)->Void)?
    private func micLabel(_ value:String) {
        if micLabel != value {micLabel=value;stateChanged?(value)}
    }
    private func releaseInput() {
        if let e=engine {
            e.inputNode.removeTap(onBus:0)
            e.stop()
        }
        engine=nil
        packetSource=nil
        signalChanged?(false)
    }
    private func openInput() {
        guard requested, let fmt=captureFormat,let sender=feed else {return}
        let e=AVAudioEngine()
        let input=e.inputNode
        let from=input.outputFormat(forBus:0)
        guard from.sampleRate>0,from.channelCount>0 else {return}
        let packets=PacketSource(fmt)
        packetSource=packets
        engine=e
        input.installTap(onBus:0,bufferSize:1024,format:nil,block:Self.audioHandler(packets,sender))
        e.prepare()
        do {try e.start()} catch {releaseInput()}
    }
    // Called from the main run loop, never from an audio notification thread.
    func checkInput(at now:Double) {
        guard requested, var health=inputHealth else {return}
        let (last,sound)=packetSource?.pulse.read() ?? (-100,-100)
        let action=health.check(at:now,running:engine?.isRunning==true,lastPacket:last)
        inputHealth=health
        signalChanged?(action == .ready && now-sound<0.5)
        switch action {
        case .ready: micLabel("Слушаю команды")
        case .waiting: micLabel(health.retries>0 ? "Переподключаю микрофон…":"Проверяю микрофон…")
        case .restart:
            micLabel("Переподключаю микрофон…")
            if health.retries==1,let e=engine,!e.isRunning {
                // Often Core Audio has already negotiated the new format.
                do {try e.start();return} catch {}
            }
            releaseInput()
            openInput()
        case .giveUp:
            stop()
            stateChanged?("Нет звука от микрофона. Проверьте вход.")
        }
    }
    private var analyser:SpeechAnalyzer?
    private var capture:Task<Void,Never>?
    private var feed:AsyncStream<AnalyzerInput>.Continuation?
    private var lastSpeech=(-100.0)
    private var mutedUntil=(-100.0)
    private var spokenAt=(-100.0)
    private var previous:Command?
    private var requested=false
    var isRequested:Bool {requested}
    var unrecognized:(()->Void)?
    var heard:((Command?)->Void)?
    var stateChanged:((String)->Void)?
    override init() {
        super.init()
        speaker.delegate=self
    }
    func say(_ text:String) {
        if speaker.isSpeaking {speaker.stopSpeaking(at:.immediate)}
        let msg=AVSpeechUtterance(string:text)
        msg.voice=AVSpeechSynthesisVoice(language:language.voice)
        msg.rate=0.52
        msg.volume=0.72
        mutedUntil=secondsNow()+0.4
        speaker.speak(msg)
    }
    nonisolated func speechSynthesizer(_ synthesizer:AVSpeechSynthesizer,didFinish utterance:AVSpeechUtterance) {
        Task { @MainActor [weak self] in self?.mutedUntil=secondsNow()+0.30 }
    }
    func stop() {
        requested=false
        capture?.cancel(); capture=nil
        inputHealth=nil;captureFormat=nil;micLabel=""
        releaseInput()
        feed?.finish();feed=nil
        if let a=analyser {Task {await a.cancelAndFinishNow()}}
        analyser=nil
        lastSpeech = -100; spokenAt = -100; mutedUntil = -100
        previous=nil
        if speaker.isSpeaking {speaker.stopSpeaking(at:.immediate)}
        stateChanged?("Ожидание сеанса")
    }
    func start() {
        guard !requested else {return}
        guard AVCaptureDevice.authorizationStatus(for:.audio) == .authorized else {
            stateChanged?("Нужен доступ к микрофону");return
        }
        requested=true
        stateChanged?("Запуск распознавания…")
        capture=Task { [weak self] in
            guard let self=self else {return}
            guard let (model,a)=await LocalModel.make(self.language),
                  let fmt=await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith:[model]) else {
                if !Task.isCancelled {self.stop();self.stateChanged?(self.language.text("Нет русской модели диктовки","US English dictation is not installed"))};return
            }
            if Task.isCancelled {return}
            self.analyser=a
            do {
                try await a.prepareToAnalyze(in:fmt)
                if Task.isCancelled {return}
                let (stream,sender)=AsyncStream.makeStream(of:AnalyzerInput.self,bufferingPolicy:.bufferingNewest(24))
                self.feed=sender
                try await a.start(inputSequence:stream)
                if Task.isCancelled {sender.finish();return}
                self.captureFormat=fmt
                self.inputHealth=InputHealth(at:secondsNow())
                self.micLabel("Проверяю микрофон…")
                self.openInput()
                var rejectedStart:Double?
                for try await item in model.results {
                    if Task.isCancelled {return}
                    let now=secondsNow()
                    let offset=item.range.start.seconds
                    if speaker.isSpeaking || now<mutedUntil {
                        rejectedStart=offset;continue
                    }
                    if let skipped=rejectedStart, abs(skipped-offset)<0.02 {continue}
                    let text=String(item.text.characters)
                    let c=Command.parse(text,language:self.language)
                    if !item.isFinal {
                        // Only mark that speech is being received. Never change the clock on a partial transcription.
                        if now-lastSpeech>0.8 && !text.isEmpty {self.lastSpeech=now; self.heard?(nil)}
                        continue
                    }
                    guard let c=c else {if !text.isEmpty {self.unrecognized?()};continue}
                    if previous==c && now-spokenAt<1.5 {continue}
                    previous=c;spokenAt=now
                    self.heard?(c)
                }
                if !Task.isCancelled {self.stop();self.stateChanged?("Распознавание завершено")}
            } catch {
                if !Task.isCancelled {self.stop();self.stateChanged?("Не удалось запустить голос")}
            }
        }
    }
    nonisolated private static func audioHandler(_ converter:PacketSource,_ output:AsyncStream<AnalyzerInput>.Continuation)->AVAudioNodeTapBlock {
        return { input,_ in
            if let packet=converter.packet(input) {output.yield(packet)}
        }
    }
}
