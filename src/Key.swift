import AppKit
import Carbon.HIToolbox

// One reserved shortcut, only for the life of the selected session. No event tap.
final class Shortcut {
    static let signature: OSType = 0x53474b39  // SGK9
    private var ref: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private var serial: UInt32 = 0
    private var fire: (() -> Void)?
    var active: Bool { ref != nil }
    private static let callback: EventHandlerUPP = { _, event, context in
        guard let event, let context else { return OSStatus(eventNotHandledErr) }
        let instance = Unmanaged<Shortcut>.fromOpaque(context).takeUnretainedValue()
        var code = EventHotKeyID()
        let status = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                                       EventParamType(typeEventHotKeyID), nil,
                                       MemoryLayout<EventHotKeyID>.size, nil, &code)
        guard status == noErr, instance.accepts(code), let signal = instance.fire else {
            return OSStatus(eventNotHandledErr)
        }
        signal()
        return noErr
    }
    func accepts(_ code: EventHotKeyID) -> Bool {
        active && code.signature == Self.signature && code.id == serial
    }
    @discardableResult func enable(_ signal: @escaping () -> Void) -> OSStatus {
        disable()
        if handler == nil {
            var kind = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                     eventKind: UInt32(kEventHotKeyPressed))
            let result = InstallEventHandler(GetApplicationEventTarget(), Self.callback, 1, &kind,
                                             Unmanaged.passUnretained(self).toOpaque(), &handler)
            guard result == noErr else { return result }
        }
        serial &+= 1
        let code = EventHotKeyID(signature: Self.signature, id: serial)
        let result = RegisterEventHotKey(UInt32(kVK_ANSI_9), UInt32(controlKey | optionKey | cmdKey),
                                         code, GetApplicationEventTarget(), 0, &ref)
        if result == noErr { fire = signal } else { ref = nil }
        return result
    }
    func disable() {
        fire = nil
        if let ref { UnregisterEventHotKey(ref) }
        ref = nil
    }
    deinit {
        disable()
        if let handler { RemoveEventHandler(handler) }
    }
}
