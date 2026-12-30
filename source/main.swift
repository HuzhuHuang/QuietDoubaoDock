import AppKit
import ApplicationServices
import Foundation

private let home = FileManager.default.homeDirectoryForCurrentUser
private let doubaoPath = "/Applications/Doubao.app"
private let logDirectory = home.appendingPathComponent(
  "Library/Application Support/Doubao/sdk_storage/log")

final class Agent: NSObject, NSApplicationDelegate {
  private let watcher = CountObserver(directory: logDirectory)
  private let tile = Tile()
  private let pane = Cover()
  private let login = LoginItem(
    directory: home.appendingPathComponent("Library/LaunchAgents"),
    bundle: Bundle.main.bundleURL)
  private let defaults = UserDefaults.standard
  private var periodic: Timer?
  private var moving: Timer?
  private var target: NSRunningApplication?
  private var icon: NSImage?
  private var paused: Bool { defaults.bool(forKey: "paused") }
  private var status = "正在启动"
  private var showing = false
  private var colorSampler: NSColorSampler?
  private var loginError = false

  private var tint: NSColor {
    if let rgb = defaults.array(forKey: "dockRGB") as? [Double], rgb.count == 3 {
      return NSColor(srgbRed: rgb[0], green: rgb[1], blue: rgb[2], alpha: 1)
    }
    let dark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    return dark
      ? NSColor(srgbRed: 0.20, green: 0.24, blue: 0.27, alpha: 1)
      : NSColor(srgbRed: 0.79, green: 0.82, blue: 0.85, alpha: 1)
  }

  func applicationDidFinishLaunching(_ n: Notification) {
    watcher.changed = { [weak self] in self?.render() }
    let hub = NSWorkspace.shared.notificationCenter
    for name in [
      NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification,
      NSWorkspace.didWakeNotification, NSWorkspace.activeSpaceDidChangeNotification,
    ] {
      hub.addObserver(self, selector: #selector(recheck), name: name, object: nil)
    }
    NotificationCenter.default.addObserver(
      self, selector: #selector(recheck), name: NSApplication.didChangeScreenParametersNotification,
      object: nil)
    periodic = Timer.scheduledTimer(withTimeInterval: 12, repeats: true) { [weak self] _ in
      self?.update()
    }
    periodic?.tolerance = 2
    update()
    if !CommandLine.arguments.contains("--agent") {
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in self?.showControls() }
    }
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    showControls()
    return false
  }
  @objc private func recheck(_ notification: Notification) {
    if let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey]
      as? NSRunningApplication,
      app.bundleIdentifier != "com.bot.pc.doubao" && app.bundleIdentifier != "com.apple.dock"
    {
      return
    }
    update()
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in self?.update() }
  }
  private func update() {
    let previous = target?.processIdentifier
    target = NSRunningApplication.runningApplications(withBundleIdentifier: "com.bot.pc.doubao")
      .first(where: { !$0.isTerminated && $0.bundleURL?.standardizedFileURL.path == doubaoPath })
    if previous != target?.processIdentifier { icon = nil }
    if !paused, AXIsProcessTrusted(), let app = target {
      if icon == nil { icon = NSWorkspace.shared.icon(forFile: doubaoPath) }
      watcher.refresh(app.processIdentifier)
    } else {
      watcher.stop()
    }
    render()
  }
  private func render() {
    let trusted = AXIsProcessTrusted()
    let active = !paused && target?.isTerminated == false && trusted
    if !active && watcher.pid != 0 { watcher.stop() }
    let count = watcher.number ?? 0
    let needsPosition = BadgeGeometry.shouldCover(
      paused: paused, trusted: trusted, running: target?.isTerminated == false,
      count: watcher.number)
    if needsPosition && moving == nil {
      let t = Timer(timeInterval: 0.34, repeats: true) { [weak self] _ in self?.render() }
      t.tolerance = 0.07
      RunLoop.main.add(t, forMode: .common)
      moving = t
    } else if !needsPosition {
      moving?.invalidate()
      moving = nil
    }
    let rect = active ? tile.rect() : nil
    if let frame = rect, needsPosition, let image = icon {
      pane.show(frame, count: count, icon: image, tint: tint)
    } else {
      pane.hide()
    }
    if paused {
      status = "已暂停"
    } else if !trusted {
      status = "需要辅助功能权限来定位图标"
    } else if !active {
      status = "等待豆包启动"
    } else if rect == nil {
      status = "等待底部程序坞中的豆包图标"
    } else if needsPosition {
      status = "正在遮住未读角标"
    } else if watcher.number == nil {
      status = "等待豆包更新角标"
    } else {
      status = "已就绪，当前没有角标"
    }
  }

  @objc private func changeLogin(_ sender: NSButton) {
    do {
      try login.set(sender.state == .on)
      loginError = false
    } catch {
      sender.state = login.installed ? .on : .off
      loginError = true
      sender.title = "无法更改登录项，请检查应用路径"
    }
  }
  @objc private func chooseTint(_ sender: NSButton) {
    NSApp.stopModal(withCode: NSApplication.ModalResponse(rawValue: 701))
  }
  @objc private func resetTint(_ sender: NSButton) {
    defaults.removeObject(forKey: "dockRGB")
    render()
    sender.isEnabled = false
  }
  private func pickBackground() {
    let sampler = NSColorSampler()
    colorSampler = sampler
    sampler.show { [weak self] color in
      guard let self else { return }
      self.colorSampler = nil
      if let c = color?.usingColorSpace(.sRGB) {
        self.defaults.set(
          [Double(c.redComponent), Double(c.greenComponent), Double(c.blueComponent)],
          forKey: "dockRGB")
        self.render()
      }
      DispatchQueue.main.async { self.showControls() }
    }
  }

  private func showControls() {
    guard !showing && colorSampler == nil else { return }
    showing = true
    defer { showing = false }
    update()
    NSApp.activate(ignoringOtherApps: true)
    let a = NSAlert()
    a.messageText = "豆包角标助手"
    a.informativeText =
      status
      + "。\n\n仅遮挡底部常显程序坞的未读数字，消息仍保持未读。授权后会在本机扫描豆包日志中的角标事件，并通过辅助功能定位图标。\n\n若有色差，点「选取底色」再点图标旁的空白处。重新打开应用可以暂停或退出。"
    a.icon = NSApp.applicationIconImage
    let launchButton = NSButton(
      checkboxWithTitle: "登录时自动启动", target: self, action: #selector(changeLogin(_:)))
    launchButton.state = login.installed ? .on : .off
    if loginError { launchButton.title = "无法更改登录项，请检查应用路径" }
    let choose = NSButton(title: "选取底色…", target: self, action: #selector(chooseTint(_:)))
    let reset = NSButton(title: "恢复默认底色", target: self, action: #selector(resetTint(_:)))
    reset.isEnabled = defaults.object(forKey: "dockRGB") != nil
    let palette = NSStackView(views: [choose, reset])
    palette.orientation = .horizontal
    let settings = NSStackView(views: [palette, launchButton])
    settings.orientation = .vertical
    settings.alignment = .leading
    settings.spacing = 10
    settings.frame = NSRect(x: 0, y: 0, width: 286, height: 64)
    a.accessoryView = settings
    let need = !AXIsProcessTrusted() && !paused
    a.addButton(withTitle: need ? "授权定位图标" : "完成")
    a.addButton(withTitle: paused ? "恢复遮挡" : "暂停遮挡")
    a.addButton(withTitle: "退出助手")
    let result = a.runModal()
    switch result {
    case .alertFirstButtonReturn:
      if need {
        let opts =
          [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts)
      }
    case .alertSecondButtonReturn:
      defaults.set(!paused, forKey: "paused")
      update()
    case .alertThirdButtonReturn: NSApp.terminate(nil)
    default:
      if result.rawValue == 701 {
        DispatchQueue.main.async { [weak self] in self?.pickBackground() }
      }
    }
  }
  func applicationWillTerminate(_ note: Notification) {
    watcher.stop()
    pane.hide()
  }
}

let application = NSApplication.shared
let agent = Agent()
application.setActivationPolicy(.accessory)
application.delegate = agent
application.run()
