import Foundation

// A login item is written only on an explicit click. Never replace a different
// job, even if its filename collides with ours.
struct LoginItem {
  let directory: URL
  let bundle: URL
  let label = "io.github.HuzhuHuang.QuietDoubaoDock.login"
  var file: URL { directory.appendingPathComponent(label + ".plist") }
  var arguments: [String] { ["/usr/bin/open", "-g", bundle.path, "--args", "--agent"] }
  var installed: Bool {
    guard let data = try? Data(contentsOf: file),
      let dict = try? PropertyListSerialization.propertyList(from: data, format: nil)
        as? [String: Any]
    else { return false }
    return dict["Label"] as? String == label && dict["ProgramArguments"] as? [String] == arguments
  }
  func set(_ enabled: Bool) throws {
    let fm = FileManager.default
    if fm.fileExists(atPath: file.path) {
      guard installed else { throw CocoaError(.fileWriteFileExists) }
      if !enabled { try fm.removeItem(at: file) }
      return
    }
    if !enabled { return }
    try fm.createDirectory(at: directory, withIntermediateDirectories: true)
    let job: [String: Any] = [
      "Label": label, "ProgramArguments": arguments, "RunAtLoad": true,
      "LimitLoadToSessionType": "Aqua",
    ]
    let data = try PropertyListSerialization.data(fromPropertyList: job, format: .xml, options: 0)
    try data.write(to: file, options: .withoutOverwriting)
  }
}
