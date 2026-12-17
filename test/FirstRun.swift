import AppKit
@main struct TestFirstRun {
    @MainActor static func main() {
        precondition(Target.id == "local.guardqa.fakepanel")
        var health=InputHealth(at:0)
        precondition(health.check(at:0.006,running:false,lastPacket:-100) == .waiting)
        precondition(health.check(at:0.75,running:false,lastPacket:-100) == .restart)
        precondition(health.check(at:1,running:true,lastPacket:0.02) == .waiting)
        precondition(health.check(at:1.25,running:true,lastPacket:1.24) == .ready)
        precondition(health.check(at:7.5,running:true,lastPacket:7.49) == .ready)
        precondition(health.retries==0)
        precondition(health.check(at:9,running:true,lastPacket:7.49) == .restart)
        for t in [12.0,15.0,18.0] {
            precondition(health.check(at:t,running:true,lastPacket:7.49) == .restart)
        }
        precondition(health.check(at:21,running:true,lastPacket:7.49) == .giveUp)
        var quiet=InputHealth(at:0)
        precondition(quiet.check(at:1.5,running:true,lastPacket:-100) == .waiting)
        precondition(quiet.check(at:2,running:true,lastPacket:-100) == .restart)
        print("OK stopped engine, stale samples, bounded reconnects, healthy stream")
        // Start with no idle preference in this test executable. A preceding
        // version of this test deliberately left the opt-in value enabled.
        precondition(Bundle.main.bundleIdentifier != "local.skydiveguard.mac")
        Monitor.defaults.removeObject(forKey:"idleExit")
        let m=Monitor()
        precondition(!m.ready && !m.active && m.duration == 180)
        precondition(!m.statuses && !m.voiceEnabled && !m.announce && !m.login)
        precondition(Setup.durations == [1,2,3,5,10,15,30,60])
        precondition(!m.idleExit)
        m.idleExit=true
        precondition(Monitor().idleExit)
        m.idleExit=false
        precondition(!Monitor().idleExit)
        m.duration=60
        precondition(Monitor().duration == 60)
        m.duration=180
        precondition(Monitor().duration == 180)
        m.wantsLogin=false
        m.completeSetup()
        precondition(m.ready && m.armed && !m.login && m.duration == 180)
        let before=m.entries.count
        m.toggleVoiceTest()
        precondition(!m.testingVoice && !m.active && !m.testNote.isEmpty)
        precondition(m.entries.count==before && !m.voiceEnabled && m.duration==180)
        m.armed=false
        precondition(!m.active && !m.armed)
        m.armed=true
        precondition(m.armed && !m.active)
        precondition(Setup.rule.contains("Control + Option + Command + 9"))
        m.language = .en
        precondition(m.local("Время истекло")=="Time limit reached")
        precondition(Setup.rule(m.language) == Setup.enRule && Setup.enRule.contains("Press Control + Option + Command + 9 once"))
        precondition(m.language.voice=="en-US")
        m.language = .ru
        precondition(Setup.rule(m.language) == Setup.rule && Setup.rule.contains("Нажми один раз сочетание клавиш Control + Option + Command + 9"))
        precondition(m.language.voice=="ru-RU")
        m.reset = .week
        precondition(Monitor().reset == .week)
        m.reset = .month
        precondition(Monitor().reset == .month)
        precondition(Setup.feedback.absoluteString=="https://www.instagram.com/a.i_news_24/")
        for lang in Language.allCases {
            let rule=Setup.rule(lang)
            for marker in [Flag.done,Flag.failed,Flag.need] {
                let word=lang.message(marker.rawValue)
                precondition(rule.contains(word))
                guard let parsed=Flag.read(word+" · test") else {preconditionFailure("unreadable marker")}
                var run=Session(now:0,seconds:60)
                run.language=lang
                run.status(parsed,at:12)
                let deadline=marker == .need ? 22.0:15.0
                precondition(run.tick(deadline-0.2).isEmpty)
                let reason:End=marker == .need ? .unanswered:marker == .done ? .success:.error
                precondition(run.tick(deadline)==[.close(reason)])
            }
            precondition(!rule.contains(lang.quitTitle))
            precondition(rule.components(separatedBy:"Control + Option + Command + 9").count==2)
            precondition(rule.contains(lang.text("останется доступен после выхода","remain available after you exit")))
            precondition(rule.contains(lang.text("Не ищи кнопку","Do not look for an on-screen button")))
        }
        print("OK six RU/EN status rules and 10s/3s deadlines")
        precondition(!Target.verified(.current))
        print("OK setup, defaults, 3 min, opt-out, toggle, rule, wrong target")
    }
}
