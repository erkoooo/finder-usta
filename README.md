# Finder Usta

Finder'ın eksiklerini tamamlayan küçük bir Mac uygulaması. Arka planda çalışır, menü çubuğunda simgesi yoktur. Ayar penceresi, uygulama Uygulamalar klasöründen tekrar açılınca gelir. Dil Türkçe, görünüm açık cam ve gruplu (taslak C), simge taslak 1.

## Durum

| Özellik | Durum |
|---|---|
| Klasör görünümünü hatırla (görünüm, simge boyutu) | 1.0'da var |
| Yılan düzeni (masaüstü) | 1.1'de var, 1.1.1'de her simge aralığında |
| Son klasörden devam (yeni pencere son kullanılan klasörde açılır) | 1.2'de var |
| Klasör boyutunu göster (sadece listede, dosya sayısı yok) | 1.2'de var |
| Video önizlemesi (MKV, WebM, FLV, AVI, WMV, 3GP) | sırada, önce denenecek |
| Kes ve taşı (⌘X, ⌘V) | 1.2'de var |
| Sağ tıkla yeni TXT | sırada |
| Çift tıkla, üst klasöre çık | 1.2'de var |
| Klasörleri birleştir (aynı isimli dosyada sorar) | sırada |
| USB'yi temiz tut (.DS_Store yazılmaz, ._ dosyaları hemen silinir) | sırada |

Her özelliğin kendi düğmesi ve en fazla iki cümlelik açıklaması olur (`Kaynak/Ayarlar.swift`).

## Nasıl çalışır

- `Takip.swift`: Bir değişikliği kullanıcı mı yaptı, yoksa Finder önceki klasörden mi taşıdı, buna karar verir. `Defter` klasörlerin görünümünü `~/Library/Application Support/Finder Usta/klasorler.json` dosyasına yazar.
- `Finder.swift`: Finder ile Apple Events üzerinden konuşur, izinleri sorar.
- `Izci.swift`: Tıklama, tuş ve Finder'ın kendi haberlerinden sonra bakar. Sürekli çalışan bir saat yoktur.
- `Yilan.swift`: Masaüstündeki yolu hesaplar: sağ sütundan aşağı, bir sola, yukarı, bir sola, aşağı. Önce diskler, sonra yeni gelen. Yolda duranlar ilk boşluğa kadar birer adım kayar. Kilit yoktur, yolun yanına konan simgeye dokunulmaz.
  Simge aralığı ve satırlar, kullanıcının kendi simgelerinden okunur. Ekran boyutu her seferinde Sistem Ayarları'ndaki değerdir (HiDPI dahil), elle yazılmaz.
  Sadece eklenen kaydırır. Ad, içerik, etiket ya da yer değişikliği kaydırmaz: dosyalar diskteki numarasından tanınır (`Fark`), bir an kaybolup dönen dosya da yeni sayılmaz.
- `Masaustu.swift`: Masaüstüne bir şey gelince ya da disk takılınca bakar ve simgeleri Finder'a taşıtır. Mac ayarlarını değiştirmez. Finder'da sıralama ya da yığınlar açıksa hiçbir şey yapmaz.
- `Izci.swift` ayrıca son klasörü bilir. Pencerenin yerini ve boyunu Finder her klasör için kendisi hatırlar, uygulama ona dokunmaz (yüzde 60 ayarı 1.3'te kaldırıldı). Son klasör, Finder'ın "Yeni Finder pencereleri şunu göstersin" ayarına yazılır. Kullanıcının kendi seçimi saklanır, özellik kapanınca geri gelir.
- `Boyut.swift`: Finder'ın kendi "Tüm büyüklükleri hesapla" ayarını açar. Finder bunu yalnız açılırken okuduğu için düğme çevrilince Finder bir kere yeniden başlar. Kendi liste ayarı olan klasörlerde ilk girişte ayrıca açılır.
  Listenin ayarları betikle sürekli okunmaz: okununca Finder ⌘J penceresinde yanlış sayfayı gösterir.
- `Girdi.swift`: ⌘X yerine Finder'a ⌘C, ardından ⌘V yerine ⌥⌘V gönderir (sadece Finder öndeyken, ad yazarken değil). Boş yere çift tık ⌘↑ gönderir.
- `Pencere.swift`, `main.swift`: Pencere, açılış, Mac ile birlikte başlama.
- Hiç seçilmemiş klasörde Finder ne yapıyorsa o olur.

## Kurma ve deneme

Commit adında `[masa]` varsa sadece masaüstü, `[yeni]` varsa sadece 1.2'nin özellikleri, `[ara]` varsa sadece klasör boyutu ve kes-taşı denenir. Bunlar daha hızlıdır.

`main` dalına kod gelince GitHub uygulamayı kurar (`kur.sh`), gerçek tuşlarla Finder'da dener (`Test/kullan.sh`) ve sonucu `sonuc` dalına koyar: DMG, günlük ve resimler.

Ücretli Apple hesabı olmadan imzalanır. İzinler her yeni sürümde kaybolmasın diye imzadaki kural uygulamanın kimliğine (`local.finderusta.app`) bağlıdır.
