import AppKit
import SwiftUI
@main struct Preview {
    @MainActor static func main(){
        let _=NSApplication.shared
        NSApp.applicationIconImage=NSImage(contentsOfFile:"build/Guard.iconset/icon_256x256.png")
        let model=Monitor()
        precondition(!model.ready)
        model.wantsLogin=true
        let c=Usage.calendar
        let date=c.date(from:DateComponents(year:2026,month:11,day:30,hour:14))!
        var demo=Usage()
        let minutes=[4,12,17,11,3,0,7,13,24,8,7,11,6,12,15,21,13,11,0,4,7,15,17,23,11,14,8,12,6,3]
        for (n,m) in minutes.enumerated() where m>0 {
            let when=c.date(byAdding:.day,value:n-29,to:date)!
            for k in 0...1 {demo.record(RunEntry(date:when.addingTimeInterval(Double(k*3600)),duration:m*30,reason:.user))}
        }
        for index in -1...3 {
            if index==0 { model.completeSetup() }
            if index==3 {model.demo(demo,asOf:date)}
            for language in [Language.ru,Language.en] {
            model.language=language
            let name=["start","timer","rule","voice","stats"][index+1]+(language == .en ? "-en":"")
            for dark in [false,true] {
                let scheme:ColorScheme=dark ? .dark:.light
                let v=Panel(model:model,page:max(0,index)).environment(\.locale,language.locale).environment(\.colorScheme,scheme).environment(\.controlActiveState,.key)
                let host=NSHostingView(rootView:v)
                host.frame=NSRect(x:0,y:0,width:Setup.width,height:Setup.height)
                let wnd=NSWindow(contentRect:host.frame,styleMask:.borderless,backing:.buffered,defer:false)
                wnd.appearance=NSAppearance(named:dark ? .darkAqua:.aqua)
                wnd.contentView=host
                host.layoutSubtreeIfNeeded()
                let rep=host.bitmapImageRepForCachingDisplay(in:host.bounds)!
                host.cacheDisplay(in:host.bounds,to:rep)
                try! rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/"+name+(dark ? "-dark":"")+".png"))
            }
            }
        }
    }
}
