import AppKit
import SwiftUI

@main @MainActor final class App: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let model=Monitor()
    private var item:NSStatusItem!
    private var stopItem:NSStatusItem?
    private var window:NSWindow!
    private var lastBadge=""
    static func main() {
        let app=NSApplication.shared
        let delegate=App()
        app.setActivationPolicy(.accessory)
        app.delegate=delegate
        withExtendedLifetime(delegate) {app.run()}
    }
    func applicationDidFinishLaunching(_ n:Notification) {
        guard let id=Bundle.main.bundleIdentifier else {NSApp.terminate(nil);return}
        if let other=NSRunningApplication.runningApplications(withBundleIdentifier:id).first(where:{$0.processIdentifier != ProcessInfo.processInfo.processIdentifier && !$0.isTerminated}) {
            other.activate()
            NSApp.terminate(nil);return
        }
        item=NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
        if let b=item.button {
            b.target=self;b.action=#selector(toggle)
            b.font=NSFont.monospacedDigitSystemFont(ofSize:12,weight:.medium)
            b.imagePosition = .imageLeading
            b.setAccessibilityLabel("Skydive Guard")
        }
        let size=NSSize(width:Setup.width,height:Setup.height)
        window=NSWindow(contentRect:NSRect(origin:.zero,size:size),styleMask:[.titled,.closable,.miniaturizable],backing:.buffered,defer:false)
        window.title="Skydive Guard"
        #if SIMULATED
        window.title="Guard · тест установки"
        #endif
        window.isReleasedWhenClosed=false
        window.delegate=self
        window.contentView=NSHostingView(rootView:Panel(model:model,hide:{[weak self] in self?.hidePanel()}))
        window.setContentSize(size)
        window.center()
        window.setFrameAutosaveName("GuardPanel2")
        model.refreshed={ [weak self] in self?.update() }
        model.begin()
        update()
        if !model.ready || model.legacy || CommandLine.arguments.contains("--show") {show()}
    }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool {
        show();return true
    }
    func applicationWillTerminate(_ n:Notification) {model.shutdown()}
    func show() {
        NSApp.activate(ignoringOtherApps:true)
        window.makeKeyAndOrderFront(nil)
    }
    func windowWillClose(_ notification:Notification) {model.stopVoiceTest()}
    func windowWillMiniaturize(_ notification:Notification) {model.stopVoiceTest()}
    func applicationWillHide(_ notification:Notification) {model.stopVoiceTest()}
    private func hidePanel() {
        model.stopVoiceTest()
        window.orderOut(nil)
    }
    @objc func toggle() {
        if window.isVisible && window.isKeyWindow {hidePanel()} else {show()}
    }
    @objc private func stop(_ sender:NSStatusBarButton) {
        guard sender === stopItem?.button,model.active else {return}
        model.retry()
        model.command(.quit)
    }
    func update() {
        guard let b=item?.button else {return}
        if model.active && stopItem == nil {
            let x=NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
            stopItem=x
            if let button=x.button {
                button.title=model.shortcutBusy ? model.language.text("Стоп Skydive","Stop Skydive"):model.language.quitTitle
                button.font=NSFont.systemFont(ofSize:12,weight:.medium)
                button.target=self
                button.action=#selector(stop(_:))
                button.toolTip="Завершить только Skydive"
                button.setAccessibilityLabel(button.title)
            }
        } else if !model.active, let stopItem {
            NSStatusBar.system.removeStatusItem(stopItem)
            self.stopItem=nil
        }
        if let b=stopItem?.button {
            let name=model.shortcutBusy ? model.language.text("Стоп Skydive","Stop Skydive"):model.language.quitTitle
            if name != b.title { b.title=name; b.setAccessibilityLabel(name) }
            b.toolTip=model.language.text("Завершить только Skydive","Quit Skydive only")
        }
        let armed=model.ready && !model.legacy && model.armed
        let name=armed ? (model.pending ? "bubble.left.and.bubble.right.fill":model.active ? "timer":"checkmark.shield"):"shield.slash"
        let t=model.active ? " " + (model.left.map{clockText($0)} ?? "∞") : ""
        let detail=model.legacy ? model.language.text("Запущена прошлая версия","Older version running") : !model.ready ? model.language.text("Завершите настройку","Complete setup") : model.local(model.title)
        let tag=name+t+detail
        if tag==lastBadge {return}
        lastBadge=tag
        b.image=NSImage(systemSymbolName:name,accessibilityDescription:"Skydive Guard")
        b.image?.isTemplate=true
        b.title=t
        b.toolTip="Skydive Guard · "+detail+t
    }
}
