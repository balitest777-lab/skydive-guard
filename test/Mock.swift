import Cocoa
final class Mock:NSObject, NSApplicationDelegate {
 var window:NSWindow!
 let label=NSTextField(labelWithString:"Тест таймера")
 func applicationDidFinishLaunching(_ n:Notification) {
    window=NSWindow(contentRect:NSRect(x:40,y:60,width:335,height:72),styleMask:[.titled,.closable],backing:.buffered,defer:false)
    window.title="Guard  ·  локальная проверка"
    label.frame=NSRect(x:16,y:20,width:300,height:26)
    label.font=NSFont.systemFont(ofSize:15,weight:.medium)
    window.contentView?.addSubview(label)
    window.isReleasedWhenClosed=false
    window.orderFrontRegardless()
    label.stringValue="Панель открыта · ожидание 40 секунд"
    DispatchQueue.main.asyncAfter(deadline:.now()+40) {self.label.stringValue="Проверка начала работы"}
    DispatchQueue.main.asyncAfter(deadline:.now()+255) {NSApp.terminate(nil)}
 }
}
let app=NSApplication.shared
let del=Mock()
app.setActivationPolicy(.accessory)
app.delegate=del
app.run()
