import AppKit
import Carbon.HIToolbox

// Only in a test bundle. Route a typed Carbon event to this app's own
// handler, never generate keyboard input or post an event to the system.
@MainActor enum SessionChecks {
    static var sessions = 0
    static func localDelivery(id: UInt32, correct: Bool) -> OSStatus {
        var event: EventRef?
        let result = CreateEvent(nil, OSType(kEventClassKeyboard), UInt32(kEventHotKeyPressed),
                                 GetCurrentEventTime(), 0, &event)
        guard result == noErr, let event else { return result }
        var key = EventHotKeyID(signature: correct ? Shortcut.signature : 0, id: id)
        let code = SetEventParameter(event, EventParamName(kEventParamDirectObject),
                                     EventParamType(typeEventHotKeyID), MemoryLayout.size(ofValue: key), &key)
        guard code == noErr else { return code }
        return SendEventToEventTarget(event, GetApplicationEventTarget())
    }
    // A test launch must never wait for Documents folder access.
    private static let url=FileManager.default.temporaryDirectory.appendingPathComponent("SkydiveGuard-QA-\(ProcessInfo.processInfo.processIdentifier).log")
    private static var report=""
    private static func log(_ value:String) {
        report+=String(format:"%.3f ",Date().timeIntervalSince1970)+value+"\n"
        try? report.write(to:url,atomically:true,encoding:.utf8)
    }
    private static var mockPID:pid_t?
    private static var opened=0.0
    private static var baseline=0
    private static var nextCheck=0
    // Supply activity signals to the same gate as production. No TCC prompts,
    // sound or connection to a paid service are needed for these two sessions.
    static func sample(_ m:Monitor,_ target:NSRunningApplication,visible:Bool,at now:Double)->(Snapshot,Bool) {
        guard visible else {return (Snapshot(),false)}
        if mockPID != target.processIdentifier {
            mockPID=target.processIdentifier; opened=now; baseline=m.entries.count; nextCheck=0
            log("visible panel, waiting for activity, previous entries=\(baseline)")
        }
        let age=now-opened
        let delay=sessions==0 ? 40.0:41.0
        var view=Snapshot()
        if age<delay {
            precondition(!m.active && m.left==nil && m.elapsed==0 && m.entries.count==baseline)
            if Int(age)>=nextCheck {
                log("idle \(Int(age))s no countdown, no stats")
                nextCheck+=10
            }
            if sessions==0 {
                view.observe(role:"AXButton",description:m.language.text("Говорить со Skydive","Speak to Skydive"),value:"")
                view.draft=age>10
                return (view,false)
            }
            if age>=40 {
                view.observe(role:"AXButton",description:m.language.text("Отменить подключение","Cancel voice connection"),value:m.language.text("Подключение","Starting voice…"))
                return (view,true)
            }
            return (view,false)
        }
        if sessions==0 {
            view.observe(role:"AXProgressIndicator",description:m.language.text("Работаю","Working"),value:"")
            log("text work after \(Int(age))s")
        } else {
            view.observe(role:"AXButton",description:m.language.text("Развернуть голосовой ввод","Expand voice input"),value:m.language.text("Слушаю","Listening"))
            log("listening after \(Int(age))s")
        }
        return (view,sessions>0)
    }
    static func perform(_ m:Monitor,_ shortcut:Shortcut,_ app:NSRunningApplication) {
        precondition(Target.id == "local.guardqa.fakepanel" && Target.verified(app))
        sessions += 1
        let n = sessions
        let id=UInt32(n)
        log("start \(n) language=\(m.language.rawValue) timer=\(m.duration) registered=\(shortcut.active)")
        let then=m.entries.count
        precondition(then==baseline && secondsNow()-opened >= 40)
        DispatchQueue.main.asyncAfter(deadline:.now()+0.15) {
            precondition(m.left == m.duration && m.entries.count==then)
            log("full time available, idle interval excluded")
        }
        precondition(m.ready && m.active && !m.voiceEnabled && !m.announce && !m.statuses)
        if n == 1 {
            precondition(shortcut.active && !Target.verified(.current))
            let bad=localDelivery(id:id,correct:false)
            let stale=localDelivery(id:id-1,correct:true)
            precondition(bad != noErr && stale != noErr && !app.isTerminated)
            log("foreign and stale rejected")
            DispatchQueue.main.asyncAfter(deadline:.now()+2) {
                let before=m.left!
                m.command(.add(10))
                precondition((m.left ?? 0) >= before+9)
                log("added 10 seconds")
            }
            DispatchQueue.main.asyncAfter(deadline:.now()+5) {
                precondition(m.active && !app.isTerminated)
                let first=localDelivery(id:id,correct:true)
                let second=localDelivery(id:id,correct:true)
                precondition(first == noErr && second == noErr)
                log("two identical local shortcut events")
            }
        }
        // No synthesized keyboard events. A second session ends on the actual 180s timer.
        let wait=n == 1 ? 9.0:Double(m.duration)+4.5
        DispatchQueue.main.asyncAfter(deadline:.now()+wait) {
            guard let row=m.entries.first else { log("FAIL no entries");return }
            let ok=app.isTerminated && !m.active && !shortcut.active && m.entries.count == then+1
                && row.reason == (n == 1 ? End.user:End.limit)
                && (n == 1 || (m.duration...m.duration+4).contains(row.duration))
            log("result \(n) \(ok ? "PASS":"FAIL") duration=\(row.duration) reason=\(row.reason.rawValue) released=\(!shortcut.active)")
        }
    }
}
