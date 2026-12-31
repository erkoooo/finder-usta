import Foundation

/// What of the clipboard becomes a file. Knows nothing of the screen.
enum PanoKurali {
  /// The address of the picture in what a browser puts into the clipboard. Only if the picture is all there is.
  static func adres(_ html: String) -> URL? {
    guard let r = try? NSRegularExpression(pattern: "<img\\b[^>]*?\\ssrc\\s*=\\s*(?:\"([^\"]*)\"|'([^']*)')", options: [.caseInsensitive, .dotMatchesLineSeparators]) else { return nil }
    let m = r.matches(in: html, range: NSRange(html.startIndex..., in: html))
    guard m.count == 1, let y = [1, 2].compactMap({ Range(m[0].range(at: $0), in: html) }).first else { return nil }
    let s = html[y].replacingOccurrences(of: "&amp;", with: "&").trimmingCharacters(in: .whitespacesAndNewlines)
    guard let u = URL(string: s) ?? s.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed).flatMap(URL.init), ["http", "https", "data"].contains(u.scheme?.lowercased() ?? "") else { return nil }
    return u
  }

  /// A name for a file out of the first words of a text. Nothing if there is no word in it.
  static func ad(_ metin: String) -> String? {
    guard let satir = metin.split(whereSeparator: { $0.isNewline }).first(where: { $0.contains { $0.isLetter || $0.isNumber } }) else { return nil }
    let temiz = String(satir.map { "/:\\".contains($0) || $0.unicodeScalars.contains { $0.properties.generalCategory == .control } ? " " : $0 })
    var ad = ""
    for s in temiz.split(separator: " ") {
      let k = ad.isEmpty ? String(s) : ad + " " + s
      if k.count > 40 { if ad.isEmpty { ad = String(k.prefix(40)) }; break }
      ad = k
    }
    while let c = ad.last, ".,;:!?-–".contains(c) || c == " " { ad.removeLast() }
    while ad.first == "." { ad.removeFirst() }
    return ad.isEmpty ? nil : ad
  }

  /// Is the text only an address? Safari puts one beside a copied picture.
  static func sadeceAdres(_ s: String) -> Bool {
    let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
    return !t.contains { $0.isWhitespace } && ["http://", "https://", "data:", "file://", "blob:"].contains { t.lowercased().hasPrefix($0) }
  }

  static func uzanti(_ tur: String) -> String? {
    ["public.jpeg": "jpg", "public.png": "png", "org.webmproject.webp": "webp", "public.webp": "webp", "com.compuserve.gif": "gif", "public.heic": "heic", "public.heif": "heif", "public.avif": "avif", "public.tiff": "tiff", "com.microsoft.bmp": "bmp", "public.jpeg-2000": "jp2", "public.jpeg-xl": "jxl", "com.microsoft.ico": "ico"][tur]
  }
}
