import Foundation

@main struct ModeTests {
    static func main() {
        var checks=0
        func verify(_ v:Bool) {precondition(v);checks+=1}
        var a=Snapshot()
        a.observe(role:"AXButton",description:"Expand voice input",value:"Listening")
        verify(a.voiceActive && a.hasSessionControls)
        a.observe(role:"AXButton",description:"Stop Skydive",value:"")
        verify(a.voiceActive && !a.paused)
        a.observe(role:"AXStaticText",description:"Usage",value:"Paused at 59% weekly usage")
        verify(!a.voiceActive && a.paused)
        var b=Snapshot()
        b.observe(role:"AXButton",description:"Expand voice input",value:"Working")
        verify(!b.voiceActive && b.working)
        var c=Snapshot()
        c.observe(role:"AXButton",description:"Cancel voice connection",value:"Starting voice…")
        verify(c.connecting && !c.voiceActive)
        var d=Snapshot()
        d.observe(role:"AXButton",description:"Speak to Skydive",value:"")
        verify(d.hasSessionControls && !d.voiceActive)
        d.observe(role:"AXButton",description:"Mute microphone",value:"")
        verify(d.voiceActive)
        var e=Snapshot()
        e.observe(role:"AXStaticText",description:"",value:"Listening")
        verify(!e.voiceActive && !e.paused)
        e.observe(role:"AXButton",description:"Unmute microphone",value:"")
        verify(!e.voiceActive)
        var f=Snapshot()
        f.observe(role:"AXButton",description:"Mute microphone",value:"Listening")
        f.observe(role:"AXUnknown",description:"Working",value:"")
        verify(f.working && f.voiceActive)
        var g=Snapshot()
        g.observe(role:"AXUnknown",description:"",value:"",title:"Working")
        verify(g.working && !g.voiceActive)
        var h=Snapshot()
        h.observe(role:"AXStaticText",description:"",value:"Working")
        verify(!h.working)
        var launcher=Snapshot()
        launcher.observe(role:"AXButton",description:"Mute microphone",value:"Listening")
        launcher.observe(role:"AXStaticText",description:"",value:"Working")
        verify(launcher.working && launcher.voiceActive)
        h.observe(role:"AXUnknown",description:"",value:"Not working")
        verify(!h.working)
        h.observe(role:"AXProgressIndicator",description:"",value:"Работаю")
        verify(h.working)
        // A visible launcher never starts a countdown, even if left open past the limit.
        var detector=StartDetector()
        var idle=Snapshot()
        idle.observe(role:"AXButton",description:"Speak to Skydive",value:"")
        idle.draft=true;idle.flag = .done
        for second in 0...100 {
            verify(detector.update(idle,input:second<13,at:Double(second)) == .wait)
        }
        verify(detector.update(b,input:false,at:101) == .work)
        verify(detector.update(c,input:true,at:102) == .wait)
        verify(detector.update(c,input:true,at:109) == .wait)
        verify(detector.update(a,input:true,at:110) == .wait)
        verify(detector.update(d,input:false,at:111) == .voice)
        verify(detector.update(e,input:true,at:112) == .wait)
        verify(detector.update(Snapshot(),input:true,at:113) == .wait)
        verify(detector.update(Snapshot(),input:false,at:113.25) == .wait)
        verify(detector.update(Snapshot(),input:true,at:114) == .wait)
        verify(detector.update(Snapshot(),input:true,at:114.75) == .wait)
        verify(detector.update(Snapshot(),input:true,at:115) == .voice)
        h.observe(role:"AXButton",description:"Speak to Skydive",value:"")
        verify(h.working)
        var later=Snapshot()
        later.observe(role:"AXStaticText",description:"",value:"Working")
        verify(detector.update(later,input:false,at:120) == .wait)
        later.observe(role:"AXButton",description:"Speak to Skydive",value:"")
        verify(detector.update(later,input:false,at:121) == .work)
        var ru=Snapshot()
        ru.observe(role:"AXButton",description:"Включить микрофон",value:"")
        verify(detector.update(ru,input:false,at:122) == .wait)
        ru.observe(role:"AXButton",description:"Развернуть голосовой ввод",value:"Слушаю")
        verify(detector.update(ru,input:false,at:123) == .voice)
        var preview=StartDetector()
        for second in 0..<40 {
            verify(preview.update(Snapshot(),input:false,at:Double(second)) == .wait)
        }
        verify(preview.update(d,input:true,at:40) == .voice)
        var session=Session(now:40,seconds:60)
        verify(session.remaining(40)==60 && session.remaining(60)==40)
        verify(session.tick(99.9).isEmpty && session.tick(100)==[.close(.limit)])
        for lang in Language.allCases {
            for mode in [StartDetector.Signal.voice,.work] {
                var gate=StartDetector()
                var clock:Session?
                for t in 0...220 {
                    var snapshot=Snapshot()
                    if t<40 {
                        snapshot.observe(role:"AXButton",description:lang.text("Включить микрофон","Speak to Skydive"),value:"")
                        snapshot.draft=true
                    } else if mode == .work {
                        snapshot.observe(role:"AXProgressIndicator",description:lang.text("Выполняется","Working"),value:"")
                    } else {
                        snapshot.observe(role:"AXButton",description:lang.text("Развернуть голосовой ввод","Expand voice input"),value:lang.text("Слушаю","Listening"))
                    }
                    if clock == nil {
                        let activity=gate.update(snapshot,input:false,at:Double(t))
                        if t<40 {precondition(activity == .wait);continue}
                        verify(activity==mode && t==40)
                        clock=Session(now:Double(t),seconds:180)
                        clock?.language=lang
                    }
                    precondition(clock?.remaining(Double(t))==220-t)
                }
                verify(clock?.tick(220) == [.close(.limit)])
            }
        }
        print("OK RU/EN 40s idle + 180s voice and text")
        print("OK \(checks) Skydive mode checks")
    }
}
