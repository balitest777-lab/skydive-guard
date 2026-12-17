import AppKit
import Foundation
// Native vector drawing, exported in standard macOS icon sizes.
let path="build/Guard.iconset"
try FileManager.default.createDirectory(atPath:path,withIntermediateDirectories:true)
for dimension in [16,32,128,256,512] {
    for scale in [1,2] {
        let d=dimension*scale
        let bitmap=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:d,pixelsHigh:d,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:bitmap)
        let tf=NSAffineTransform()
        tf.scale(by:CGFloat(d)/1024);tf.concat()
        let r=NSBezierPath(roundedRect:NSRect(x:92,y:92,width:840,height:840),xRadius:188,yRadius:188)
        let a=NSColor(srgbRed:0.035,green:0.12,blue:0.205,alpha:1)
        let b=NSColor(srgbRed:0.057,green:0.32,blue:0.34,alpha:1)
        NSGradient(starting:a,ending:b)!.draw(in:r,angle:68)
        let mint=NSColor(srgbRed:0.44,green:0.96,blue:0.82,alpha:1)
        let outline=NSBezierPath()
        outline.move(to:NSPoint(x:512,y:813))
        outline.curve(to:NSPoint(x:260,y:742),controlPoint1:NSPoint(x:420,y:795),controlPoint2:NSPoint(x:349,y:772))
        outline.line(to:NSPoint(x:260,y:540))
        outline.curve(to:NSPoint(x:512,y:211),controlPoint1:NSPoint(x:260,y:384),controlPoint2:NSPoint(x:347,y:287))
        outline.curve(to:NSPoint(x:764,y:540),controlPoint1:NSPoint(x:677,y:287),controlPoint2:NSPoint(x:764,y:384))
        outline.line(to:NSPoint(x:764,y:742))
        outline.curve(to:NSPoint(x:512,y:813),controlPoint1:NSPoint(x:675,y:772),controlPoint2:NSPoint(x:604,y:795))
        outline.close();outline.lineJoinStyle = .round;outline.lineWidth=53
        mint.setStroke();outline.stroke()
        let dial=NSBezierPath()
        dial.move(to:NSPoint(x:512,y:657));dial.line(to:NSPoint(x:512,y:522));dial.line(to:NSPoint(x:618,y:451))
        dial.lineJoinStyle = .round;dial.lineCapStyle = .round;dial.lineWidth=61
        NSColor.white.setStroke();dial.stroke()
        NSGraphicsContext.restoreGraphicsState()
        let suffix=scale==2 ? "@2x":""
        try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"\(path)/icon_\(dimension)x\(dimension)\(suffix).png"))
    }
}
