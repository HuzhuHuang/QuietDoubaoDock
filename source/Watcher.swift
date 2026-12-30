import Foundation

// Only consume the three badge events from the current chat shim. Never keep raw log lines.
final class CountObserver {
  var pid: Int32 = 0
  var number: Int?
  private var watch: DispatchSourceFileSystemObject?
  private var file: FileHandle?
  private var path: URL?
  private var offset: UInt64 = 0
  private var identity: UInt64 = 0
  private var pending = false
  private var stamp: UInt64 = 0
  private let dir: URL
  init(directory: URL) { dir = directory }
  private let patterns = [
    "SetDockBadgeCount count: ", "applied dock badge: ", "dock icon shown, reapply badge: ",
  ].map { Data($0.utf8) }
  var changed: (() -> Void)?
  func stop() {
    stamp &+= 1
    if let src = watch { src.cancel() }
    watch = nil
    file = nil
    offset = 0
    identity = 0
    pid = 0
    number = nil
    path = nil
    pending = false
  }
  func refresh(_ current: Int32) {
    if pid != current {
      stop()
      pid = current
    }
    guard pid > 0 else { return }
    let fm = FileManager.default
    guard let names = try? fm.contentsOfDirectory(atPath: dir.path) else {
      stop()
      return
    }
    let logs = names.filter {
      $0.range(of: #"^saman_[0-9]{4}\.[0-9]{4}\.[0-9]+\.log$"#, options: .regularExpression) != nil
    }
    .sorted { $0.compare($1, options: .numeric) == .orderedDescending }
    guard let first = logs.first else {
      stop()
      return
    }
    let candidate = dir.appendingPathComponent(first)
    guard let meta = try? fm.attributesOfItem(atPath: candidate.path),
      meta[.type] as? FileAttributeType == .typeRegular,
      let inode = meta[.systemFileNumber] as? UInt64
    else {
      stop()
      return
    }
    if candidate == path && inode == identity && file != nil {
      readDelta()
      return
    }
    let last = number
    stop()
    pid = current
    number = last
    path = candidate
    identity = inode
    guard let handle = try? FileHandle(forReadingFrom: candidate) else {
      stop()
      return
    }
    file = handle
    let src = DispatchSource.makeFileSystemObjectSource(
      fileDescriptor: handle.fileDescriptor, eventMask: [.extend, .write, .rename, .delete],
      queue: .main)
    src.setCancelHandler { try? handle.close() }
    let generation = stamp
    src.setEventHandler { [weak self] in
      guard let p = self, p.stamp == generation, !p.pending else { return }
      p.pending = true
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in
        guard let z = self, z.stamp == generation else { return }
        z.pending = false
        z.readDelta()
      }
    }
    watch = src
    src.resume()
    readDelta()
    if number == nil {
      for old in logs.dropFirst().prefix(3) {
        let previous = dir.appendingPathComponent(old)
        guard let attrs = try? fm.attributesOfItem(atPath: previous.path),
          attrs[.type] as? FileAttributeType == .typeRegular
        else { continue }
        if let h = try? FileHandle(forReadingFrom: previous) {
          defer { try? h.close() }
          if let n = latest(h, after: 0).0 {
            number = n
            changed?()
            break
          }
        }
      }
    }
  }
  func readDelta() {
    guard let h = file else { return }
    let (v, end) = latest(h, after: offset)
    offset = end
    if let n = v, n != number {
      number = n
      changed?()
    }
  }
  func latest(_ h: FileHandle, after: UInt64) -> (Int?, UInt64) {
    guard let size = try? h.seekToEnd(), size > 0 else { return (nil, 0) }
    if size == after { return (nil, size) }
    let lo: UInt64 = after > size ? 0 : (after > 512 ? after - 512 : 0)
    var end = size
    while end > lo {
      let begin = max(lo, end > 262144 ? end - 262144 : 0)
      do {
        try h.seek(toOffset: begin)
        guard let d = try h.read(upToCount: Int(end - begin)) else { break }
        if let n = lastEvent(d) { return (n, size) }
      } catch { break }
      if begin == lo { break }
      end = begin + 512
    }
    return (nil, size)
  }
  func lastEvent(_ d: Data) -> Int? {
    let tag = Data("[\(pid):".utf8)
    let kind = Data("[chat_app_shim] ".utf8)
    var result: Int?
    var best = -1
    for marker in patterns {
      var hi = d.endIndex
      while hi > 0, let span = d.range(of: marker, options: .backwards, in: 0..<hi) {
        if span.lowerBound <= best { break }
        hi = span.lowerBound
        let prefix = d[max(0, hi - 384)..<hi]
        let line = prefix[(prefix.lastIndex(of: 10).map { $0 + 1 } ?? prefix.startIndex)..<hi]
        guard line.starts(with: tag), line.range(of: kind) != nil else { continue }
        let digits = d[span.upperBound...].prefix(9).prefix { $0 >= 48 && $0 <= 57 }
        if !digits.isEmpty, let n = Int(String(decoding: digits, as: UTF8.self)) {
          best = hi
          result = n
          break
        }
      }
    }
    return result
  }
}
