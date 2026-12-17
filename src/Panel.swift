import SwiftUI
import AppKit

private let ocean=Color(red:0.005,green:0.41,blue:0.375)
private let mint=Color(red:0.44,green:0.96,blue:0.82)
private let deep=Color(red:0.048,green:0.151,blue:0.20)
private let ink=Color(red:0.044,green:0.275,blue:0.273)

struct Panel:View {
    @ObservedObject var model:Monitor
    @State var page=0
    var hide:()->Void = {}
    @State private var copyFeedback=""
    @Environment(\.colorScheme) var scheme
    private var accent:Color {scheme == .dark ? mint:ocean}
    private var bodyText:Color {Color.primary.opacity(scheme == .dark ? 0.77:0.72)}
    private var lang:Language {model.language}
    private func t(_ ru:String,_ en:String)->String {lang.text(ru,en)}
    var body:some View {
        VStack(alignment:.leading,spacing:13) {
            header
            if page != 3 || !model.ready {hero}
            if !model.ready {introduction}
            else {
                HStack {
                    Picker(t("Раздел","Section"),selection:$page) {
                        Text(t("Таймер","Timer")).tag(0)
                        Text(t("Автовыход","Auto-quit")).tag(1)
                        Text(t("Голос","Voice")).tag(2)
                        Text(t("Статистика","Stats")).tag(3)
                    }.pickerStyle(.segmented).labelsHidden().controlSize(.regular)
                    Spacer(minLength:10)
                    Toggle(t("Защита","Guard"),isOn:$model.armed).toggleStyle(.switch).controlSize(.small)
                        .disabled(model.legacy)
                }
                Group {
                    switch page {
                    case 1: automation
                    case 2: phrases
                    case 3: Statistics(model:model,accent:accent)
                    default: preferences
                    }
                }.frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topLeading)
            }
            Divider()
            footer
        }
        .padding(.horizontal,22).padding(.vertical,17)
        .frame(width:Setup.width,height:Setup.height,alignment:.topLeading)
        .background(Color(nsColor:.windowBackgroundColor))
        .tint(accent)
        .environment(\.locale,lang.locale)
        .onChange(of:lang) { _,_ in copyFeedback="" }
        .onChange(of:page) { _,n in if n != 2 {model.stopVoiceTest()} }
    }
    private var header:some View {
        HStack(spacing:10) {
            Image(nsImage:NSApp.applicationIconImage).resizable().frame(width:55,height:55)
                .padding(.leading,-5).accessibilityHidden(true)
            VStack(alignment:.leading,spacing:4) {
                HStack(alignment:.firstTextBaseline,spacing:0) {
                    Text("Skydive Guard").font(.system(size:21,weight:.bold))
                    Text("_by.Sapphire").font(.system(size:16,weight:.semibold)).foregroundStyle(accent)
                }.lineLimit(1).minimumScaleFactor(0.9).accessibilityElement(children:.combine)
                HStack(spacing:0) {
                    Text(t("Таймер для Mac   ·   Skydive от ","Mac timer   ·   Skydive by "))
                    Text("OpenAI").fontWeight(.bold)
                }.font(.system(size:12.5)).foregroundStyle(bodyText)
            }
            Spacer(minLength:3)
            Picker(t("Язык приложения и голоса","App and voice language"),selection:$model.language) {
                Text("🇷🇺 RU").tag(Language.ru)
                Text("🇺🇸 EN").tag(Language.en)
            }.labelsHidden().pickerStyle(.segmented).fixedSize()
                .help(t("Интерфейс, голос и правило","Interface, voice and rule"))
        }
    }
    private var hero:some View {
        let waiting = model.ready && !model.active
        let label = !model.ready ? t("Лимит на сеанс","Session limit") : model.legacy ? t("Защита приостановлена","Guard paused") : model.local(model.title)
        let hint = !model.ready ? t("Когда время выйдет, Guard запросит выход из Skydive.","When time runs out, Guard will request that Skydive quit.") : model.legacy ? t("Завершите старые Guard и Guard Key.","Quit the older Guard and Guard Key apps first.") : model.local(model.note)
        return VStack(alignment:.leading,spacing:12) {
            HStack(spacing:15) {
                ZStack {
                    Circle().stroke(.white.opacity(0.16),lineWidth:4)
                    Circle().trim(from:0,to:max(0,min(1,model.active ? model.progress:1)))
                        .stroke(model.pending ? Color.orange : model.armed && !model.legacy ? mint:Color.gray,
                                style:StrokeStyle(lineWidth:4,lineCap:.round))
                        .rotationEffect(.degrees(-90))
                    Image(systemName:model.pending ? "bubble.left.and.bubble.right":model.active ? "timer":"hourglass")
                        .font(.system(size:22,weight:.medium))
                }.frame(width:50,height:50).accessibilityHidden(true)
                VStack(alignment:.leading,spacing:1) {
                    Text(label).font(.system(size:13,weight:.semibold)).foregroundColor(mint).lineLimit(1).minimumScaleFactor(0.86)
                    Text(model.active ? (model.left.map{clockText($0)} ?? "∞") : clockText(model.duration))
                        .font(.system(size:34,weight:.semibold,design:.rounded)).monospacedDigit()
                }
                Spacer(minLength:0)
                if model.active {
                    Button {model.command(.add(60))} label:{timerAction(t("+1 мин","+1 min"))}
                        .buttonStyle(.plain)
                        .accessibilityLabel(t("Добавить минуту","Add one minute"))
                } else if model.waitingForStart {
                    Button {model.startManually()} label:{timerAction(t("Начать отсчёт","Start timer"))}
                        .buttonStyle(.plain)
                        .help(t("Запустить только отсчёт для открытого Skydive","Start the timer for the open Skydive window"))
                } else if waiting {
                    VStack(alignment:.trailing,spacing:4) {
                        Text(t("Сегодня","Today")).font(.system(size:12)).opacity(0.82)
                        Text(clockText(model.today)).monospacedDigit().font(.system(size:17,weight:.semibold))
                    }
                } else {
                    durationPicker.colorScheme(.dark)
                }
            }
            Text(hint).font(.system(size:13)).opacity(0.94).lineLimit(2).fixedSize(horizontal:false,vertical:true)
        }.foregroundStyle(.white)
            .padding(.horizontal,19).padding(.vertical,16)
            .frame(maxWidth:.infinity,minHeight:116,alignment:.leading)
            .background(LinearGradient(colors:[deep,ink],startPoint:.leading,endPoint:.trailing),in:RoundedRectangle(cornerRadius:18))
    }
    private func timerAction(_ title:String)->some View {
        Text(title).font(.system(size:13,weight:.semibold)).foregroundStyle(deep)
            .padding(.horizontal,13).padding(.vertical,8)
            .background(mint,in:Capsule()).contentShape(Capsule())
    }
    private var durationPicker: some View {
        Picker(t("Длительность сеанса","Session length"),selection:$model.duration) {
            ForEach(Setup.durations,id:\.self) { n in Text(String(n)+t(" мин"," min")).tag(n*60) }
        }.labelsHidden().controlSize(.large).frame(width:103)
    }
    private var introduction:some View {
        VStack(alignment:.leading,spacing:15) {
            Text(t("Как начать","Getting started")).font(.system(size:16,weight:.semibold))
            detail("play.circle",t("Начните голосовой ввод в Skydive","Start voice input in Skydive"),t("Просто открыть окно недостаточно. Для текстовых задач включите «Статусы Skydive» или нажмите «Начать отсчёт».","Opening the panel alone won’t start the timer. For text tasks, enable Skydive status or click Start timer."))
            detail("timer",t("Таймер работает без инструкций","No prompt needed for the timer"),t("Он идёт и во время паузы. Микрофон и доступ к интерфейсу нужны только для дополнительных функций.","The timer keeps running during pauses. Microphone and Accessibility permissions are optional."))
            detail("checkmark.circle",t("Завершение сразу после задачи","Quit when the task is done"),t("На вкладке «Автовыход» есть готовая инструкция для Skydive. Её можно добавить позже.","The Auto-quit tab includes an optional rule you can add to Skydive later."))
            Spacer(minLength:0)
            if model.legacy {
                Label(t("Сначала завершите прежнюю версию Guard или Guard Key.","An older version is running. Quit Guard and Guard Key first."),systemImage:"exclamationmark.triangle")
                    .font(.system(size:12,weight:.medium)).fixedSize(horizontal:false,vertical:true)
            } else {
                Toggle(t("Запускать Guard при входе в систему","Start Guard at login"),isOn:$model.wantsLogin).toggleStyle(.checkbox)
            }
            HStack {
                Button(t("Выйти","Quit")){NSApp.terminate(nil)}.buttonStyle(.plain).foregroundStyle(bodyText)
                Spacer()
                Button(t("Включить таймер","Enable timer")){model.completeSetup()}
                    .tint(ocean).buttonStyle(.borderedProminent).controlSize(.large).keyboardShortcut(.defaultAction)
                    .disabled(model.legacy)
            }
        }.padding(.top,1)
    }
    private func detail(_ icon:String,_ title:String,_ text:String)->some View {
        HStack(alignment:.top,spacing:12) {
            Image(systemName:icon).font(.system(size:19,weight:.medium)).foregroundStyle(accent)
                .frame(width:34,height:34).background(accent.opacity(0.09),in:RoundedRectangle(cornerRadius:10))
                .accessibilityHidden(true)
            VStack(alignment:.leading,spacing:4) {
                Text(title).font(.system(size:14,weight:.semibold))
                Text(text).font(.system(size:12.5)).foregroundStyle(bodyText).lineSpacing(1.5).fixedSize(horizontal:false,vertical:true)
            }
        }
    }
    private var preferences:some View {
        VStack(alignment:.leading,spacing:10) {
            HStack {
                Text(model.active ? t("Лимит следующего сеанса","Next session limit") : t("Длительность сеанса","Session length")).fontWeight(.medium)
                Spacer()
                durationPicker
            }
            row(t("Предупреждать голосом за 30 секунд","Announce when 30 seconds remain"),$model.announce)
            row(t("Запускать при входе в систему","Start at login"),Binding(get:{model.login},set:{model.setLogin($0)}))
            Divider()
            permission("mic",t("Голосовые команды","Voice commands"),
                       model.micStatus == .authorized ? (model.active ? model.local(model.voiceNote):t("Микрофон во время сеанса или проверки","Microphone during sessions or voice tests")):t("Нужны микрофон и русская диктовка","Requires microphone and US English dictation"),
                       model.micStatus == .authorized,$model.voiceEnabled,model.requestMic)
            permission("text.bubble",t("Статусы Skydive","Skydive status"),
                       model.trusted ? t("Старт по задаче, 10 секунд на ответ","Start on work, 10 seconds to reply"):t("Для текстовых задач нужен «Универсальный доступ»","Text tasks need Accessibility permission"),
                       model.trusted,$model.statuses,model.requestAX)
            if !model.warning.isEmpty {
                Text(model.local(model.warning)).font(.system(size:12,weight:.medium)).fixedSize(horizontal:false,vertical:true)
            } else if model.shortcutBusy {
                Text(t("Сочетание занято. Используйте кнопку «Стоп Skydive» или таймер.","Shortcut unavailable. Use Stop Skydive or the timer.")).font(.system(size:12)).fixedSize(horizontal:false,vertical:true)
            } else {
                Text(model.active && !model.lastEvent.isEmpty ? model.local(model.lastEvent) :
                     t("Таймер идёт и на паузе. Для выхода сразу после выполнения задачи откройте «Автовыход».","The timer runs during pauses. For an earlier exit after a completed task, see Auto-quit."))
                    .font(.system(size:12.5)).foregroundStyle(bodyText).fixedSize(horizontal:false,vertical:true)
            }
        }
    }
    private func row(_ name:String,_ binding:Binding<Bool>)->some View {
        HStack {
            Text(name)
            Spacer()
            Toggle(name,isOn:binding).toggleStyle(.switch).labelsHidden().controlSize(.small)
        }.frame(minHeight:22)
    }
    private func permission(_ symbol:String,_ name:String,_ sub:String,_ allowed:Bool,_ binding:Binding<Bool>,_ action:@escaping ()->Void)->some View {
        HStack(spacing:9) {
            Image(systemName:symbol).frame(width:24).foregroundStyle(accent).font(.system(size:17)).accessibilityHidden(true)
            VStack(alignment:.leading,spacing:3) {
                Text(name).fontWeight(.medium)
                Text(sub).font(.system(size:12)).foregroundStyle(bodyText).fixedSize(horizontal:false,vertical:true)
            }
            Spacer(minLength:4)
            if !allowed {Button(t("Разрешить","Allow"),action:action).controlSize(.small).accessibilityLabel(t("Разрешить — ","Allow ")+name)}
            else {Toggle(name,isOn:binding).toggleStyle(.switch).labelsHidden().controlSize(.small)}
        }.frame(minHeight:42)
    }
    private var automation:some View {
        VStack(alignment:.leading,spacing:9) {
            row(t("Выход через 10 с ожидания после задачи","Quit after 10 seconds of idle time"),$model.idleExit)
            Text(t("Нужны «Статусы Skydive». Пустое поле бывает и при загрузке. Оставьте этот режим выключенным для долгих задач.","Requires Skydive status. The input can be empty during loading. Leave this off for longer tasks."))
                .font(.system(size:12.5)).foregroundStyle(bodyText).fixedSize(horizontal:false,vertical:true)
            Divider()
            Text(t("Правило для Skydive","Skydive instructions")).font(.system(size:14,weight:.semibold))
            Text(t("В ChatGPT откройте Настройки → Skydive → Custom instructions → Edit. Замените старое правило Guard. Остальной текст сохраните.","In ChatGPT, open Settings → Skydive → Custom instructions → Edit. Replace the old Guard rule. Keep your other instructions."))
                .font(.system(size:12.5)).foregroundStyle(bodyText).fixedSize(horizontal:false,vertical:true)
            ScrollView {
                VStack(alignment:.leading,spacing:7) {
                    ForEach(Setup.rule(lang).components(separatedBy:"\n\n"),id:\.self) { paragraph in
                        Text(verbatim:paragraph).font(.system(size:12.5)).lineSpacing(1.25)
                            .frame(maxWidth:.infinity,alignment:.leading).fixedSize(horizontal:false,vertical:true)
                    }
                }.textSelection(.enabled).padding(10)
            }.background(Color.primary.opacity(0.045),in:RoundedRectangle(cornerRadius:10))
            HStack {
                Text(copyFeedback.isEmpty ? t("Guard ничего не отправляет.","Guard sends nothing automatically.") : copyFeedback)
                    .font(.system(size:12)).foregroundStyle(bodyText).fixedSize(horizontal:false,vertical:true)
                Spacer(minLength:8)
                Button(t("Скопировать правило","Copy rule")) {
                    #if SIMULATED
                    let board=NSPasteboard.withUniqueName()
                    defer {board.releaseGlobally()}
                    #else
                    let board=NSPasteboard.general
                    #endif
                    board.clearContents()
                    let copied=board.setString(Setup.rule(lang),forType:.string)
                    #if SIMULATED
                    precondition(board.string(forType:.string)==Setup.rule(lang))
                    #endif
                    copyFeedback=copied ? t("Скопировано. Вставьте в ChatGPT.","Copied. Paste into ChatGPT.") : t("Выделите и скопируйте вручную.","Select and copy the text manually.")
                }.tint(ocean).buttonStyle(.borderedProminent)
            }
        }
    }
    private var voiceCheck:some View {
        HStack(spacing:10) {
            Button(model.testingVoice ? t("Остановить тест","Stop test"):t("Проверить голос","Test voice")) {
                model.toggleVoiceTest()
            }.disabled(model.active || model.legacy)
            VStack(alignment:.leading,spacing:3) {
                if model.testingVoice {
                    HStack(spacing:5) {
                        Image(systemName:model.inputAudible ? "waveform":"mic").foregroundStyle(accent)
                        Text(model.inputAudible ? t("Есть звук","Sound detected"):model.local(model.voiceNote)).fontWeight(.medium)
                    }
                    Text(model.testNote.isEmpty ? t("Скажите «Добавь десять секунд»","Say “Add ten seconds”"):model.testNote)
                } else if model.active {
                    Text(model.voiceEnabled ? model.local(model.voiceNote):t("Голосовые команды выключены","Voice commands off"))
                } else {
                    Text(model.testNote.isEmpty ? t("Без запуска Skydive · до 90 секунд","No Skydive session · up to 90 seconds"):model.testNote).fontWeight(.medium)
                    Text(t("Таймер и статистика не изменятся.","The timer and usage stats stay unchanged.")).foregroundStyle(bodyText)
                }
            }.font(.system(size:12)).fixedSize(horizontal:false,vertical:true)
            Spacer(minLength:0)
        }.frame(minHeight:40)
    }
    private var phrases:some View {
        VStack(alignment:.leading,spacing:8) {
            Text(t("Команды для Guard","Voice commands for Guard")).font(.system(size:15,weight:.semibold))
            Text(t("Произнесите фразу отдельно. Слово «таймер» помогает отличить её от задания для Skydive.","Say one command at a time. Start with “Timer” to distinguish it from a Skydive task."))
                .font(.system(size:12.5)).foregroundStyle(bodyText).fixedSize(horizontal:false,vertical:true)
            phrase(t("Добавь десять секунд","Add ten seconds"),t("+10 секунд","+10 seconds"))
            phrase(t("Работай пять минут","Work for five minutes"),t("5 минут заново","Reset to five minutes"))
            phrase(t("Сколько осталось?","How much time is left?"),t("Назвать остаток","Hear time remaining"))
            phrase(t("Таймер, продолжаем","Timer, resume"),t("Отменить ожидание","Cancel wait"))
            phrase(t("Таймер, заверши сеанс","Timer, end session"),t("Закрыть Skydive","Quit Skydive"))
            Divider()
            voiceCheck
            Text(t("Нужны микрофон и русская модель диктовки на Mac. Когда микрофон Skydive включён, он тоже слышит ваши слова.","Requires a microphone and the US English dictation model on this Mac. If Skydive’s microphone is on, it also hears your words."))
                .font(.system(size:12.5)).foregroundStyle(bodyText).fixedSize(horizontal:false,vertical:true)
        }
    }
    private func phrase(_ value:String,_ label:String)->some View {
        HStack {Text(t("«\(value)»","“\(value)”")).font(.system(size:13,weight:.medium));Spacer();Text(label).font(.system(size:12.5)).foregroundStyle(bodyText)}
    }
    private var footer:some View {
        HStack(alignment:.center,spacing:9) {
            VStack(alignment:.leading,spacing:3) {
                Text(t("Ошибки и отзывы — пишите нам в Instagram.","Bugs or feedback? Contact us on Instagram."))
                    .font(.system(size:12,weight:.medium)).foregroundStyle(bodyText)
                Link(destination:Setup.feedback) {
                    HStack(spacing:5) {
                        Text(verbatim:"@a.i_news_24").fontWeight(.bold)
                        Image(systemName:"arrow.up.right").font(.system(size:10,weight:.bold))
                    }.foregroundStyle(accent)
                }.accessibilityLabel(t("Написать в Instagram @a.i_news_24","Contact @a.i_news_24 on Instagram"))
                    .help(Setup.feedback.absoluteString)
            }
            Spacer(minLength:3)
            if model.ready {
                Menu {
                    Button(t("Инструкция для Guard","Installation and help")) {
                        if let url=Bundle.main.url(forResource:lang == .en ? "Guide-EN":"Guide",withExtension:"txt"){NSWorkspace.shared.open(url)}
                    }
                    Button(t("О программе","About Guard")) {
                        if let url=Bundle.main.url(forResource:lang == .en ? "About-EN":"About-RU",withExtension:"txt"){NSWorkspace.shared.open(url)}
                    }
                    Divider()
                    Button(t("Завершить Guard","Quit Guard")) {NSApp.terminate(nil)}
                } label: {Text(t("Ещё","More"))}.menuStyle(.borderlessButton).tint(accent).fixedSize()
                if model.active {
                    Button(model.language.quitTitle,role:.destructive) {
                        model.retry();model.command(.quit)
                    }.foregroundStyle(.red).controlSize(.small)
                } else {
                    Button(t("Скрыть","Hide"),action:hide).help(t("Оставить таймер в строке меню","Keep the timer in the menu bar"))
                }
            } else {
                Text("2.0  β6").foregroundStyle(bodyText).font(.system(size:12,weight:.medium))
            }
        }
    }
}
