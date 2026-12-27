import SwiftUI

private let koyu = Color(red: 0.07, green: 0.09, blue: 0.19), soluk = Color(red: 0.24, green: 0.28, blue: 0.41)

/// The switch from the draft: lilac to turquoise, with a drop of glass.
struct CamDugme: View {
  @Binding var acik: Bool
  let ad: String
  var buyuk = false
  @Environment(\.isEnabled) private var kullanilir

  var body: some View {
    let w: CGFloat = buyuk ? 60 : 44, h: CGFloat = buyuk ? 34 : 26, k = h - 5
    Button { withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) { acik.toggle() } } label: {
      ZStack(alignment: acik ? .trailing : .leading) {
        Capsule().fill(koyu.opacity(0.17))
        Capsule().fill(LinearGradient(colors: [Color(red: 0.55, green: 0.47, blue: 0.94), Color(red: 0.35, green: 0.65, blue: 0.95), Color(red: 0.21, green: 0.78, blue: 0.86)], startPoint: .leading, endPoint: .trailing)).opacity(acik ? 1 : 0)
        Capsule().strokeBorder(LinearGradient(colors: [.black.opacity(0.14), .white.opacity(0.55)], startPoint: .top, endPoint: .bottom), lineWidth: 1)
        Circle().fill(RadialGradient(colors: [.white, Color(red: 0.93, green: 0.96, blue: 1), Color(red: 0.80, green: 0.87, blue: 0.97)], center: .init(x: 0.36, y: 0.24), startRadius: 0, endRadius: k * 0.8))
          .frame(width: k, height: k).shadow(color: koyu.opacity(0.35), radius: 2, y: 1).padding(2.5)
      }
      .frame(width: w, height: h).contentShape(Capsule())
    }
    .buttonStyle(.plain).opacity(kullanilir ? 1 : 0.45)
    .accessibilityElement().accessibilityLabel(ad).accessibilityAddTraits(.isButton).accessibilityValue(acik ? "açık" : "kapalı")
    .accessibilityAction { acik.toggle() }
  }
}

private struct Kart<I: View>: View {
  @ViewBuilder var icerik: I
  var body: some View {
    VStack(spacing: 0) { icerik }.padding(.vertical, 3)
      .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.white.opacity(0.52)))
      .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.75)))
      .shadow(color: koyu.opacity(0.06), radius: 2, y: 1)
  }
}

struct AnaPencere: View {
  @ObservedObject var d: Durum
  @State private var boy: CGFloat = 600
  /// The list scrolls when the screen is too small for all of it.
  private var enCok: CGFloat { max(240, (NSScreen.main?.visibleFrame.height ?? 900) - (d.yerinde && d.izinTamam ? 175 : 295)) }

  private func satir(_ o: Ozellik) -> some View {
    HStack(spacing: 14) {
      CamDugme(acik: Binding(get: { d.acik.contains(o.id) }, set: { d.degistir(o.id, $0) }), ad: o.ad).disabled(!o.hazir || !d.etkin)
      VStack(alignment: .leading, spacing: 1) {
        HStack(spacing: 8) {
          Text(o.ad).font(.system(size: 14.5, weight: .semibold)).foregroundColor(koyu.opacity(o.hazir ? 1 : 0.62))
          if !o.hazir { Text("Sırada").font(.system(size: 11, weight: .medium)).foregroundColor(soluk).padding(.horizontal, 7).padding(.vertical, 1).background(Capsule().fill(koyu.opacity(0.08))) }
        }
        Text(o.aciklama).font(.system(size: 12.5)).foregroundColor(soluk.opacity(o.hazir ? 1 : 0.8)).fixedSize(horizontal: false, vertical: true)
        if o.id == "yilan" { Text("Ekran: \(d.ekran), Sistem Ayarları’ndan otomatik.").font(.system(size: 12.5)).foregroundColor(soluk).fixedSize(horizontal: false, vertical: true) }
      }
      Spacer(minLength: 0)
    }
    .padding(.horizontal, 16).padding(.vertical, 8)
  }

  private func izin(_ ad: String, _ aciklama: String, _ tamam: Bool, _ yap: @escaping () -> Void) -> some View {
    HStack(spacing: 12) {
      Image(systemName: tamam ? "checkmark.circle.fill" : "circle.dashed").font(.system(size: 20)).foregroundColor(tamam ? Color(red: 0.12, green: 0.58, blue: 0.55) : soluk).frame(width: 26)
      VStack(alignment: .leading, spacing: 1) {
        Text(ad).font(.system(size: 14, weight: .semibold)).foregroundColor(koyu)
        Text(aciklama).font(.system(size: 12.5)).foregroundColor(soluk).fixedSize(horizontal: false, vertical: true)
      }
      Spacer(minLength: 8)
      if !tamam { Button("İzin ver", action: yap).controlSize(.regular) }
    }
    .padding(.horizontal, 16).padding(.vertical, 8)
  }

  private var durum: String {
    if !d.etkin { return "Kapalı" }
    return d.izinTamam ? "Etkin, arka planda çalışıyor" : "Çalışmak için iznini bekliyor"
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(spacing: 12) {
        Image(nsImage: NSApp.applicationIconImage).resizable().interpolation(.high).frame(width: 58, height: 58).padding(.leading, -5).accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 2) {
          Text("Finder Usta").font(.system(size: 25, weight: .bold)).foregroundColor(koyu)
          Text(durum).font(.system(size: 13)).foregroundColor(soluk)
        }
        Spacer()
        CamDugme(acik: $d.etkin, ad: "Finder Usta", buyuk: true)
      }
      .padding(.horizontal, 10).padding(.top, 34).padding(.bottom, 14)

      if !d.yerinde {
        Kart { Text("Önce Finder Usta’yı Uygulamalar klasörüne taşı, sonra oradan aç.").font(.system(size: 13, weight: .medium)).foregroundColor(koyu).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.vertical, 9) }.padding(.bottom, 12)
      } else if !d.izinTamam {
        Kart {
          izin("Finder’ı yönetme", d.sorunca && !d.finder ? "Açılan ayarlarda Finder Usta’nın altındaki Finder’ı işaretle." : "Görünümü okuyup geri getirmek için.", d.finder) { d.finderIste() }
          izin("Erişilebilirlik", "Tuşları, çift tıklamayı ve klasör değişimini fark etmek için.", d.erisim) { Izin.erisimIste() }
        }
        .padding(.bottom, 12)
      }

      ScrollView(showsIndicators: boy > enCok) {
        VStack(alignment: .leading, spacing: 0) {
          ForEach(Ozellik.bolumler, id: \.0) { ad, liste in
            Text(ad).font(.system(size: 12.5, weight: .semibold)).foregroundColor(soluk).padding(.leading, 16).padding(.bottom, 6)
            Kart {
              ForEach(Array(liste.enumerated()), id: \.element.id) { i, o in
                if i > 0 { Rectangle().fill(koyu.opacity(0.08)).frame(height: 1).padding(.leading, 74).padding(.trailing, 16) }
                satir(o)
              }
            }
            .padding(.bottom, 12)
          }
        }
        .background(GeometryReader { g in Color.clear.preference(key: Boy.self, value: g.size.height) })
      }
      .frame(height: min(boy, enCok)).onPreferenceChange(Boy.self) { boy = $0 }

      Text(d.etkin ? "Pencereyi kapatınca Finder Usta çalışmaya devam eder." : "Kapalıyken pencereyi kapatınca Finder Usta tamamen kapanır.")
        .font(.system(size: 12)).foregroundColor(soluk).frame(maxWidth: .infinity).padding(.bottom, 14)
    }
    .padding(.horizontal, 16).frame(width: 540).fixedSize(horizontal: false, vertical: true)
    .background(Cam().ignoresSafeArea())
    .ignoresSafeArea()
  }
}

private struct Boy: PreferenceKey {
  static let defaultValue: CGFloat = 0
  static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

/// Light frosted glass: what is behind the window shines through.
private struct Cam: View {
  private struct Buzlu: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
      let v = NSVisualEffectView()
      (v.material, v.blendingMode, v.state) = (.fullScreenUI, .behindWindow, .active)
      return v
    }
    func updateNSView(_ v: NSVisualEffectView, context: Context) {}
  }
  var body: some View {
    ZStack {
      Buzlu()
      LinearGradient(colors: [Color(red: 0.86, green: 0.82, blue: 1).opacity(0.55), Color(red: 0.80, green: 0.87, blue: 1).opacity(0.45), Color(red: 0.72, green: 0.93, blue: 0.99).opacity(0.55)], startPoint: .topLeading, endPoint: .bottomTrailing)
      LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.12)], startPoint: .topLeading, endPoint: .center)
    }
  }
}
