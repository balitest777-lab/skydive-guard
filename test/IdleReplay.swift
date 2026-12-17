import Foundation

// Used only by build.sh replay. Called on the serial status reader queue.
// Mirrors the order seen on Skydive 26.1213.1002518 without a real session.
enum IdleReplay {
    static var pid:pid_t = -1
    static var start=0.0
    static func view(pid:pid_t,now:Double)->Snapshot {
        precondition(Target.id=="local.guardqa.fakepanel")
        if self.pid != pid {self.pid=pid;start=now}
        let elapsed=now-start
        var s=Snapshot()
        s.readable=true
        s.observeInput(length:elapsed<2 ? 8:0)
        s.observe(role:"AXButton",description:"",value:"",title:"Stop Skydive")
        s.observe(role:"AXButton",description:"Speak to Skydive",value:"")
        if elapsed>=2 && elapsed<7 {
            s.observe(role:"AXUnknown",description:"Working",value:"")
        }
        return s
    }
}
