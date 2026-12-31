import Cocoa
import Quartz
import UniformTypeIdentifiers

/// What the space bar shows for a ZIP: what is in it, as a list of Finder.
@objc(FinderUstaZip) final class FinderUstaZip: NSViewController, QLPreviewingController, NSOutlineViewDataSource, NSOutlineViewDelegate {
  private let liste = ZipListesi(), baslik = NSTextField(labelWithString: "")
  private var kok = ZipOku.Dal("", true), simgeler = [String: NSImage]()

  override func loadView() {
    let ad = NSTableColumn(identifier: .init("ad")), boy = NSTableColumn(identifier: .init("boy"))
    (ad.title, ad.width, ad.minWidth) = ("Ad", 460, 150)
    (boy.title, boy.width, boy.minWidth) = ("Büyüklük", 90, 80)
    boy.headerCell.alignment = .right
    boy.resizingMask = []
    liste.addTableColumn(ad)
    liste.addTableColumn(boy)
    liste.outlineTableColumn = ad
    liste.columnAutoresizingStyle = .firstColumnOnlyAutoresizingStyle
    (liste.rowHeight, liste.usesAlternatingRowBackgroundColors, liste.dataSource, liste.delegate, liste.selectionHighlightStyle) = (24, true, self, self, .none)
    view = BakisGorunumu.kur(baslik, liste)
  }

  func preparePreviewOfFile(at u: URL, completionHandler bitti: @escaping (Error?) -> Void) {
    DispatchQueue.global(qos: .userInitiated).async {
      let z = ZipOku(u), k = z?.agac(), d = (try? u.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
      DispatchQueue.main.async {
        guard let z = z, let k = k else { return bitti(CocoaError(.fileReadCorruptFile)) }
        self.kok = k
        let n = z.ogeler.filter { !$0.klasor }.count
        self.baslik.stringValue = ["\(n)\(z.kesik ? "+" : "") dosya", "açılınca " + BakisGorunumu.boy(k.boy), "ZIP " + BakisGorunumu.boy(Int64(d))].joined(separator: "  ·  ") + (z.ogeler.contains { $0.sifreli } ? "  ·  şifreli" : "")
        self.liste.reloadData()
        // Few files are all shown at once. With many, only the way down to where it branches.
        if z.ogeler.count <= 300 { self.liste.expandItem(nil, expandChildren: true) } else {
          var a = k
          while a.altlar.count == 1, a.altlar[0].klasor { a = a.altlar[0]; self.liste.expandItem(a) }
        }
        self.preferredContentSize = CGSize(width: 640, height: min(620, max(260, CGFloat(self.liste.numberOfRows) * 26 + 90)))
        bitti(nil)
      }
    }
  }

  private func dal(_ o: Any?) -> ZipOku.Dal { o as? ZipOku.Dal ?? kok }
  func outlineView(_ v: NSOutlineView, numberOfChildrenOfItem o: Any?) -> Int { dal(o).altlar.count }
  func outlineView(_ v: NSOutlineView, child i: Int, ofItem o: Any?) -> Any { dal(o).altlar[i] }
  func outlineView(_ v: NSOutlineView, isItemExpandable o: Any) -> Bool { dal(o).klasor && !dal(o).altlar.isEmpty }

  func outlineView(_ v: NSOutlineView, viewFor s: NSTableColumn?, item o: Any) -> NSView? {
    let d = dal(o), h = NSTableCellView(), y = NSTextField(labelWithString: "")
    y.translatesAutoresizingMaskIntoConstraints = false
    y.lineBreakMode = .byTruncatingMiddle
    y.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    h.addSubview(y)
    y.centerYAnchor.constraint(equalTo: h.centerYAnchor).isActive = true
    y.trailingAnchor.constraint(equalTo: h.trailingAnchor, constant: -4).isActive = true
    if s?.identifier.rawValue == "boy" {
      (y.stringValue, y.alignment, y.textColor, y.font) = (BakisGorunumu.boy(d.boy), .right, .secondaryLabelColor, .monospacedDigitSystemFont(ofSize: 12, weight: .regular))
      y.leadingAnchor.constraint(equalTo: h.leadingAnchor).isActive = true
      return h
    }
    y.stringValue = d.ad + (d.sifreli ? "  🔒" : "")
    let i = NSImageView(image: simge(d))
    i.translatesAutoresizingMaskIntoConstraints = false
    h.addSubview(i)
    NSLayoutConstraint.activate([i.leadingAnchor.constraint(equalTo: h.leadingAnchor), i.centerYAnchor.constraint(equalTo: h.centerYAnchor), i.widthAnchor.constraint(equalToConstant: 18), i.heightAnchor.constraint(equalToConstant: 18), y.leadingAnchor.constraint(equalTo: i.trailingAnchor, constant: 6)])
    return h
  }

  private func simge(_ d: ZipOku.Dal) -> NSImage {
    let u = d.klasor ? "/" : (d.ad as NSString).pathExtension.lowercased()
    if let s = simgeler[u] { return s }
    let s = NSWorkspace.shared.icon(for: d.klasor ? .folder : UTType(filenameExtension: u) ?? .data)
    simgeler[u] = s
    return s
  }
}

/// The keys belong to Quick Look: with the space bar it closes, with the arrows the next file comes.
private final class ZipListesi: NSOutlineView { override var acceptsFirstResponder: Bool { false } }
