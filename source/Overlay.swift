import AppKit

// Dimensions are in points relative to a 68 pt Dock item. Render only the
// rounded badge area. AppKit supplies the unbadged icon from the local Mac.
struct BadgeGeometry {
  static func shouldCover(paused: Bool, trusted: Bool, running: Bool, count: Int?) -> Bool {
    !paused && trusted && running && (count ?? 0) > 0
  }

  static func frame(for tile: NSRect) -> NSRect {
    let s = tile.width / 68
    return NSRect(x: floor(tile.minX) - 2 * s, y: tile.maxY - 79 * s, width: 73 * s, height: 81 * s)
  }

  static func mask(in bounds: NSRect, count: Int) -> NSBezierPath {
    let s = bounds.width / 73
    let left: CGFloat = count >= 100 ? 23 : (count >= 10 ? 31 : 41)
    let r = NSRect(x: left * s, y: bounds.height - 39 * s, width: (70 - left) * s, height: 29 * s)
    return NSBezierPath(roundedRect: r, xRadius: 13.8 * s, yRadius: 13.8 * s)
  }

  static func draw(in bounds: NSRect, icon: NSImage, background: NSColor, count: Int) {
    NSColor.clear.setFill()
    bounds.fill(using: .copy)
    guard count > 0 else { return }
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    mask(in: bounds, count: count).addClip()
    background.withAlphaComponent(1).setFill()
    bounds.fill()
    let s = bounds.width / 73
    let iconBox = NSRect(x: 4.5 * s, y: 4.5 * s, width: 65 * s, height: 65 * s)
    icon.draw(
      in: iconBox, from: .zero, operation: .sourceOver, fraction: 1,
      respectFlipped: false, hints: [.interpolation: NSImageInterpolation.high])
  }
}

private final class Patch: NSView {
  var icon: NSImage?
  var count = 0
  var tint = NSColor.darkGray
  override func draw(_ dirtyRect: NSRect) {
    guard let icon else { return }
    BadgeGeometry.draw(in: bounds, icon: icon, background: tint, count: count)
  }
}

final class Cover {
  private let panel: NSPanel
  private let view = Patch(frame: .zero)
  init() {
    panel = NSPanel(
      contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
      defer: false)
    panel.isOpaque = false
    panel.hasShadow = false
    panel.backgroundColor = .clear
    panel.ignoresMouseEvents = true
    panel.hidesOnDeactivate = false
    panel.isFloatingPanel = false
    panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)) + 2)
    panel.collectionBehavior = [
      .canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary,
    ]
    panel.animationBehavior = .none
    panel.isReleasedWhenClosed = false
    panel.isExcludedFromWindowsMenu = true
    panel.isRestorable = false
    view.setAccessibilityElement(false)
    panel.contentView = view
  }
  func hide() { if panel.isVisible { panel.orderOut(nil) } }
  func show(_ box: NSRect, count: Int, icon: NSImage, tint: NSColor) {
    let frame = BadgeGeometry.frame(for: box)
    let redraw =
      view.count != count || view.tint != tint || view.icon !== icon
      || panel.frame.size != frame.size
    if panel.frame != frame { panel.setFrame(frame, display: true) }
    if redraw {
      view.icon = icon
      view.tint = tint
      view.count = count
      view.needsDisplay = true
    }
    if !panel.isVisible { panel.orderFrontRegardless() }
  }
}
