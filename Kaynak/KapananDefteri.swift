/// Which windows are open, and which were closed, the last one first. Knows nothing of the screen.
struct KapananDefteri {
  struct Pencere: Equatable { let id: Int, yol: String, yer: [Int] }
  /// In the order Finder has them, the front one first
  private(set) var acik = [Pencere]()
  private(set) var kapanan = [Pencere]()

  mutating func gor(_ l: [Pencere]) {
    let var_ = Set(l.map { $0.id })
    // Closed together: the front one comes back first.
    for p in acik.reversed() where !var_.contains(p.id) { kapanan.append(p) }
    if kapanan.count > 30 { kapanan.removeFirst(kapanan.count - 30) }
    acik = l
  }

  /// The last closed one that still exists. It is taken off the list.
  mutating func al(_ varMi: (String) -> Bool) -> Pencere? {
    while let p = kapanan.popLast() { if varMi(p.yol) { return p } }
    return nil
  }

  mutating func unut() { acik = [] }
}
