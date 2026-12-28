import SwiftUI

struct AnaPencere: View {
  @ObservedObject var d: Durum
  var yukseklik: CGFloat = 800
  private let liste = Ozellik.bolumler.flatMap { $0.1 }

  var body: some View {
    VStack(spacing: 0) {
      Toggle("Finder Usta", isOn: $d.etkin)
        .font(.system(size: 20, weight: .bold))
        .disabled(d.duraklatildi)
        .frame(height: 52)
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
            HStack(spacing: 10) {
              Toggle(o.ad, isOn: Binding(get: { d.acik.contains(o.id) },
                                      set: { d.degistir(o.id, $0) }))
              .labelsHidden()
              .tint(o.id == "mission" && (d.missionHata != nil || !d.erisim) ? .orange : .green)
              VStack(alignment: .leading, spacing: 1) {
                Text(o.ad)
                if o.id == "mission", let hata = d.missionHata {
                  Text(hata).font(.caption).foregroundColor(.orange).lineLimit(1).help(hata)
                }
              }
              Spacer(minLength: 0)
            }
              .disabled(!o.hazir || !d.etkinSimdi || (o.id == "mission" && !d.erisim && !d.acik.contains(o.id)))
              .help(o.aciklama)
              .frame(height: 41)
            if o.id != liste.last?.id { Divider() }
          }
        }
        .padding(.trailing, 5)
      }
      .frame(height: min(max(150, yukseklik - 158), CGFloat(liste.count * 42) + ek))
      Divider()
      HStack {
        Button {
          d.duraklatildi.toggle()
        } label: {
          Label(d.duraklatildi ? "Devam et" : "Duraklat",
                systemImage: d.duraklatildi ? "play.fill" : "pause.fill")
        }
        .disabled(!d.etkin)
        .help("Seçimlerini değiştirmeden Finder Usta’yı geçici olarak duraklatır.")
        Spacer()
        Button("Çık") { NSApp.terminate(nil) }
          .help("Finder Usta’dan çık")
      }
      .frame(height: 44)
    }
    .toggleStyle(.switch)
    .tint(.green)
    .padding(.horizontal, 18)
    .padding(.bottom, 2)
    .frame(width: 355)
    .fixedSize()
  }

  private var ek: CGFloat {
    if !d.yerinde { return 44 }
    return d.etkin ? (d.finder ? 0 : 36) + (d.erisim ? 0 : 36) : 0
  }
}
