import AppKit

// Paint the real overlay offscreen over an imaginary chat icon and unread badge.
// No Dock access, screenshots, real processes, or Accessibility calls.
let _ = NSApplication.shared
let mock = NSImage(size: NSSize(width: 100, height: 100), flipped: false) { bounds in
  NSColor.blue.setFill()
  NSBezierPath(roundedRect: bounds.insetBy(dx: 10, dy: 10), xRadius: 20, yRadius: 20).fill()
  return true
}

func draw(_ count: Int) -> NSBitmapImageRep {
  let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: 146, pixelsHigh: 162, bitsPerSample: 8,
    samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0,
    bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  BadgeGeometry.draw(
    in: NSRect(x: 0, y: 0, width: 146, height: 162), icon: mock, background: .gray, count: count)
  NSGraphicsContext.restoreGraphicsState()
  return rep
}

for scale in [0.5, 1.0, 1.5, 2.0] {
  let tile = NSRect(x: 10, y: 200, width: 68 * scale, height: 79 * scale)
  let frame = BadgeGeometry.frame(for: tile)
  precondition(frame.width == 73 * scale && frame.height == 81 * scale)
  precondition(frame.midX == tile.minX + 34.5 * scale)
  for (number, left) in [(1, 41.0), (27, 31.0), (105, 23.0)] {
    let path = BadgeGeometry.mask(in: NSRect(origin: .zero, size: frame.size), count: number)
    precondition(path.bounds.minX == left * scale && path.bounds.maxX == 70 * scale)
    precondition(path.contains(NSPoint(x: 55 * scale, y: 56 * scale)))
  }
}
for count in [0, 1, 42, 999] {
  let rep = draw(count)
  precondition(rep.colorAt(x: 10, y: 10)!.alphaComponent == 0)
  precondition(rep.colorAt(x: 73, y: 130)!.alphaComponent == 0)
  precondition(rep.colorAt(x: 111, y: 49)!.alphaComponent == (count > 0 ? 1 : 0))
  precondition(rep.colorAt(x: 107, y: 55)!.alphaComponent == (count > 0 ? 1 : 0))
  precondition(rep.colorAt(x: 71, y: 48)!.alphaComponent == (count >= 10 ? 1 : 0))
  precondition(rep.colorAt(x: 52, y: 48)!.alphaComponent == (count >= 100 ? 1 : 0))
}
print("PASS: badge geometry at four scales and transparent, single-, double-, triple-digit masks")

for n: Int? in [nil, 0, 1, 15, 200] {
  for paused in [true, false] {
    for trusted in [true, false] {
      for running in [true, false] {
        let actual = BadgeGeometry.shouldCover(
          paused: paused, trusted: trusted, running: running, count: n)
        let expected = !paused && trusted && running && [1, 15, 200].contains(n ?? 0)
        precondition(actual == expected)
      }
    }
  }
}
print("PASS: 40 visibility combinations including pause, permission loss, exit and zero")
