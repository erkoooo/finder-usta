import AppKit

/// Keeps sticks free of Mac leftovers: .DS_Store and the ._ files beside every file. Only on disks in FAT and similar formats, which other devices read.
/// Disks in Mac format never get ._ files, and there Finder needs its .DS_Store.
final class Usb {
  private let kuyruk = DispatchQueue(label: "local.finderusta.usb", qos: .utility), kilit = NSLock()
  private var uyarilar = [NSObjectProtocol]()
  /// Only on `kuyruk`
  private var akislar = [String: FSEventStreamRef](), bekleyen = Set<String>(), sirada = false
  /// Disks that are to be ejected right now. Also read while a disk is being searched.
  private var cikan = Set<String>()
  private(set) var calisiyor = false

  func basla() {
    dur()
    calisiyor = true
    let m = NSWorkspace.shared.notificationCenter
    let yol = { (n: Notification) in (n.userInfo?[NSWorkspace.volumeURLUserInfoKey] as? URL)?.path }
    uyarilar.append(m.addObserver(forName: NSWorkspace.didMountNotification, object: nil, queue: .main) { [weak self] n in if let y = yol(n) { self?.takildi(y) } })
    uyarilar.append(m.addObserver(forName: NSWorkspace.willUnmountNotification, object: nil, queue: .main) { [weak self] n in if let y = yol(n) { self?.cikiyor(y) } })
    for u in FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: nil, options: []) ?? [] { takildi(u.path) }
  }

  func dur() {
    guard calisiyor else { return }
    calisiyor = false
    uyarilar.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
    uyarilar = []
    birak(nil)
    kuyruk.async { for y in Array(self.akislar.keys) { self.kapat(y) }; self.bekleyen = [] }
  }

  private func birak(_ y: String?) { kilit.lock(); if let y = y { cikan.insert(y) } else { cikan = ["*"] }; kilit.unlock() }
  private func gidiyor(_ y: String) -> Bool { kilit.lock(); defer { kilit.unlock() }; return cikan.contains(y) || cikan.contains("*") }

  /// A disk in a format that is not Apple's, which can be written on
  static func uygun(_ yol: String) -> Bool {
    var s = statfs()
    guard yol.hasPrefix("/Volumes/"), statfs(yol, &s) == 0, s.f_flags & UInt32(MNT_LOCAL) != 0, s.f_flags & UInt32(MNT_RDONLY) == 0 else { return false }
    let tur = withUnsafeBytes(of: &s.f_fstypename) { String(cString: $0.bindMemory(to: CChar.self).baseAddress!) }.lowercased()
    return ["msdos", "exfat"].contains(tur) || tur.contains("ntfs")
  }

  private func takildi(_ yol: String) {
    guard Usb.uygun(yol) else { return }
    kilit.lock(); cikan.remove(yol); cikan.remove("*"); kilit.unlock()
    kuyruk.async {
      self.dinle(yol)
      // What was left there earlier, or by another Mac
      var n = 0, silinen = 0
      // Not with FileManager: it hides the ._ files.
      var kok = [strdup(yol), nil]
      defer { free(kok[0]) }
      guard let agac = fts_open(&kok, FTS_PHYSICAL | FTS_NOCHDIR | FTS_XDEV | FTS_NOSTAT, nil) else { return }
      defer { fts_close(agac) }
      while let e = fts_read(agac) {
        n += 1
        if n % 50 == 0, self.gidiyor(yol) { return }
        guard Int32(e.pointee.fts_info) != FTS_DP, let y = String(validatingUTF8: e.pointee.fts_path), Usb.artikMi(y) else { continue }
        if Usb.sil(y) == true { silinen += 1 } else { self.bekleyen.insert(y) }
      }
      iz("usb \(yol): \(silinen) silindi, \(self.bekleyen.count) bekliyor")
      self.sirala()
    }
  }

  /// One last look, because Finder writes its notes when a window closes.
  private func cikiyor(_ yol: String) {
    guard Usb.uygun(yol) else { return }
    birak(yol)
    kuyruk.sync {
      self.kapat(yol)
      let benim = self.bekleyen.filter { $0.hasPrefix(yol + "/") }
      self.bekleyen.subtract(benim)
      benim.forEach { _ = Usb.sil($0, hemen: true) }
      _ = Usb.sil(yol + "/.DS_Store", hemen: true)
    }
    // Something was still in use and the disk has stayed.
    DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in if let self = self, self.calisiyor, Usb.uygun(yol) { self.takildi(yol) } }
  }

  // MARK: Watching

  private func dinle(_ yol: String) {
    guard akislar[yol] == nil else { return }
    var c = FSEventStreamContext(version: 0, info: Unmanaged.passUnretained(self).toOpaque(), retain: nil, release: nil, copyDescription: nil)
    let geri: FSEventStreamCallback = { _, ben, _, yollar, _, _ in
      guard let ben = ben, let y = unsafeBitCast(yollar, to: NSArray.self) as? [String] else { return }
      Unmanaged<Usb>.fromOpaque(ben).takeUnretainedValue().duy(y)
    }
    let bayrak = UInt32(kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagNoDefer)
    guard let a = FSEventStreamCreate(nil, geri, &c, [yol] as CFArray, FSEventStreamEventId(kFSEventStreamEventIdSinceNow), 0.5, bayrak) else { return }
    FSEventStreamSetDispatchQueue(a, kuyruk)
    FSEventStreamStart(a)
    akislar[yol] = a
  }

  private func kapat(_ yol: String) {
    guard let a = akislar.removeValue(forKey: yol) else { return }
    FSEventStreamStop(a)
    FSEventStreamInvalidate(a)
    FSEventStreamRelease(a)
  }

  private func duy(_ yollar: [String]) {
    let y = yollar.filter { Usb.artikMi($0) }
    guard !y.isEmpty else { return }
    bekleyen.formUnion(y)
    sirala()
  }

  /// Waits a moment, so that Finder is done with the file.
  private func sirala() {
    guard !sirada, !bekleyen.isEmpty else { return }
    sirada = true
    kuyruk.asyncAfter(deadline: .now() + 1) {
      self.sirada = false
      for y in self.bekleyen where Usb.sil(y) != false { self.bekleyen.remove(y) }
      self.sirala()
    }
  }

  // MARK: One file

  static func artikMi(_ yol: String) -> Bool { let ad = (yol as NSString).lastPathComponent; return ad == ".DS_Store" || (ad.hasPrefix("._") && ad.count > 2) }

  /// Deletes it only if it is what its name says: Finder's notes or a Mac side file.
  /// - Returns: true if it is gone, nothing if it is something else, false if it has to wait because it or its file is still being written
  static func sil(_ yol: String, hemen: Bool = false) -> Bool? {
    var s = stat()
    guard lstat(yol, &s) == 0 else { return true }
    guard s.st_mode & S_IFMT == S_IFREG else { return nil }
    let ad = (yol as NSString).lastPathComponent
    if !hemen {
      let simdi = Int(Date().timeIntervalSince1970), yeni = { (x: stat) in abs(simdi - x.st_mtimespec.tv_sec) < 2 }
      if yeni(s) { return false }
      var asil = stat()
      let yanindaki = (yol as NSString).deletingLastPathComponent + "/" + String(ad.dropFirst(2))
      if ad.hasPrefix("._"), lstat(yanindaki, &asil) == 0, yeni(asil) { return false }
    }
    let f = open(yol, O_RDONLY | O_NOFOLLOW)
    guard f >= 0 else { return nil }
    var b = [UInt8](repeating: 0, count: 8)
    let n = read(f, &b, 8)
    close(f)
    let bizim = n == 0 || (ad == ".DS_Store" ? Array(b) == [0, 0, 0, 1, 0x42, 0x75, 0x64, 0x31] : Array(b.prefix(4)) == [0, 5, 0x16, 7])
    guard bizim else { return nil }
    return unlink(yol) == 0 ? true : nil
  }
}
