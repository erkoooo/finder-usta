import AppKit
import QuickLookThumbnailing
import os

/// Gives Finder a picture for films it can't open itself.
@objc(FinderUstaResim) final class FinderUstaResim: QLThumbnailProvider {
  override func provideThumbnail(for i: QLFileThumbnailRequest, _ bitti: @escaping (QLThumbnailReply?, Error?) -> Void) {
    let enCok = i.maximumSize, olcek = i.scale, yol = i.fileURL.path, ad = i.fileURL.lastPathComponent
    DispatchQueue.global(qos: .userInitiated).async {
      let t = Date()
      var en: Int32 = 0, boy: Int32 = 0
      guard let p = film_resim(yol, Int32(max(enCok.width, enCok.height) * olcek), &en, &boy), en > 0, boy > 0 else { return bitti(nil, CocoaError(.fileReadCorruptFile)) }
      let veri = Data(bytesNoCopy: p, count: Int(en) * Int(boy) * 4, deallocator: .free)
      let bicim = CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
      guard let s = CGDataProvider(data: veri as CFData), let renk = CGColorSpace(name: CGColorSpace.sRGB), let r = CGImage(width: Int(en), height: Int(boy), bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: Int(en) * 4, space: renk, bitmapInfo: bicim, provider: s, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else { return bitti(nil, CocoaError(.fileReadCorruptFile)) }
      let o = min(enCok.width / CGFloat(en), enCok.height / CGFloat(boy)), b = CGSize(width: CGFloat(en) * o, height: CGFloat(boy) * o)
      Logger(subsystem: "local.finderusta", category: "resim").notice("\(ad, privacy: .public) \(en)x\(boy) \(Int(Date().timeIntervalSince(t) * 1000)) ms")
      bitti(QLThumbnailReply(contextSize: b, currentContextDrawing: {
        guard let c = NSGraphicsContext.current?.cgContext else { return false }
        c.interpolationQuality = .high
        c.draw(r, in: CGRect(origin: .zero, size: b))
        return true
      }), nil)
    }
  }
}
