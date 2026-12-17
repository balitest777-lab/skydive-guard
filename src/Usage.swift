import Foundation

struct RunEntry: Codable,Identifiable {
    var id=UUID()
    let date:Date // Completion date
    let duration:Int
    let reason:End
}

enum Cycle:String,CaseIterable,Codable {
    case week,month
    var component:Calendar.Component {self == .week ? .weekOfYear : .month}
}
struct Daily:Codable,Equatable {
    var seconds=0
    var sessions=0  // Number of sessions started on this local day
}

struct Usage:Codable {
    var rows=[RunEntry]()
    var days=[Int:Daily]()
    var firstRecorded:Int?
    static var calendar:Calendar {
        var c=Calendar(identifier:.gregorian)
        c.timeZone = .autoupdatingCurrent
        c.firstWeekday=2
        c.minimumDaysInFirstWeek=4
        return c
    }
    static func key(_ date:Date,_ c:Calendar)->Int {
        let d=c.dateComponents([.year,.month,.day],from:date)
        return (d.year ?? 0)*10000+(d.month ?? 0)*100+(d.day ?? 0)
    }
    static func period(_ cycle:Cycle,_ date:Date,_ shift:Int=0,_ c:Calendar=calendar)->DateInterval {
        let base=c.dateInterval(of:cycle.component,for:date)!.start
        let start=c.date(byAdding:cycle.component,value:shift,to:base)!
        let end=c.date(byAdding:cycle.component,value:1,to:start)!
        return DateInterval(start:start,end:end)
    }
    static func archiveStart(_ now:Date,_ c:Calendar=calendar)->Date {
        period(.month,now,-12,c).start
    }
    func value(_ date:Date,_ c:Calendar=calendar)->Daily {
        days[Self.key(date,c)] ?? Daily()
    }
    mutating func account(_ end:Date,_ seconds:Int,_ c:Calendar=calendar) {
        guard seconds>0, seconds <= 366*25*3600 else {return}
        // Integer seconds split at real local midnights, including 23/25-hour days.
        let stop=Date(timeIntervalSince1970:floor(end.timeIntervalSince1970))
        var cursor=stop.addingTimeInterval(-Double(seconds))
        var started=true
        while cursor<stop {
            guard let midnight=c.dateInterval(of:.day,for:cursor)?.end,midnight>cursor else {break}
            let limit=min(midnight,stop)
            let key=Self.key(cursor,c)
            if started {days[key,default:Daily()].sessions+=1;started=false}
            days[key,default:Daily()].seconds+=Int(limit.timeIntervalSince(cursor).rounded())
            firstRecorded=min(firstRecorded ?? key,key)
            cursor=limit
        }
    }
    mutating func record(_ e:RunEntry,_ c:Calendar=calendar) {
        account(e.date,e.duration,c)
        rows.insert(e,at:0)
    }
    mutating func roll(_ cycle:Cycle,_ now:Date,_ c:Calendar=calendar) {
        let cut=Self.period(cycle,now,0,c).start
        let earliest=Self.key(Self.archiveStart(now,c),c)
        rows=Array(rows.lazy.filter{$0.date>=cut}.prefix(5000))
        days=days.filter{$0.key>=earliest}
        firstRecorded=days.keys.min()
    }
    struct Bar:Identifiable {
        let start:Date
        var end:Date
        var seconds:Int
        var sessions:Int
        var id:Date {start}
    }
    func bars(_ period:DateInterval,_ c:Calendar=calendar)->[Bar] {
        let span=c.dateComponents([.day],from:period.start,to:period.end).day ?? 1
        let group=max(1,Int(ceil(Double(span)/31)))
        var date=period.start, bars=[Bar](),n=0
        while date<period.end {
            guard let next=c.date(byAdding:.day,value:1,to:date),next>date else {break}
            let day=value(date,c)
            if n%group==0 { bars.append(Bar(start:date,end:next,seconds:0,sessions:0)) }
            let i=bars.count-1
            bars[i].end=next
            bars[i].seconds+=day.seconds
            bars[i].sessions+=day.sessions
            date=next;n+=1
        }
        return bars
    }
}
