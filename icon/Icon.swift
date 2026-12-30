import AppKit

let size = NSSize(width: 1024, height: 1024)
let image = NSImage(size: size)
image.lockFocus()
let bg = NSBezierPath(
  roundedRect: NSRect(x: 83, y: 83, width: 858, height: 858), xRadius: 194, yRadius: 194)
let grad = NSGradient(colors: [
  NSColor(srgbRed: 0.11, green: 0.24, blue: 0.41, alpha: 1),
  NSColor(srgbRed: 0.13, green: 0.50, blue: 0.60, alpha: 1),
])!
grad.draw(in: bg, angle: 62)
let outline = NSBezierPath(
  roundedRect: NSRect(x: 236, y: 239, width: 515, height: 515), xRadius: 134, yRadius: 134)
NSColor(white: 1, alpha: 0.95).setStroke()
outline.lineWidth = 50
outline.stroke()
let circle = NSBezierPath(ovalIn: NSRect(x: 548, y: 560, width: 290, height: 290))
NSColor(srgbRed: 0.08, green: 0.36, blue: 0.48, alpha: 1).setFill()
circle.fill()
NSColor(srgbRed: 0.67, green: 0.97, blue: 0.89, alpha: 1).setFill()
NSBezierPath(ovalIn: NSRect(x: 578, y: 590, width: 230, height: 230)).fill()
NSColor(srgbRed: 0.07, green: 0.36, blue: 0.43, alpha: 1).setStroke()
let dash = NSBezierPath()
dash.move(to: NSPoint(x: 641, y: 705))
dash.line(to: NSPoint(x: 745, y: 705))
dash.lineWidth = 28
dash.lineCapStyle = .round
dash.stroke()
let smile = NSBezierPath()
smile.move(to: NSPoint(x: 363, y: 441))
smile.curve(
  to: NSPoint(x: 620, y: 441), controlPoint1: NSPoint(x: 424, y: 357),
  controlPoint2: NSPoint(x: 562, y: 357))
NSColor.white.setStroke()
smile.lineWidth = 44
smile.lineCapStyle = .round
smile.stroke()
image.unlockFocus()
let folder = URL(fileURLWithPath: "Quiet.iconset")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for n in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let w = n * scale
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: w, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    image.draw(in: NSRect(x: 0, y: 0, width: w, height: w))
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(
      to: folder.appendingPathComponent("icon_\(n)x\(n)" + (scale == 2 ? "@2x" : "") + ".png"))
  }
}
