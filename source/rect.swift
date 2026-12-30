import AppKit
import ApplicationServices

func attr<T>(_ el: AXUIElement, _ key: String) -> T? {
  var a: CFTypeRef?
  guard AXUIElementCopyAttributeValue(el, key as CFString, &a) == .success else { return nil }
  return a as? T
}
final class Tile {
  private var cached: AXUIElement?
  private func isMatch(_ el: AXUIElement) -> Bool {
    guard let role: String = attr(el, "AXSubrole"), role == "AXApplicationDockItem",
      let url: URL = attr(el, "AXURL")
    else { return false }
    return url.standardizedFileURL.path == "/Applications/Doubao.app"
  }
  func target() -> AXUIElement? {
    guard AXIsProcessTrusted() else { return nil }
    if let el = cached, isMatch(el) { return el }
    cached = nil
    guard
      let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock")
        .first
    else { return nil }
    let root = AXUIElementCreateApplication(dock.processIdentifier)
    AXUIElementSetMessagingTimeout(root, 0.18)
    guard let lists: [AXUIElement] = attr(root, "AXChildren") else { return nil }
    for list in lists {
      if let items: [AXUIElement] = attr(list, "AXChildren"), let item = items.first(where: isMatch)
      {
        cached = item
        return item
      }
    }
    return nil
  }
  func rect() -> NSRect? {
    guard let el = target(), let p: AXValue = attr(el, "AXPosition"),
      let s: AXValue = attr(el, "AXSize"), let running: Bool = attr(el, "AXIsApplicationRunning"),
      running
    else { return nil }
    var origin = CGPoint.zero
    var size = CGSize.zero
    guard AXValueGetValue(p, .cgPoint, &origin), AXValueGetValue(s, .cgSize, &size),
      let main = NSScreen.screens.first
    else { return nil }
    let rect = CGRect(
      x: origin.x, y: main.frame.maxY - origin.y - size.height, width: size.width,
      height: size.height)
    guard size.width >= 18, size.width <= 160, size.height > size.width,
      let screen = NSScreen.screens.first(where: {
        $0.frame.contains(CGPoint(x: rect.midX, y: rect.midY))
      }), abs(rect.minY - screen.frame.minY) < 15, screen.visibleFrame.minY - screen.frame.minY > 20
    else { return nil }
    return rect
  }
}
