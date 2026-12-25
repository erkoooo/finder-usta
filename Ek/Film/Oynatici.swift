import AVFoundation

/// Plays a film that macOS can't open. The engine decodes it piece by piece, about a second ahead, and macOS shows it in time.
final class Oynatici {
  enum Durum { case oynuyor, duruyor, bitti }
  let katman = AVSampleBufferDisplayLayer(), bilgi: FilmBilgi
  /// Called on the main thread
  var degisti: ((Durum) -> Void)?
  private let ses = AVSampleBufferAudioRenderer(), saat = AVSampleBufferRenderSynchronizer(), film: OpaquePointer, kilit = NSCondition()
  /// Under `kilit`
  private var kapandi = false, oynasin = false, hedefe: Double?
  private var durum = Durum.duruyor { didSet { if durum != oldValue { let d = durum; DispatchQueue.main.async { self.degisti?(d) } } } }
  private var ilkKare: (() -> Void)?

  init?(_ u: URL) {
    var b = FilmBilgi()
    guard let f = film_ac(u.path, 1, 1, &b) else { return nil }
    guard b.video != 0 else { film_kapat(f); return nil }
    (film, bilgi) = (f, b)
    katman.videoGravity = .resize
    saat.addRenderer(katman)
    if b.ses != 0 { saat.addRenderer(ses) }
  }

  var sure: Double { bilgi.sure }
  var simdi: Double { let s = CMTimebaseGetTime(saat.timebase).seconds; return s.isFinite ? max(0, s) : 0 }
  /// As it is to be seen, already turned
  var boyut: CGSize { let b = CGSize(width: CGFloat(bilgi.en), height: CGFloat(bilgi.boy)); return bilgi.don % 180 == 0 ? b : CGSize(width: b.height, height: b.width) }

  /// Shows the first picture and calls `hazir` then.
  func basla(oyna: Bool, _ hazir: @escaping () -> Void) {
    (oynasin, ilkKare, hedefe) = (oyna, hazir, 0)
    let t = Thread { [self] in dongu() }
    t.qualityOfService = .userInteractive
    t.stackSize = 4 << 20
    t.start()
  }

  func oyna(_ evet: Bool) {
    kilit.lock()
    if evet, durum == .bitti { hedefe = 0 }
    oynasin = evet
    if hedefe == nil { saat.rate = evet ? 1 : 0; durum = evet ? .oynuyor : .duruyor }
    kilit.broadcast()
    kilit.unlock()
  }

  func git(_ z: Double) { kilit.lock(); if durum == .bitti { durum = .duruyor }; hedefe = max(0, z); kilit.broadcast(); kilit.unlock() }

  func kapat() {
    kilit.lock()
    (kapandi, degisti) = (true, nil)
    saat.rate = 0
    kilit.broadcast()
    kilit.unlock()
  }

  // MARK: The thread that reads

  private func zamanKoy(_ z: Double) { saat.setRate(0, time: CMTime(seconds: z, preferredTimescale: 90000)) }

  private func dongu() {
    defer { katman.flushAndRemoveImage(); ses.flush(); film_kapat(film) }
    // hedef: after a jump, from here on it is to be seen. dolana: how far it is read before it starts.
    var hedef: Double?, dolana: Double?, sonZaman = 0.0, sonda = false
    while true {
      kilit.lock()
      if kapandi { kilit.unlock(); return }
      if let g = hedefe {
        hedefe = nil
        saat.rate = 0
        kilit.unlock()
        katman.flush()
        ses.flush()
        if ilkKare == nil { _ = film_git(film, g) }
        (hedef, dolana, sonZaman, sonda) = (g, nil, g, false)
        continue
      }
      let dolu = dolana == nil && hedef == nil && sonZaman > simdi + 1.2
      if sonda || dolu {
        if sonda, durum == .oynuyor, simdi >= sonZaman { saat.rate = 0; oynasin = false; durum = .bitti }
        kilit.wait(until: Date(timeIntervalSinceNow: durum == .oynuyor ? 0.02 : 0.2))
        kilit.unlock()
        continue
      }
      kilit.unlock()

      var p = FilmParca()
      film_oku(film, &p)
      if p.tur == 1, let k = p.kare?.takeRetainedValue() {
        // On the way to the place it is only decoded, not shown.
        if let h = hedef, p.zaman < h - 0.001, sure <= 0 || h < sure - 0.2 { continue }
        if hedef != nil {
          zamanKoy(p.zaman)
          (hedef, dolana, sonZaman) = (nil, p.zaman + 0.35, p.zaman)
        }
        if katman.status == .failed { katman.flush() }
        if let s = Oynatici.kareden(k, p.zaman) { katman.enqueue(s) }
        sonZaman = max(sonZaman, p.zaman)
        if let i = ilkKare { ilkKare = nil; DispatchQueue.main.async(execute: i) }
      } else if p.tur == 2, let v = p.ses {
        defer { free(v) }
        if hedef == nil, p.zaman >= simdi - 0.1, let s = sesten(v, Int(p.adet), p.zaman) { ses.enqueue(s); sonZaman = max(sonZaman, p.zaman) }
      } else if p.tur <= 0 {
        sonda = true
        if let h = hedef { zamanKoy(h); (hedef, sonZaman) = (nil, h) }
        if dolana == nil, durum != .oynuyor { dolana = 0 }
        if let i = ilkKare { ilkKare = nil; DispatchQueue.main.async(execute: i) }
      }
      if let d = dolana, sonda || p.zaman >= d {
        dolana = nil
        kilit.lock()
        if hedefe == nil, !kapandi { saat.rate = oynasin ? 1 : 0; durum = oynasin ? .oynuyor : .duruyor }
        kilit.unlock()
      }
    }
  }

  private static func kareden(_ k: CVPixelBuffer, _ z: Double) -> CMSampleBuffer? {
    var b: CMVideoFormatDescription?, s: CMSampleBuffer?
    guard CMVideoFormatDescriptionCreateForImageBuffer(allocator: nil, imageBuffer: k, formatDescriptionOut: &b) == noErr, let bicim = b else { return nil }
    var t = CMSampleTimingInfo(duration: .invalid, presentationTimeStamp: CMTime(seconds: z, preferredTimescale: 90000), decodeTimeStamp: .invalid)
    CMSampleBufferCreateReadyWithImageBuffer(allocator: nil, imageBuffer: k, formatDescription: bicim, sampleTiming: &t, sampleBufferOut: &s)
    return s
  }

  private lazy var sesBicimi: CMAudioFormatDescription? = {
    let k = UInt32(bilgi.kanal)
    var a = AudioStreamBasicDescription(mSampleRate: Double(bilgi.hiz), mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked, mBytesPerPacket: 4 * k, mFramesPerPacket: 1, mBytesPerFrame: 4 * k, mChannelsPerFrame: k, mBitsPerChannel: 32, mReserved: 0)
    var b: CMAudioFormatDescription?
    CMAudioFormatDescriptionCreate(allocator: nil, asbd: &a, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &b)
    return b
  }()

  private func sesten(_ v: UnsafeMutablePointer<Float>, _ n: Int, _ z: Double) -> CMSampleBuffer? {
    let boy = n * Int(bilgi.kanal) * 4
    var b: CMBlockBuffer?, s: CMSampleBuffer?
    guard let bicim = sesBicimi, CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: boy, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: boy, flags: kCMBlockBufferAssureMemoryNowFlag, blockBufferOut: &b) == noErr, let blok = b else { return nil }
    guard CMBlockBufferReplaceDataBytes(with: v, blockBuffer: blok, offsetIntoDestination: 0, dataLength: boy) == noErr else { return nil }
    CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: blok, formatDescription: bicim, sampleCount: n, presentationTimeStamp: CMTime(seconds: z, preferredTimescale: CMTimeScale(bilgi.hiz)), packetDescriptions: nil, sampleBufferOut: &s)
    return s
  }
}
