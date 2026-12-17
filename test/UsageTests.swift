import Foundation
@main struct UsageTests {
    static func main() throws {
        var checks=0
        func verify(_ value:Bool,_ reason:String) {
            precondition(value,reason)
            checks+=1
        }
        var c=Usage.calendar
        c.timeZone=TimeZone(identifier:"America/New_York")!
        func date(_ y:Int,_ m:Int,_ d:Int,_ hour:Int=0,_ minute:Int=0,_ s:Int=0)->Date {
            c.date(from:DateComponents(year:y,month:m,day:d,hour:hour,minute:minute,second:s))!
        }
        let mid=date(2026,9,1,0,0,20)
        var u=Usage()
        u.record(RunEntry(date:mid,duration:95,reason:.success),c)
        verify(u.value(date(2026,8,31),c)==Daily(seconds:75,sessions:1),"Month split first")
        verify(u.value(mid,c)==Daily(seconds:20,sessions:0),"Month split second")
        u.record(RunEntry(date:date(2026,9,2),duration:60,reason:.limit),c)
        verify(u.value(mid,c)==Daily(seconds:80,sessions:1),"Midnight exclusive")
        verify(u.value(date(2026,9,2),c)==Daily(),"No double count")
        u.record(RunEntry(date:date(2026,9,8,7),duration:900,reason:.user),c)
        let week=Usage.period(.week,date(2026,9,8),0,c)
        verify(Language.en.weekday(date(2026,9,1),c)=="Tue","Partial archived week")
        verify(Language.ru.weekday(date(2026,9,6),c)=="Вс","Sunday in Russian")
        verify(week.start==date(2026,9,7),"Monday")
        verify(u.bars(week,c).count==7,"Seven days")
        let september=Usage.period(.month,date(2026,9,8),0,c)
        let before=u.bars(september,c)
        verify(before.count==30,"September")
        verify(before.reduce(0){$0+$1.seconds}==980,"Monthly sum")
        let now=date(2026,9,10)
        u.roll(.week,now,c)
        verify(u.rows.count==1,"Weekly reset")
        verify(u.bars(september,c).reduce(0){$0+$1.seconds}==980,"Weekly reset preserves daily totals")
        u.roll(.month,date(2026,10,1),c)
        verify(u.rows.isEmpty,"Monthly reset")
        verify(u.value(mid,c).seconds==80,"Monthly reset preserves daily totals")
        u.roll(.month,date(2027,9,30),c)
        verify(u.days.keys.allSatisfy{$0>=20260901} && u.days.count==2,"13-month archive")
        u.roll(.month,date(2027,10,1),c)
        verify(u.days.isEmpty,"Archive expiry")
        for (a,b,h) in [(date(2026,3,8),date(2026,3,9),23),(date(2026,11,1),date(2026,11,2),25)] {
            var dst=Usage()
            dst.account(b,h*3600,c)
            verify(dst.value(a,c)==Daily(seconds:h*3600,sessions:1),"US daylight saving")
            verify(dst.days.count==1,"US one day")
        }
        verify(u.bars(Usage.period(.month,date(2024,2,12),0,c),c).count==29,"Leap year")
        var last=Usage()
        for i in 0..<365 {
            last.record(RunEntry(date:c.date(byAdding:.day,value:-i,to:date(2026,12,30,12))!,duration:33,reason:.user),c)
        }
        let group=last.bars(DateInterval(start:date(2025,12,31),end:date(2026,12,31)),c)
        verify(group.count<=31 && group.reduce(0){$0+$1.seconds}==365*33,"Custom range bucketing")
        last.roll(.month,date(2026,12,31),c)
        let data=try JSONEncoder().encode(last)
        let decoded=try JSONDecoder().decode(Usage.self,from:data)
        verify(decoded.days==last.days && decoded.rows.count==last.rows.count,"Round trip")
        verify(Usage.period(.month,date(2027,1,31),-1,c).start==date(2026,12,1),"Previous year")
        verify(last.bars(DateInterval(start:date(2026,12,30),end:date(2026,12,31)),c).first?.seconds==33,"One day")
        print("OK",checks,"period, retention, DST, month boundary and disk checks;",data.count,"bytes with 365 daily totals and",last.rows.count,"recent sessions")
        let tests:[(String,Command?)]=[("Add ten seconds",.add(10)),("Timer, add 10 seconds",.add(10)),("extend by twenty-five seconds",.add(25)),("Please add a minute",.add(60)),("Add two minutes",.add(120)),("set a timer for 10 minutes",.set(600)),("Work for five minutes",.set(300)),("set timer to half an hour",.set(1800)),("How much time is left?",.remaining),("Timer, end session",.quit),("Quit Skydive",.quit),("Timer resume",.resume),("Don't add 10 seconds",nil),("do not quit skydive",nil),("Do not end session",nil),("add 100000000000000 hours",nil),("ten seconds",nil),("stop",nil),("add one second",nil),("добавь десять секунд",nil)]
        for (phrase,expected) in tests {verify(Command.parse(phrase,language:.en)==expected,phrase)}
        verify(Command.parse("добавить 20 секунд")==Command.add(20),"infinitive")
        verify(Flag.read("DONE. Saved")==Flag.done && Flag.read("DONEGAL")==nil,"English done")
        verify(Flag.read("WAITING FOR REPLY")==Flag.need && Flag.read("STOPPED")==Flag.failed,"English statuses")
        var session=Session(now:0,seconds:60)
        session.language = .en
        verify(session.handle(.remaining,at:0)==[.say("1 minute remaining")],"Spoken English minute")
        verify(session.tick(30)==[.say("30 seconds remaining")],"English warning")
        session.language = .ru
        verify(session.remaining(30)==30 && session.handle(.remaining,at:30)==[.say("Осталось 30 секунд")],"Switch without losing time")
        print("OK",checks,"checks in total")
    }
}
