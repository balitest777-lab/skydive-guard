import Foundation

func secondsNow() -> Double {
    Double(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)) / 1_000_000_000
}

func clockText(_ t: Int) -> String {
    let n = max(0, t)
    return n >= 3600 ? String(format: "%d:%02d:%02d", n/3600, (n/60)%60, n%60)
        : String(format: "%d:%02d", n/60, n%60)
}

func spokenDuration(_ n: Int) -> String {
    func part(_ k: Int, _ a: String, _ b: String, _ c: String) -> String {
        let form = (11...14).contains(k%100) ? c : k%10 == 1 ? a : (2...4).contains(k%10) ? b : c
        return "\(k) \(form)"
    }
    let m = n/60, s = n%60
    return [m>0 ? part(m,"минута","минуты","минут") : "", s>0 || m==0 ? part(s,"секунда","секунды","секунд") : ""].filter{!$0.isEmpty}.joined(separator:" ")
}

enum Flag: String, Equatable {
    case done = "ГОТОВО", need = "ЖДУ ОТВЕТА", failed = "ОСТАНОВЛЕНО"
    static func read(_ line: String) -> Flag? {
        let first = line.trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn:"*#_•–—[]✅⏳🛑")))
        let labels:[(Flag,String)] = [(.need,Flag.need.rawValue),(.done,Flag.done.rawValue),(.failed,Flag.failed.rawValue),
          (.need,"WAITING FOR REPLY"),(.need,"AWAITING REPLY"),(.done,"DONE"),(.failed,"STOPPED")]
        for (f,label) in labels where first.hasPrefix(label) {
            let rest = first.dropFirst(label.count)
            if let c=rest.first, c.isLetter || c.isNumber {continue}
            return f
        }
        return nil
    }
}

enum Command: Equatable {
    case add(Int), set(Int), unlimited, remaining, quit, resume
    static let nums = [
        "один":1,"одна":1,"одну":1,"два":2,"две":2,"три":3,"четыре":4,"пять":5,
        "шесть":6,"семь":7,"восемь":8,"девять":9,"десять":10,"одиннадцать":11,
        "двенадцать":12,"тринадцать":13,"четырнадцать":14,"пятнадцать":15,
        "шестнадцать":16,"семнадцать":17,"восемнадцать":18,"девятнадцать":19,
        "двадцать":20,"тридцать":30,"сорок":40,"пятьдесят":50,"шестьдесят":60,
        "семьдесят":70,"восемьдесят":80,"девяносто":90,"сто":100]
    static func normalize(_ speech: String) -> String {
        speech.lowercased().replacingOccurrences(of:"ё",with:"е")
            .split(whereSeparator:{!$0.isLetter && !$0.isNumber}).joined(separator:" ")
    }
    static func parseEnglish(_ speech:String)->Command? {
        var parts=normalize(speech).split(separator:" ").map(String.init)
        if parts.first=="please" {parts.removeFirst()}
        if parts.first=="timer" {parts.removeFirst()}
        if parts.first=="please" {parts.removeFirst()}
        if parts.last=="please" {parts.removeLast()}
        switch parts.joined(separator:" ") {
        case "how much time is left","how much time is remaining","time left","how long is left","how much time left","time remaining","how much longer": return .remaining
        case "work until done","work until finished","work until you re done","keep working until done":return .unlimited
        case "resume","continue","keep going","continue working":return .resume
        case "end session","end the session","stop session","stop the session","close skydive","stop skydive","quit skydive","close sky dive","stop sky dive","quit sky dive":return .quit
        default:break
        }
        guard !parts.isEmpty else{return nil}
        let verb=parts.removeFirst(),add=["add","extend","plus"].contains(verb)
        guard add || ["set","start","work","run"].contains(verb) else{return nil}
        if parts.first=="the" || parts.starts(with:["a","timer"]) {parts.removeFirst()}
        if parts.first=="timer" {parts.removeFirst()}
        if let first=parts.first,["for","to","by","another"].contains(first) {parts.removeFirst()}
        if parts==["half","an","hour"] || parts==["half","hour"] {return add ? .add(1800):.set(1800)}
        guard let unit=parts.popLast() else{return nil}
        let mul:Int
        switch unit {
            case "sec","secs","second","seconds","s": mul=1
            case "min","mins","minute","minutes","m":mul=60
            case "hr","hrs","hour","hours","h":mul=3600
            default:return nil
        }
        let small=["zero","one","two","three","four","five","six","seven","eight","nine","ten","eleven","twelve","thirteen","fourteen","fifteen","sixteen","seventeen","eighteen","nineteen"]
        let tens=["twenty":20,"thirty":30,"forty":40,"fifty":50,"sixty":60,"seventy":70,"eighty":80,"ninety":90]
        let count:Int
        if parts==["a"] || parts==["an"] { count=1 }
        else if parts.count==1,let n=Int(parts[0]) ?? small.firstIndex(of:parts[0]) ?? tens[parts[0]] {count=n}
        else if parts.count==2,let a=tens[parts[0]],let b=small.firstIndex(of:parts[1]),(1...9).contains(b) {count=a+b}
        else {return nil}
        guard (1...7200).contains(count),(5...7200).contains(count*mul) else{return nil}
        return add ? .add(count*mul):.set(count*mul)
    }
    static func parse(_ speech: String,language:Language = .ru) -> Command? {
        if language == .en { return parseEnglish(speech) }
        var s=normalize(speech)
        if s.hasPrefix("таймер ") { s=String(s.dropFirst(7)) }
        if s.hasSuffix(" пожалуйста") {s=String(s.dropLast(" пожалуйста".count))}
        switch s {
        case "сколько осталось","сколько осталось времени","сколько времени осталось","остаток времени":return .remaining
        case "работай пока не закончишь","работай пока не сделаешь","работай до конца","работай до результата","до результата":return .unlimited
        case "стоп скайдайв","останови скайдайв","заверши скайдайв","закрой скайдайв","заверши skydive","закрой skydive","заверши скай дайв","заверши sky dive","стоп таймер","закрой таймер","заверши сеанс","останови сеанс","закрой сеанс","стоп сеанс": return .quit
        case "продолжай работу","продолжить работу","продолжай","продолжаем": return .resume
        default: break
        }
        var w=s.components(separatedBy:" ")
        guard !w.isEmpty else {return nil}
        let verb=w.removeFirst()
        let add=["продли","прибавь","добавь","добавить","еще","плюс"].contains(verb)
        guard add || ["работай","работа","работы","поработай","установи","поставь","задай"].contains(verb) else {return nil}
        if w.first=="таймер" {w.removeFirst()}
        if w.first=="на" {w.removeFirst()}
        if w.first=="еще" {w.removeFirst()}
        if w==["полчаса"] || w==["пол","часа"] {return add ? .add(1800):.set(1800)}
        guard let unit=w.popLast() else {return nil}
        let multiplier:Int
        switch unit {
        case "минут","минуты","минуту","минута","мин":multiplier=60
        case "час","часа","ч":multiplier=3600
        case "секунд","секунды","секунду","секунда","сек":multiplier=1
        default:return nil
        }
        let value:Int
        if w.isEmpty, ["минуту","секунду","час"].contains(unit) {value=1}
        else if w.count==1, let v=Int(w[0]) ?? nums[w[0]] {value=v}
        else if w.count==2, let a=nums[w[0]], let b=nums[w[1]], a>=20, a%10==0, b<10 {value=a+b}
        else {return nil}
        guard (1...7200).contains(value), (5...7200).contains(value*multiplier) else {return nil}
        return add ? .add(value*multiplier) : .set(value*multiplier)
    }
}

enum End: String, Codable {
    case idle="Ожидание ввода", limit="Время истекло", unanswered="Нет ответа", success="Готово", error="Остановлено", user="По команде", outside="Skydive закрыт", off="Защита выключена", guardQuit="Выход из Guard"
}
enum Effect: Equatable {case say(String), close(End)}
struct Session {
    var language:Language = .ru
    private func remainingText(_ seconds:Int)->String {
        if language == .ru {return "Осталось " + spokenDuration(seconds)}
        let m=seconds/60,s=seconds%60
        let minutes=m==0 ? "" : String(m)+(m==1 ? " minute":" minutes")
        let secs=s==0 && m>0 ? "" : String(s)+(s==1 ? " second":" seconds")
        return [minutes,secs,"remaining"].filter{!$0.isEmpty}.joined(separator:" ")
    }
    let start:Double
    let waitSeconds:Int
    let grace:Double
    var end:Double?
    var waiting:Double?
    var finishing:(Double,End)?
    private var warned=false
    private var closed=false
    private var lastFlag:Flag?
    init(now:Double,seconds:Int,waitSeconds:Int=10,grace:Double=3) {
        start=now; end=now+Double(seconds); self.waitSeconds=waitSeconds;self.grace=grace
    }
    func remaining(_ now:Double)->Int? {
        let d=[end,waiting,finishing?.0].compactMap{$0}.min()
        return d.map{max(0,Int(ceil($0-now)))}
    }
    mutating func status(_ flag:Flag,at now:Double) {
        if closed || flag==lastFlag {return}
        lastFlag=flag
        switch flag {
        case .need: waiting=now+Double(waitSeconds);finishing=nil
        case .done,.failed: waiting=nil;finishing=(now+grace,flag == .done ? .success:.error)
        }
    }
    mutating func reply() {waiting=nil;finishing=nil;lastFlag=nil}
    mutating func handle(_ c:Command,at now:Double,canRunToEnd:Bool=true)->[Effect] {
        guard !closed else {return []}
        if let left=remaining(now),left<=0 {return tick(now)}
        switch c {
        case .quit:closed=true;return [.close(.user)]
        case .remaining:
            if let n=remaining(now) {return [.say(remainingText(n))]}
            return [.say(language.text("Действует режим до результата","There is no time limit"))]
        case .unlimited:
            guard canRunToEnd else {return [.say(language.text("Не вижу статус задачи. Лимит сохранён.","Status unavailable. The time limit is unchanged."))]}
            end=nil;reply();return [.say(language.text("Лимит времени снят","Time limit removed"))]
        case .resume:reply();return []
        case .set(let n):end=now+Double(n)
        case .add(let n):end=max(now,end ?? now)+Double(n)
        }
        warned = (end ?? now)-now <= 30
        reply()
        return [.say(remainingText(remaining(now) ?? 0))]
    }
    mutating func tick(_ now:Double)->[Effect] {
        if closed {return []}
        if let n=remaining(now),n<=0 {
            closed=true
            if let f=finishing,now>=f.0 {return [.close(f.1)]}
            if let w=waiting,now>=w {return [.close(.unanswered)]}
            return [.close(.limit)]
        }
        if let d=end,d-now<=30,!warned,waiting==nil,finishing==nil {
            warned=true
            if d-now>3 {return [.say(remainingText(Int(ceil(d-now))))]}
        }
        return []
    }
}
