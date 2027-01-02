import AppKit
import SwiftUI

/// "Medya bilgisi" in Finder's menu: a small window with everything about the picture and the sound of a file, and nothing else.
/// It is made only of what macOS itself offers, so on every Mac it looks like the macOS that runs there.
final class Medya {
  static let haber = Notification.Name("local.finderusta.app.medya")
  struct Bolum: Identifiable { let id: Int, ad: String; var satirlar = [(ad: String, deger: String)]() }
  private var uyari: NSObjectProtocol?, pencere: MedyaPenceresi?, sonIstek = 0
  var calisiyor: Bool { uyari != nil }

  func basla() {
    dur()
    uyari = DistributedNotificationCenter.default().addObserver(forName: Medya.haber, object: nil, queue: .main) { [weak self] n in if let y = n.object as? String { self?.ac(y) } }
  }
  func dur() {
    if let u = uyari { DistributedNotificationCenter.default().removeObserver(u) }
    uyari = nil
    pencere?.close()
  }

  private func ac(_ yol: String) {
    sonIstek += 1
    let no = sonIstek, yer = NSEvent.mouseLocation
    DispatchQueue.global(qos: .userInitiated).async {
      let b = Medya.oku(yol)
      iz("medya: \(b.map { $0.ad }.joined(separator: ", "))")
      DispatchQueue.main.async { if no == self.sonIstek { self.goster(b, yer) } }
    }
  }

  static func oku(_ yol: String) -> [Bolum] {
    guard let c = medya_bilgi(yol) else { return [] }
    defer { free(c) }
    var r = [Bolum]()
    for s in String(cString: c).split(separator: "\n") {
      if s.hasPrefix("# ") { r.append(Bolum(id: r.count, ad: String(s.dropFirst(2)))); continue }
      let p = s.split(separator: "\t", maxSplits: 1).map(String.init)
      if p.count == 2, !r.isEmpty { r[r.count - 1].satirlar.append((p[0], p[0] == "Dil" ? dil(p[1]) : p[1])) }
    }
    return r
  }

  /// Films use older short names for some languages.
  private static func dil(_ k: String) -> String {
    let eski = ["ger": "de", "fre": "fr", "dut": "nl", "chi": "zh", "cze": "cs", "gre": "el", "per": "fa", "rum": "ro", "slo": "sk", "alb": "sq", "arm": "hy", "geo": "ka", "ice": "is", "mac": "mk", "may": "ms", "baq": "eu"]
    let d = k.lowercased()
    guard let a = Locale(identifier: "tr").localizedString(forLanguageCode: eski[d] ?? d) else { return k }
    return a.prefix(1).uppercased(with: Locale(identifier: "tr")) + a.dropFirst()
  }

  private func goster(_ b: [Bolum], _ fare: NSPoint) {
    let g = NSHostingController(rootView: MedyaGorunumu(bolumler: b)), yeni = pencere == nil
    let p = pencere ?? MedyaPenceresi(contentRect: NSRect(x: 0, y: 0, width: 340, height: 300), styleMask: [.titled, .closable, .resizable, .nonactivatingPanel], backing: .buffered, defer: false)
    pencere = p
    (p.title, p.isReleasedWhenClosed, p.hidesOnDeactivate, p.isFloatingPanel, p.contentViewController) = ("Medya bilgisi", false, false, false, g)
    p.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
    p.standardWindowButton(.miniaturizeButton)?.isHidden = true
    p.standardWindowButton(.zoomButton)?.isHidden = true
    let e = (NSScreen.screens.first { $0.frame.contains(fare) } ?? NSScreen.main)?.visibleFrame ?? .zero
    let satir = b.reduce(0) { $0 + $1.satirlar.count }, buyuk = MedyaGorunumu.gruplu
    let boy = b.isEmpty ? 120 : min(e.height * 0.85, CGFloat(satir) * (buyuk ? 30 : 20) + CGFloat(b.count) * (buyuk ? 52 : 38) + 30)
    let ust = yeni || !p.isVisible ? NSPoint(x: min(max(fare.x + 12, e.minX + 8), e.maxX - 348), y: max(min(fare.y + 20, e.maxY - 8), e.minY + boy + 40)) : NSPoint(x: p.frame.minX, y: p.frame.maxY)
    p.contentMinSize = NSSize(width: 280, height: 100)
    p.setContentSize(NSSize(width: 340, height: boy))
    p.setFrameTopLeftPoint(ust)
    p.makeKeyAndOrderFront(nil)
  }
}

final class MedyaPenceresi: NSPanel {
  override var canBecomeKey: Bool { true }
  override func cancelOperation(_ s: Any?) { close() }
  /// The app has no menu of its own, so these keys are answered here.
  override func performKeyEquivalent(with e: NSEvent) -> Bool {
    guard e.modifierFlags.intersection([.command, .shift, .option, .control]) == .command else { return super.performKeyEquivalent(with: e) }
    switch e.charactersIgnoringModifiers?.lowercased() {
    case "w": close(); return true
    case "c": return NSApp.sendAction(#selector(NSText.copy(_:)), to: nil, from: self)
    default: return super.performKeyEquivalent(with: e)
    }
  }
}

private struct MedyaGorunumu: View {
  let bolumler: [Medya.Bolum]
  /// From Ventura on macOS shows such lists in groups, before that as in the window "Informationen".
  static var gruplu: Bool { if #available(macOS 13, *) { return true }; return false }

  var body: some View {
    if bolumler.isEmpty {
      Text("Bu dosyadan medya bilgisi okunamadı.").foregroundColor(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity).padding()
    } else if #available(macOS 13, *) {
      Form {
        ForEach(bolumler) { b in
          Section(b.ad) {
            ForEach(b.satirlar.indices, id: \.self) { i in LabeledContent(b.satirlar[i].ad) { Text(b.satirlar[i].deger).textSelection(.enabled).multilineTextAlignment(.trailing) } }
          }
        }
      }.formStyle(.grouped).controlSize(.small)
    } else {
      ScrollView {
        VStack(alignment: .leading, spacing: 8) {
          ForEach(bolumler) { b in
            if b.id > 0 { Divider() }
            Text(b.ad).font(.system(size: 11, weight: .bold))
            VStack(spacing: 4) {
              ForEach(b.satirlar.indices, id: \.self) { i in
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                  Text(b.satirlar[i].ad + ":").foregroundColor(.secondary).frame(width: 110, alignment: .trailing)
                  Text(b.satirlar[i].deger).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                }.font(.system(size: 11))
              }
            }
          }
        }.padding(12)
      }
    }
  }
}
