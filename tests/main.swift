import Foundation

// All paths, process identifiers and events are synthetic. Never use the live log directory.
private let active: Int32 = 1_900_000_001
private let other: Int32 = 1_900_000_002

private enum Marker: String {
  case set = "SetDockBadgeCount count: "
  case apply = "applied dock badge: "
  case reapply = "dock icon shown, reapply badge: "
}

private func event(_ marker: Marker, _ count: Int, pid: Int32 = active) -> Data {
  Data("[\(pid):fixture] [chat_app_shim] \(marker.rawValue)\(count)\n".utf8)
}

private func append(_ data: Data, to file: URL) throws {
  let handle = try FileHandle(forWritingTo: file)
  defer { try? handle.close() }
  try handle.seekToEnd()
  try handle.write(contentsOf: data)
}

private struct Failure: Error {
  let message: String
}

private func expect(_ passed: Bool, _ message: String) throws {
  if !passed { throw Failure(message: message) }
}

// Let the main-queue file watcher and its debounce timer run. Do not poll the file manually.
private func waitFor(_ observer: CountObserver, _ value: Int) throws {
  let deadline = Date().addingTimeInterval(5)
  while observer.number != value && Date() < deadline {
    RunLoop.main.run(until: Date().addingTimeInterval(0.02))
  }
  try expect(observer.number == value, "Timed out waiting for count \(value)")
}

private func run() throws {
  let files = FileManager.default
  let root = files.temporaryDirectory.appendingPathComponent(
    "QuietDockTests-\(UUID().uuidString)", isDirectory: true
  )
  try files.createDirectory(
    at: root, withIntermediateDirectories: false,
    attributes: [.posixPermissions: 0o700])
  defer { try? files.removeItem(at: root) }
  let old = root.appendingPathComponent("saman_2000.0101.9.log")
  let new = root.appendingPathComponent("saman_2000.0101.10.log")
  let observer = CountObserver(directory: root)
  defer { observer.stop() }
  var changes: [Int] = []
  observer.changed = { [weak observer] in
    if let value = observer?.number { changes.append(value) }
  }

  observer.refresh(active)
  try expect(observer.number == nil, "Empty directory produced a count")
  try event(.set, 999).write(to: root.appendingPathComponent("unrelated.log"))

  // The first 256 KiB read starts eight bytes before the end of the valid event.
  // The observer has to stitch the overlap back together and ignore a later foreign PID.
  let foreign = event(.set, 87, pid: other)
  let padding = Data(repeating: 10, count: 262_144 - 8 - foreign.count)
  try (event(.set, 1) + event(.set, 3) + padding + foreign).write(to: old)
  observer.refresh(active)
  try expect(observer.number == 3 && changes == [3], "Cross-block scan or PID filter failed")

  try append(event(.set, 4) + event(.apply, 27), to: old)
  try waitFor(observer, 27)
  try append(event(.reapply, 105), to: old)
  try waitFor(observer, 105)
  let unrelated = Data("[\(active):fixture] [other] applied dock badge: 91\n".utf8)
  try append(event(.set, 82, pid: other) + unrelated, to: old)
  observer.refresh(active)
  try expect(
    observer.number == 105 && changes == [3, 27, 105], "Unrelated event changed the count")

  // Numeric file ordering, rotation, and replacement at the same path.
  try event(.apply, 6).write(to: new)
  observer.refresh(active)
  try expect(observer.number == 6, "Did not switch from file 9 to file 10")
  try event(.reapply, 12).write(to: new, options: .atomic)
  observer.refresh(active)
  try expect(observer.number == 12, "Did not reopen the replaced file")
  try append(event(.set, 0), to: new)
  try waitFor(observer, 0)
  try expect(changes.suffix(3) == [6, 12, 0], "Rotation or zero-count callback failed")

  // A new process may find its most recent badge in the previous log.
  observer.refresh(other)
  try expect(observer.number == 82, "Previous-file fallback lost the new PID's event")
  try append(event(.apply, 5, pid: other) + event(.set, 77), to: new)
  try waitFor(observer, 5)

  // Stop while a write may still be pending. Neither queued nor later events can revive it.
  let beforeStop = changes
  try append(event(.set, 8, pid: other), to: new)
  observer.stop()
  try append(event(.set, 9, pid: other), to: new)
  RunLoop.main.run(until: Date().addingTimeInterval(0.4))
  try expect(
    observer.pid == 0 && observer.number == nil && changes == beforeStop,
    "Stopped observer retained state or delivered a late event")
  print(
    "PASS: synthetic badge events, block boundaries, live appends, rotation, PID isolation, zero and stop"
  )
}

do {
  try run()
} catch {
  let message = (error as? Failure)?.message ?? "Temporary fixture I/O failed"
  FileHandle.standardError.write(Data("FAIL: \(message)\n".utf8))
  exit(1)
}

// Exercise the real path with a temporary LaunchAgents lookalike, never the user's.
private func testLogin() throws {
  let fm = FileManager.default
  let root = fm.temporaryDirectory.appendingPathComponent("LoginItemTests-" + UUID().uuidString)
  defer { try? fm.removeItem(at: root) }
  let item = LoginItem(directory: root, bundle: root.appendingPathComponent("Test App.app"))
  try expect(!item.installed, "Login unexpectedly on")
  try item.set(true)
  try item.set(true)
  try expect(item.installed, "Login item not recognized")
  let collision = LoginItem(directory: root, bundle: root.appendingPathComponent("Other.app"))
  var blocked = false
  do { try collision.set(false) } catch { blocked = true }
  try expect(blocked && item.installed, "Unrelated job was removed")
  try item.set(false)
  try expect(!fm.fileExists(atPath: item.file.path), "Login item remained")
  print("PASS: login opt-in, reapply, conflict and removal in a test directory")
}

try testLogin()
