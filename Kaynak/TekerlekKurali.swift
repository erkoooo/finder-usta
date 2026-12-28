import Foundation

enum TekerlekKurali {
  static func yon(x: CGFloat, y: CGFloat, ters: Bool, hareket: Bool, tus: Bool) -> Bool? {
    guard !hareket, !tus, x == 0, y != 0 else { return nil }
    return ters ? y < 0 : y > 0
  }

  static func bos(roller: [String], simge: Bool, pencere: Bool) -> Bool {
    guard !simge, !pencere, let ilk = roller.first,
          ["AXScrollArea", "AXList", "AXGroup", "AXLayoutArea", "AXDesktop"].contains(ilk)
    else { return false }
    return roller.allSatisfy {
      ["AXScrollArea", "AXList", "AXGroup", "AXLayoutArea", "AXDesktop", "AXApplication", "AXWindow", "AXSplitGroup"].contains($0)
    }
  }

  static func tetikle(yukari: Bool, bizim: Bool, gorunur: Bool?, masaustu: Bool) -> Bool {
    if yukari { return masaustu && gorunur != true && (!bizim || gorunur == false) }
    return bizim && gorunur == true
  }
}
