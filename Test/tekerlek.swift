import Foundation

@main
struct TekerlekTest {
  static func main() {
    typealias K = TekerlekKurali
    precondition(K.yon(x: 0, y: 0.1, ters: false, hareket: false, tus: false) == true)
    precondition(K.yon(x: 0, y: -1, ters: true, hareket: false, tus: false) == true)
    precondition(K.yon(x: 0, y: -1, ters: false, hareket: false, tus: false) == false)
    precondition(K.yon(x: 1, y: 1, ters: false, hareket: false, tus: false) == nil)
    precondition(K.yon(x: 0, y: 1, ters: false, hareket: true, tus: false) == nil)
    precondition(K.yon(x: 0, y: 1, ters: false, hareket: false, tus: true) == nil)
    let masa = ["AXList", "AXScrollArea", "AXWindow", "AXApplication"]
    precondition(K.bos(roller: masa, simge: false, pencere: false))
    precondition(!K.bos(roller: masa, simge: true, pencere: false))
    precondition(!K.bos(roller: masa, simge: false, pencere: true))
    for rol in ["AXImage", "AXButton", "AXStaticText", "AXCell", "AXRow", ""] {
      precondition(!K.bos(roller: [rol] + masa, simge: false, pencere: false))
    }
    precondition(K.tetikle(yukari: true, bizim: false, gorunur: nil, masaustu: true))
    precondition(!K.tetikle(yukari: true, bizim: false, gorunur: false, masaustu: false))
    precondition(!K.tetikle(yukari: true, bizim: true, gorunur: true, masaustu: true))
    precondition(!K.tetikle(yukari: false, bizim: true, gorunur: nil, masaustu: false))
    precondition(!K.tetikle(yukari: false, bizim: false, gorunur: true, masaustu: false))
    precondition(K.tetikle(yukari: false, bizim: true, gorunur: true, masaustu: false))
    print("Tekerlek kuralları tamam")
  }
}
