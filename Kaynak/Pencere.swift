import SwiftUI

struct AnaPencere: View {
  @ObservedObject var d: Durum
  var yukseklik: CGFloat = 800
  private let liste = Ozellik.bolumler.flatMap { $0.1 }

  var body: some View {
    VStack(spacing: 0) {
      Toggle("Finder Usta", isOn: $d.etkin)
        .font(.system(size: 20, weight: .bold))
        .frame(height: 58)
      Divider()
      ScrollView {
        VStack(alignment: .leading, spacing: 0) {
          if !d.yerinde {
            Text("Finder Usta’yı Uygulamalar klasörüne taşı.").padding(.vertical, 8)
          } else if d.etkin && !d.izinTamam {
            if !d.finder {
              Button("Finder’ı yönetme izni ver") { d.finderIste() }.frame(height: 36)
            }
            if !d.erisim {
              Button("Erişilebilirlik izni ver") { Izin.erisimIste() }.frame(height: 36)
            }
          }
          ForEach(liste) { o in
            Toggle(o.ad, isOn: Binding(get: { o.id == "mission" ? d.missionAcik : d.acik.contains(o.id) },
                                      set: { d.degistir(o.id, $0) }))
              .disabled(!o.hazir || !d.etkin || (o.id == "mission" && !d.erisim))
              .help(o.aciklama)
              .frame(height: 41)
            if o.id != liste.last?.id { Divider() }
          }
        }
        .padding(.trailing, 5)
      }
      .frame(height: min(max(150, yukseklik - 115), CGFloat(liste.count * 42) + ek))
    }
    .toggleStyle(.switch)
    .tint(.green)
    .padding(.horizontal, 18)
    .padding(.bottom, 10)
    .frame(width: 355)
    .fixedSize()
  }

  private var ek: CGFloat {
    if !d.yerinde { return 44 }
    return d.etkin ? (d.finder ? 0 : 36) + (d.erisim ? 0 : 36) : 0
  }
}
