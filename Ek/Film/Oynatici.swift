import os
private let sk = Logger(subsystem: "local.finderusta", category: "film")
import AVFoundation

/// Plays a film that macOS can't open. The engine decodes it piece by piece, about a second ahead, and macOS shows it in time.
final class Oynatici {
  enum Durum { case oynuyor, duruyor, bitti }
  let katman = AVSampleBufferDisplayLayer(), bilgi: FilmBilgi
  /// Called on the main thread
  var degisti: ((Durum) -> Void)?
  private let saat: CMTimebase, ses: Ses?, film: OpaquePointer, kilit = NSCondition()
  /// Under `kilit`
  private var kapandi = false, oynasin = false, hedefe: Double?
  private var durum = Durum.duruyor { didSet { if durum != oldValue { let d = durum; DispatchQueue.main.async { self.degisti?(d) } } } }
  private var ilkKare: (() -> Void)?

  init?(_ u: URL) {
    var b = FilmBilgi()
    guard let f = film_ac(u.path, 1, 1, &b) else { return nil }
    guard b.video != 0 else { film_kapat(f); return nil }
    var t: CMTimebase?
    CMTimebaseCreateWithSourceClock(allocator: nil, sourceClock: CMClockGetHostTimeClock(), timebaseOut: &t)
    guard let saat = t else { film_kapat(f); return nil }
    (film, bilgi, self.saat) = (f, b, saat)
    ses = b.ses != 0 ? Ses(hiz: Double(b.hiz), kanal: Int(b.kanal)) : nil
    katman.videoGravity = .resize
    katman.controlTimebase = saat
  }

  var sure: Double { bilgi.sure }
  var simdi: Double { let s = CMTimebaseGetTime(saat).seconds; return s.isFinite ? max(0, s) : 0 }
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
    if hedefe == nil { yurut(evet); durum = evet ? .oynuyor : .duruyor }
    kilit.broadcast()
    kilit.unlock()
  }

  func git(_ z: Double) { kilit.lock(); if durum == .bitti { durum = .duruyor }; hedefe = max(0, z); kilit.broadcast(); kilit.unlock() }

  func kapat() {
    kilit.lock()
    (kapandi, degisti) = (true, nil)
    yurut(false)
    kilit.broadcast()
    kilit.unlock()
  }

  // MARK: The thread that reads

  private func zamanKoy(_ z: Double) { CMTimebaseSetTime(saat, time: CMTime(seconds: z, preferredTimescale: 90000)) }
  private func yurut(_ evet: Bool) { CMTimebaseSetRate(saat, rate: evet ? 1 : 0); ses?.yurut(evet) }

  /// The sound leads. Its clock runs a little differently, and the picture follows it.
  private func esle() {
    guard CMTimebaseGetRate(saat) > 0, let z = ses?.simdi else { return }
    if abs(z - simdi) > 0.04 { zamanKoy(z) }
  }

  private func dongu() {
    defer { katman.flushAndRemoveImage(); ses?.kapat(); film_kapat(film) }
    // hedef: after a jump, from here on it is to be seen. dolana: how far it is read before it starts.
    var hedef: Double?, dolana: Double?, sonZaman = 0.0, sonda = false
    while true {
      kilit.lock()
      if kapandi { kilit.unlock(); return }
      if let g = hedefe {
        hedefe = nil
        yurut(false)
        kilit.unlock()
        katman.flush()
        ses?.bosalt()
        if ilkKare == nil { _ = film_git(film, g) }
        (hedef, dolana, sonZaman, sonda) = (g, nil, g, false)
        continue
      }
      let dolu = dolana == nil && hedef == nil && sonZaman > simdi + 1.2
      if sonda || dolu {
        esle()
        if sonda, durum == .oynuyor, simdi >= sonZaman { yurut(false); oynasin = false; durum = .bitti }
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
        if hedef == nil { ses?.ekle(v, Int(p.adet), p.zaman); sonZaman = max(sonZaman, p.zaman) }
      } else if p.tur <= 0 {
        sonda = true
        if let h = hedef { zamanKoy(h); (hedef, sonZaman) = (nil, h) }
        if dolana == nil, durum != .oynuyor { dolana = 0 }
        if let i = ilkKare { ilkKare = nil; DispatchQueue.main.async(execute: i) }
      }
      if let d = dolana, sonda || p.zaman >= d {
        dolana = nil
        kilit.lock()
        if hedefe == nil, !kapandi { yurut(oynasin); durum = oynasin ? .oynuyor : .duruyor }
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
}

/// The sound of a film. Goes straight to the speakers, because the usual partner of the picture layer isn't allowed inside a preview.
/// Only from the thread that reads, or under its lock.
private final class Ses {
  private let motor = AVAudioEngine(), calan = AVAudioPlayerNode(), bicim: AVAudioFormat, kilit = NSLock()
  /// The time of the film at which the first sound in the queue belongs, and up to where the queue reaches
  private var say = 0
  private var bas: Double?, son = 0.0, yuruyor = false

  init?(hiz: Double, kanal: Int) {
    // Without a loudspeaker the engine would not only fail but take the whole preview with it.
    sk.notice("SES kuruluyor \(hiz) \(kanal)")
    var a = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    var aygit = AudioObjectID(0), boy = UInt32(MemoryLayout<AudioObjectID>.size)
    guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, &boy, &aygit) == noErr, aygit != 0, let b = AVAudioFormat(standardFormatWithSampleRate: hiz, channels: AVAudioChannelCount(kanal)) else { return nil }
    guard motor.outputNode.outputFormat(forBus: 0).sampleRate > 0 else { return nil }
    bicim = b
    motor.attach(calan)
    motor.connect(calan, to: motor.mainMixerNode, format: b)
    motor.mainMixerNode.installTap(onBus: 0, bufferSize: 4096, format: nil) { [weak self] t, _ in
      guard let y = t.floatChannelData?[0] else { return }
      var m: Float = 0; for i in 0..<Int(t.frameLength) { m = max(m, abs(y[i])) }
      self?.say += 1; if (self?.say ?? 0) % 8 == 0 { sk.notice("SES seviye \(m) konum \(self?.simdi ?? -1)") }
    }
    motor.prepare()
    do { try motor.start(); sk.notice("SES motor çalışıyor, aygıt \(aygit)") } catch { sk.notice("SES motor: \(error.localizedDescription, privacy: .public)"); return nil }
  }

  /// Which time of the film is to be heard right now
  var simdi: Double? {
    kilit.lock(); defer { kilit.unlock() }
    guard yuruyor, let b = bas, let r = calan.lastRenderTime, r.isSampleTimeValid, let t = calan.playerTime(forNodeTime: r), t.sampleTime > 0 else { return nil }
    let z = b + Double(t.sampleTime) / t.sampleRate - motor.outputNode.presentationLatency
    return z < son ? z : nil
  }

  func ekle(_ v: UnsafeMutablePointer<Float>, _ n: Int, _ z: Double) {
    kilit.lock(); defer { kilit.unlock() }
    if bas == nil { (bas, son) = (z, z) }
    // A hole in the sound, or something twice
    let bosluk = Int((z - son) * bicim.sampleRate)
    if bosluk > 256, bosluk < Int(10 * bicim.sampleRate) { koy(nil, bosluk) } else if bosluk < -4096 { return }
    koy(v, n)
  }

  private func koy(_ v: UnsafeMutablePointer<Float>?, _ n: Int) {
    guard n > 0, let t = AVAudioPCMBuffer(pcmFormat: bicim, frameCapacity: AVAudioFrameCount(n)), let y = t.floatChannelData else { return }
    t.frameLength = AVAudioFrameCount(n)
    let k = Int(bicim.channelCount)
    for c in 0..<k { for i in 0..<n { y[c][i] = v.map { $0[i * k + c] } ?? 0 } }
    calan.scheduleBuffer(t, completionHandler: nil)
    son += Double(n) / bicim.sampleRate
  }

  func yurut(_ evet: Bool) {
    kilit.lock(); defer { kilit.unlock() }
    guard evet != yuruyor else { return }
    if evet, !motor.isRunning { guard (try? motor.start()) != nil else { return } }
    yuruyor = evet
    if evet { calan.play() } else { calan.pause() }
  }

  func bosalt() { kilit.lock(); calan.stop(); (bas, yuruyor) = (nil, false); kilit.unlock() }
  func kapat() { bosalt(); motor.stop() }
}
