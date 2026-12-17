import Foundation
@main struct CoreTests {
static func main() {
    var count=0
    func check(_ ok: Bool, _ label: String) {
        precondition(ok, label)
        count+=1
    }
    var a=Session(now:10,seconds:60)
    check(a.tick(39.9)==[], "no prematurity")
    check(a.tick(40)==[.say("Осталось 30 секунд")],"warning")
    check(a.tick(41).isEmpty,"only one warning")
    check(a.tick(69.95).isEmpty, "end - .05")
    check(a.tick(70)==[.close(.limit)],"elapsed")
    check(a.tick(80).isEmpty,"close once")
    for (phrase,n) in [("Таймер, добавь пять секунд",5),("Таймер добавь 10 секунд",10)] {
        var trial=Session(now:0,seconds:60)
        check(Command.parse(phrase) == .add(n),"extension by seconds")
        _=trial.handle(Command.parse(phrase)!,at:15)
        check(trial.remaining(15)==45+n,"add to remainder")
        check(!trial.tick(60).contains(.close(.limit)),"survive original cutoff")
        check(trial.tick(60+Double(n)) == [.close(.limit)],"close at adjusted cutoff")
        check(Session(now:100,seconds:60).remaining(100)==60,"only the running session")
    }
    var b=Session(now:20,seconds:60)
    b.status(.need,at:25);b.status(.need,at:32)
    check(b.tick(34.99).isEmpty,"wait")
    check(b.tick(35)==[.close(.unanswered)],"wait10")
    var c=Session(now:20,seconds:60)
    c.status(.need,at:25);c.reply()
    check(c.tick(37).isEmpty && c.remaining(37)==43,"answer preserves deadline")
    _=c.handle(.add(600),at:38)
    check(c.remaining(38)==642,"extend")
    _=c.handle(.set(90),at:39)
    check(c.remaining(40)==89,"new deadline")
    _=c.handle(.unlimited,at:41,canRunToEnd:false)
    check(c.remaining(41)==88,"no signals safe")
    _=c.handle(.unlimited,at:42)
    check(c.tick(15000).isEmpty && c.end==nil,"to result")
    c.status(.need,at:15000)
    check(c.tick(15010)==[.close(.unanswered)],"timeout still on")
    for (f,r) in [(Flag.done,End.success),(.failed,.error)] {
        var x=Session(now:0,seconds:60)
        x.status(f,at:1);x.status(f,at:2)
        check(x.tick(3.99).isEmpty && x.tick(4)==[.close(r)],"finalises")
    }
    var d=Session(now:0,seconds:60)
    d.status(.need,at:55)
    check(d.tick(60)==[.close(.limit)],"first deadline wins")
    check(Flag.read("  **ЖДУ ОТВЕТА** ⚡️") == .need,"wait label")
    check(Flag.read("ГОТОВО. Три страницы.") == .done,"result")
    check(Flag.read("ОСТАНОВЛЕНО — сбой") == .failed,"error")
    check(Flag.read("Готово")==nil && Flag.read("Ответ ГОТОВО")==nil && Flag.read("ГОТОВОСТЬ")==nil,"false labels")
    for (s,r) in [("Таймер, добавь десять минут!",Command.add(600)),("Работай 10 минут",.set(600)),("заверши скай дайв",.quit),("Работай пока не закончишь",.unlimited),("Работай полчаса",.set(1800)),("Таймер сколько осталось?",.remaining),("Поработай одну минуту",.set(60)),("Таймер добавь двадцать пять минут",.add(1500)),("Таймер продли на 2 минуты",.add(120)),("таймер заверши сеанс",.quit)] {check(Command.parse(s)==r,s)}
    for s in ["Открой браузер", "Ужин через 30 минут", "Таймер, не добавляй 10 минут", "Осталось 30 секунд", "Запиши фразу работай 10 минут", "Установи 999999999999999999999 часов", "Никогда не закрывай таймер", "стоп", "Готово"] {check(Command.parse(s)==nil,s)}
    print("OK \(count) checks")
}}
