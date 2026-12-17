import Foundation

enum Language:String,CaseIterable {
    case ru,en
    static var initial:Language {
        guard let code=Locale.preferredLanguages.first else {return .ru}
        return code.lowercased().hasPrefix("ru") ? .ru:.en
    }
    var locale:Locale {Locale(identifier:self == .en ? "en_US":"ru_RU")}
    var voice:String {self == .en ? "en-US":"ru-RU"}
    func text(_ ru:String,_ en:String)->String {self == .en ? en:ru}
    var quitTitle:String {text("Завершить Skydive","Quit Skydive")}
    var weekdays:[String] {self == .en ? ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"]:["Пн","Вт","Ср","Чт","Пт","Сб","Вс"]}
    func weekday(_ date:Date,_ calendar:Calendar)->String {
        weekdays[(calendar.component(.weekday,from:date)+5)%7]
    }
    func duration(_ input:Int)->String {
        let total=max(0,input)
        let parts=[(total/3600,text("ч","h")), (total/60%60,text("мин","m")), (total%60,text("с","s"))]
        return parts.filter{$0.0>0 || (total==0 && $0.1==parts[2].1)}
            .map{String($0.0)+(self == .en ? "":" ")+$0.1}.joined(separator:" ")
    }
    func shortDate(_ date:Date,year:Bool=false)->String {
        let d=DateFormatter()
        d.locale=locale;d.calendar=Usage.calendar
        d.setLocalizedDateFormatFromTemplate(year ? "yMMMd":"MMMd")
        return d.string(from:date)
    }
    func monthTitle(_ date:Date)->String {
        let d=DateFormatter()
        d.locale=locale;d.calendar=Usage.calendar
        d.dateFormat="LLLL yyyy"
        let s=d.string(from:date)
        return s.prefix(1).uppercased()+s.dropFirst()
    }
    func message(_ s:String) -> String {
        guard self == .en else {return s}
        if s.hasPrefix("Осталось ") {return String(s.dropFirst("Осталось ".count))+" left"}
        return Self.english[s] ?? s
    }
    static let english:[String:String]=[
        "Ожидание ввода":"Idle after work",
        "Ожидаю ввода":"Waiting for input",
        "Введите ответ или продлите таймер, чтобы не закрывать Skydive.":"Type a reply or extend the timer to keep Skydive open.",
        "Время истекло":"Time limit reached","Нет ответа":"No response","Готово":"Completed",
        "Остановлено":"Stopped","По команде":"Stop requested","Skydive закрыт":"Skydive closed",
        "Защита выключена":"Guard is off","Выход из Guard":"Guard quit",
        "Защита включена":"Guard is on",
        "Таймер ждёт начала голосового ввода или работы над задачей.":"Waiting for voice input or work on a task.",
        "Ожидаю запуска":"Waiting to start",
        "До начала разговора или выполнения задачи время не учитывается.":"Time before speaking or starting a task does not count.",
        "Голос запустит таймер. Для текста включите «Статусы Skydive» или начните отсчёт вручную.":"Voice starts the timer. For text, enable Skydive status or start the timer manually.",
        "Ожидание сеанса":"Waiting for a session","Ожидание следующего запуска Skydive.":"Waiting for the next Skydive session.",
        "Таймер отключён до включения защиты.":"Turn on Guard to start the timer.",
        "Чтобы запустить таймер, включите защиту.":"Turn on Guard to start the timer.",
        "Разрешите автозапуск в «Объектах входа».":"Allow Guard in System Settings → Login Items.",
        "Автозапуск не изменён. Проверьте «Объекты входа».":"Could not change login settings. Check Login Items.",
        "В тестовом режиме микрофон выключен.":"Microphone disabled in test mode.",
        "В тестовом режиме статусы недоступны.":"Status detection disabled in test mode.",
        "Статус недоступен. Лимит восстановлен.":"Status unavailable. Time limit restored.",
        "Сначала нужно увидеть статус Skydive. Лимит сохранён.":"Waiting for a Skydive status. Your limit is unchanged.",
        "Завершение по команде":"Closing on request","Ожидание отменено":"Wait canceled",
        "До результата":"Until done","Не удалось записать статистику.":"Could not save history.",
        "Ошибка чтения журнала. Исходный файл сохранён.":"Could not read history. The original file is safe.",
        "Ответ получен":"Reply received","Сеанс начался":"Session started",
        "Время до запуска не учитывается. После старта таймер идёт и на паузе.":"Time before the start is excluded. Pauses after the start count.",
        "Проверьте Skydive":"Check Skydive","Выход не подтверждён. Завершите Skydive через Dock.":"Could not confirm exit. Quit Skydive from the Dock.",
        "Завершаю Skydive":"Closing Skydive","Проверяю, что приложение закрылось.":"Checking that the app has closed.",
        "Скоро закрою Skydive.":"Skydive will close shortly.","Жду ответа":"Waiting for a reply",
        "Ответьте или продлите таймер до закрытия.":"Reply or extend the timer before it runs out.",
        "Ограничение по времени снято.":"The session has no time limit.",
        "Пауза Skydive":"Skydive paused","Проверьте уведомление о лимите. Таймер Guard продолжает идти.":"Check the usage alert. The timer is still running.",
        "Выполняет задачу":"Working","Skydive работает. Таймер продолжает отсчёт.":"Skydive is working. The timer is still running.",
        "Skydive слушает":"Skydive is listening","Отключите его микрофон, когда закончите диктовку.":"Mute the Skydive microphone after dictating.",
        "Подключение":"Connecting","Skydive подключает голосовой ввод.":"Skydive is connecting to voice.",
        "Ожидает команду":"Waiting for input","Открыто поле ввода. Таймер Guard продолжает идти.":"The input field is open. The timer is still running.",
        "Нужен доступ к микрофону":"Microphone access required","Запуск распознавания…":"Starting speech recognition…",
        "Нет модели диктовки":"US English dictation is not installed","Микрофон недоступен":"Microphone unavailable",
        "Переподключаю микрофон…":"Reconnecting microphone…",
        "Проверяю микрофон…":"Checking microphone…",
        "Нет звука от микрофона. Проверьте вход.":"No microphone input. Check your audio device.",
        "Слушаю команды":"Listening for commands","Распознавание завершено":"Speech recognition stopped",
        "Не удалось запустить голос":"Could not start voice control","ГОТОВО":"DONE","ЖДУ ОТВЕТА":"WAITING FOR REPLY","ОСТАНОВЛЕНО":"STOPPED"
    ]
}
