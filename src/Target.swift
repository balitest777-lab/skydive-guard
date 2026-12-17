import AppKit
import ApplicationServices
import CoreAudio
import Security

enum Target {
#if SIMULATED
    static let id="local.guardqa.fakepanel"
#else
    static let id="com.openai.sky.dive"
#endif
    static func verified(_ app:NSRunningApplication)->Bool {
        guard !app.isTerminated, app.bundleIdentifier==id, app.processIdentifier>1 else {return false}
#if SIMULATED
        return app.executableURL?.lastPathComponent == "GuardMock"
#else
        guard app.executableURL?.lastPathComponent=="Skydive", app.bundleURL?.lastPathComponent=="Skydive.app" else {return false}
        var code:SecCode?, requirement:SecRequirement?
        let attrs=[kSecGuestAttributePid as String: NSNumber(value:app.processIdentifier)] as CFDictionary
        let rule="anchor apple generic and identifier \"com.openai.sky.dive\" and certificate leaf[subject.OU] = \"2DC432GLL2\""
        guard SecCodeCopyGuestWithAttributes(nil,attrs,[],&code)==errSecSuccess,let code=code,
              SecRequirementCreateWithString(rule as CFString,[],&requirement)==errSecSuccess,let requirement=requirement else {return false}
        return SecCodeCheckValidity(code,[],requirement)==errSecSuccess
#endif
    }
    static func find()->NSRunningApplication? {
        NSRunningApplication.runningApplications(withBundleIdentifier:id).first(where:verified)
    }
    static func quit(_ app:NSRunningApplication)->Bool {
        guard verified(app),let current=NSRunningApplication(processIdentifier:app.processIdentifier),app.isEqual(current),!app.isTerminated else {return false}
        return app.terminate()
    }
    // Metadata only. No recording and no window image or window name is read.
    static func visible(_ pid:pid_t)->Bool {
        guard let infos=CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements], kCGNullWindowID) as? [[String:Any]] else {return false}
        return infos.contains { info in
            guard (info[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value==pid,
                let bounds=info[kCGWindowBounds as String] as? [String:Any],
                (info[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1 > 0.02,
                let w=bounds["Width"] as? Double, let h=bounds["Height"] as? Double
            else {return false}
            return w>=46 && h>=26
        }
    }
    static func mic(_ pid:pid_t)->Bool {
        var pid=pid, n=UInt32(MemoryLayout<UInt32>.size), obj=AudioObjectID(0), active=UInt32(0)
        var a=AudioObjectPropertyAddress(mSelector:kAudioHardwarePropertyTranslatePIDToProcessObject, mScope:kAudioObjectPropertyScopeGlobal, mElement:kAudioObjectPropertyElementMain)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject),&a,n,&pid,&n,&obj)==noErr && obj != 0 else {return false}
        a.mSelector=kAudioProcessPropertyIsRunningInput
        return AudioObjectGetPropertyData(obj,&a,0,nil,&n,&active)==noErr && active>0
    }
}
struct Snapshot {
    var listening=false
    private(set) var hasEmptyComposer=false
    private(set) var idleButton=false
    // Read only the length. An unfocused draft is still a draft.
    mutating func observeInput(length:Int?) {
        if let n=length {
            if n>0 {draft=true}
            if n==0 {hasEmptyComposer=true}
        }
    }
    var readyForInput:Bool {
        readable && !incomplete && hasEmptyComposer && idleButton && !draft && !working
            && !paused && !connecting && !listening
    }
    private var busyIndicator=false
    private var busyText=false
    var working:Bool {busyIndicator || (busyText && hasSessionControls)}
    var paused=false
    var connecting=false
    var hasSessionControls=false
    mutating func observe(role:String, description:String, value:String, title:String="") {
        let desc=description.lowercased().trimmingCharacters(in:.whitespacesAndNewlines)
        let caption=title.lowercased().trimmingCharacters(in:.whitespacesAndNewlines)
        let label=desc.isEmpty ? caption:desc
        let state=value.lowercased().trimmingCharacters(in:.whitespacesAndNewlines)
        let busyLabels=["working","выполняется","работаю","работает","выполняю задачу"]
        if role=="AXStaticText",busyLabels.contains(state) {
            busyText=true
        }
        if ["AXUnknown","AXProgressIndicator","AXBusyIndicator"].contains(role) &&
           [label,state,title.lowercased()].contains(where:{busyLabels.contains($0.trimmingCharacters(in:.whitespacesAndNewlines))}) {
            busyIndicator=true;hasSessionControls=true
        }
        if ["usage","использование","лимит"].contains(label) &&
           ["paused","приостановлено","пауза"].contains(where:{state.hasPrefix($0)}) {
            paused=true; hasSessionControls=true
        }
        guard role=="AXButton" else {return}
        let idleLabels=["speak to skydive","говорить со skydive","говорить с skydive",
                        "unmute microphone","включить микрофон","start voice"]
        if [desc,caption,state].contains(where:idleLabels.contains) {
            idleButton=true
            hasSessionControls=true
        }
        if ["expand voice input","развернуть голосовой ввод","mute microphone","выключить микрофон","cancel voice connection","speak to skydive","unmute microphone","включить микрофон","говорить со skydive","подключиться","отменить подключение","start voice","connect voice"].contains(label) {
            hasSessionControls=true
            listening = listening || ["listening","слушаю","прослушивание","слушает"].contains(state)
                || ["mute microphone","выключить микрофон"].contains(label)
            busyIndicator = busyIndicator || busyLabels.contains(state)
            connecting = connecting || ["starting voice","connecting","подключение","запуск голосового ввода"].contains(where: {state.hasPrefix($0)})
                || ["cancel voice connection","отменить подключение"].contains(label)
        }
    }
    var voiceActive:Bool { listening && !paused && !connecting }

    var flag:Flag?
    var signature:Int?
    var draft=false
    var readable=false
    var incomplete=false
    // Read only accessibility objects belonging to the selected running app.
    static func from(pid:pid_t)->Snapshot {
        var out=Snapshot()
        guard AXIsProcessTrusted() else {return out}
        let root=AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(root,0.12)
        let start=secondsNow()
        var quota=180
        func attr(_ el: AXUIElement, _ key:String) -> AnyObject? {
            var v:CFTypeRef?
            if AXUIElementCopyAttributeValue(el,key as CFString,&v) == .success {return v}
            return nil
        }
        func walk(_ el:AXUIElement,_ depth:Int) {
            guard depth<14,quota>0,secondsNow()-start<0.65 else {out.incomplete=true;return}
            quota-=1
            guard let role=attr(el,"AXRole") as? String else {return}
            if role=="AXTextField" || role=="AXTextArea" || role=="AXComboBox" {
                let editable=(attr(el,"AXEditable") as? Bool) ?? true
                if editable {
                    let count=(attr(el,"AXNumberOfCharacters") as? Int) ??
                              (attr(el,"AXValue") as? String)?.utf16.count
                    out.observeInput(length:count)
                    return
                }
            }
            if ["AXButton","AXStaticText","AXUnknown","AXProgressIndicator","AXBusyIndicator"].contains(role) {
                out.observe(role:role,description:attr(el,"AXDescription") as? String ?? "",
                            value:attr(el,"AXValue") as? String ?? "",
                            title:attr(el,"AXTitle") as? String ?? "")
            }
            if ["AXStaticText","AXGroup","AXTextArea","AXHeading"].contains(role) {
                let keys=role=="AXGroup" ? ["AXDescription","AXTitle"]:["AXValue","AXDescription","AXTitle"]
                for key in keys {
                    if let text=attr(el,key) as? String, !text.isEmpty, let flag=Flag.read(text) {
                        out.flag=flag;out.signature=text.hashValue;break
                    }
                }
            }
            if ["AXButton","AXMenuBar","AXMenu","AXImage","AXToolbar","AXPopUpButton","AXCheckBox"].contains(role) {return}
            if let kids=attr(el,"AXChildren") as? [AXUIElement] {for child in kids {walk(child,depth+1)}}
        }
        if let windows=attr(root,"AXWindows") as? [AXUIElement] {
            out.readable = !windows.isEmpty
            for window in windows.reversed() {
                if (attr(window,"AXMinimized") as? Bool) != true {walk(window,0)}
            }
        }
        return out
    }
}

// The panel, a draft, a previous answer or a paused connection are not proof
// of a new session. Only Skydive's own audio input can supply the fallback.
struct StartDetector {
    enum Signal:Equatable { case wait, voice, work }
    private var inputSince:Double?
    mutating func update(_ view:Snapshot, input:Bool, at now:Double)->Signal {
        if view.paused { inputSince=nil; return .wait }
        if view.working { inputSince=nil; return .work }
        if view.voiceActive { inputSince=nil; return .voice }
        guard input, !view.connecting, !view.hasSessionControls else {
            inputSince=nil
            return .wait
        }
        // Without readable controls reject brief audio probes during launch.
        // The full time allowance starts only when input is confirmed.
        if inputSince==nil { inputSince=now }
        return now-(inputSince ?? now) >= 1 ? .voice:.wait
    }
}

// A missing Working marker alone is ambiguous. Count only fresh observations
// of an empty, ready composer after work was actually seen in this session.
// Never fire from a wall-clock tick or from a stale accessibility snapshot.
struct AfterWork {
    private var worked=false
    private var previous:Double?
    private(set) var deadline:Double?
    static let maxGap=1.65
    mutating func reset() {self=AfterWork()}
    mutating func update(_ view:Snapshot,input:Bool,at now:Double)->Bool {
        if let last=previous,now<last || now-last>Self.maxGap {reset()}
        previous=now
        guard view.readable,!view.incomplete,!view.paused,!view.connecting,!view.draft else {
            reset();return false
        }
        if view.working {
            worked=true;deadline=nil;return false
        }
        guard worked,view.readyForInput,!input else {reset();return false}
        if let due=deadline,now>=due {reset();return true}
        if deadline==nil {deadline=now+10}
        return false
    }
}
