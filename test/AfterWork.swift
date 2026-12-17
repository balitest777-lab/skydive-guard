import Foundation

@main struct AfterWorkTests {
    static func main() {
        for lang in Language.allCases {
            var idle=Snapshot()
            idle.readable=true
            idle.observeInput(length:0)
            idle.observe(role:"AXButton",description:"",value:"",title:lang.text("Говорить со Skydive","Speak to Skydive"))
            idle.observe(role:"AXButton",description:"Stop Skydive",value:"")
            var busy=idle
            busy.observe(role:"AXUnknown",description:"",value:"",title:lang.text("Работаю","Working"))
            precondition(busy.working && !busy.readyForInput && idle.readyForInput)
            var d=AfterWork()
            for t in 0...360 {precondition(!d.update(idle,input:false,at:Double(t)/2))}
            precondition(d.deadline==nil)
            // Actual order observed with Skydive 26.1213.1002518.
            precondition(!d.update(busy,input:false,at:181))
            for t in 0..<20 {precondition(!d.update(idle,input:false,at:181.5+Double(t)/2))}
            precondition(d.deadline==191.5)
            precondition(!d.update(idle,input:false,at:191.49))
            precondition(d.update(idle,input:false,at:191.5))
            precondition(d.deadline==nil && !d.update(idle,input:false,at:192))
            for event in ["typing","unknown","incomplete","mic","listening","pause","connecting","missing field","missing button","extend","lost","resume work"] {
                d.reset()
                precondition(!d.update(busy,input:false,at:0))
                for t in 1...10 {precondition(!d.update(idle,input:false,at:Double(t)))}
                precondition(d.deadline==11)
                var interrupted=idle
                switch event {
                case "typing": interrupted.observeInput(length:1)
                case "unknown": interrupted.readable=false
                case "incomplete": interrupted.incomplete=true
                case "listening": interrupted.observe(role:"AXButton",description:"Mute microphone",value:"Listening")
                case "pause": interrupted.observe(role:"AXStaticText",description:"Usage",value:"Paused at 77% weekly usage")
                case "connecting": interrupted.observe(role:"AXButton",description:"Cancel voice connection",value:"Starting voice…")
                case "missing field":
                    interrupted=Snapshot();interrupted.readable=true
                    interrupted.observeInput(length:nil)
                    interrupted.observe(role:"AXButton",description:"Speak to Skydive",value:"")
                case "missing button":interrupted=Snapshot();interrupted.readable=true;interrupted.observeInput(length:0)
                case "extend":d.reset()
                case "resume work":interrupted=busy
                default:break
                }
                let stamp:Double=event=="lost" ? 12:11
                precondition(!d.update(interrupted,input:event=="mic",at:stamp))
                precondition(d.deadline==nil)
                for t in 1...10 {precondition(!d.update(idle,input:false,at:stamp+Double(t)))}
                precondition(d.update(idle,input:false,at:stamp+11)==(event=="resume work"))
            }
            precondition(lang.message(End.idle.rawValue)==lang.text("Ожидание ввода","Idle after work"))
            print("PASS",lang.rawValue,"empty before use, work to idle, 10s, 12 interruption paths, fresh sample only")
        }
    }
}
