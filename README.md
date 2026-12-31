# Finder Usta

Finder Usta menü çubuğundaki klasör simgesinden yönetilir. Ana düğme ve bütün özellikler tek listede görünür. Ayrı bir ayar penceresi açılmaz. Ana düğme kapalıyken simge yerinde kalır.

## Durum

| Özellik | Durum |
|---|---|
| Klasör görünümünü hatırla (görünüm, simge boyutu) | 1.0'da var |
| Yılan düzeni (masaüstü) | 1.1'de var, 1.1.1'de her simge aralığında |
| Son klasörden devam (yeni pencere son kullanılan klasörde açılır) | 1.2'de var |
| Klasör boyutunu göster (sadece listede, dosya sayısı yok) | 1.2'de var |
| Video önizlemesi (MKV, WebM, FLV, WMV) | 1.4'te var. AVI ve 3GP'yi macOS kendine ayırıyor, başka uygulamaya vermiyor |
| Kes ve taşı (⌘X, ⌘V) | 1.2'de var |
| Sağ tıkla yeni TXT | 1.3'te var |
| Çift tıkla, üst klasöre çık | 1.2'de var |
| Klasörleri birleştir (aynı isimli dosyada sorar) | 1.3'te var |
| USB'yi temiz tut (.DS_Store ve ._ dosyaları hemen silinir) | 1.3'te var |
| Nereye? (⌘esc) | 1.5'te var, 1.6'da olmayan klasörü yeni açar |
| Resim ve metin yapıştır (⌘V), kapanan pencereyi geri aç (⇧⌘T), sağ tıkla klasörü boşalt | 1.6'da var |
| Finder çubuğunda dört düğme: tüm dosyalar, sadece videolar, en yeniler üstte, gizli dosyalar | 1.6'da var |
| Boşlukla klasörün ve ZIP'in içine bak | 1.6'da var |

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
- `Birlesme.swift`: İki klasörü birleştirir. Hiçbir dosyanın üstüne yazmaz, yer açması gereken dosya Çöp Sepeti'ne gider. Finder'ı tanımaz, tek başına denenir.
- `Birlestir.swift`: Finder'ın "bu ad zaten var" sorusunu görür ve kendisi cevaplar. Hangi iki klasörün söz konusu olduğu kesin değilse soruya dokunmaz. Finder'ın kendi "Birleştir" düğmesine sadece aynı isimli dosya yoksa basar, çünkü Finder eski dosyanın üstüne sormadan yazar.
- `Usb.swift`: Sadece Mac biçiminde olmayan disklerde (FAT, exFAT, NTFS) `.DS_Store` ve `._` dosyalarını siler. Silmeden önce içine bakar: adı benzeyen başka bir dosyaya dokunmaz.
- `Nereye.swift`, `NereyeKurali.swift` (1.5): ⌘esc alanı. Taşımayı `Tasi.swift` Finder'a betik gibi söyler, pencere açılmaz. Başka diske Finder böyle sadece kopyalar: asıllar ancak her dosya hedefte tamsa tek tek kaldırılır (elle durdurulunca da Finder "oldu" der, ona güvenilmez). Aynı isim varsa hedefin penceresi bir an açılır ve Finder kendisi sorar. Klasörleri Spotlight'tan ve disklerin üst klasörlerinden bulur. Liste yazılana ait değilse Enter bekler. Yolun yazısı yeşil: yer var, kırmızı: yer yetmiyor. Klasör simgeleri Finder'daki gibi, etiketinin renginde. Küçük çıkarılabilir diskler gösterilmez.
- `Kisayol.swift` (1.6): Finder öndeyken tek bir tuşu alır. `Yapistir.swift`: panodaki resmin aslını adresinden ya da Safari'nin arşivinden getirir, kopyalanandan küçükse ya da gelmezse panodaki resmi kayıpsız yazar.
- `Dugmeler.swift`, `Ek/Dugme.swift` (1.6): Her düğme ayrı bir Finder ekidir, çünkü Finder her eke bir düğme verir. Finder düğmeyi çubuğa sadece ilk seferde koyar; kapatılıp açılan düğme için `FXSyncExtensionToolbarItemsAutomaticallyAdded` listesinden adı silinir (`Ekler.dugmeAc`). "Tüm dosyalar" ve "Sadece videolar" kayıtlı bir Finder aramasıdır, klasörün penceresinin tam üstünde açılır. Aynı pencerenin hedefi yapılınca Finder aramayı çalıştırmıyor. Spotlight'ta eksik dosya varsa `mdimport` ile eklenir, yine eksikse söylenir.
- `SonKapanan.swift`, `KapananDefteri.swift` (1.6): Açık pencerelerin son hâlini bilir, kaybolan numara kapanmıştır.
- `Bosalt.swift`, `BosaltmaPlani.swift` (1.6): Önce plan, sonra soru, sonra taşıma (`Tasi`). Boşalan klasörü Finder Çöp Sepeti'ne koyar, bu yüzden iki kez ⌘Z her şeyi geri getirir.
- `Ek/Bak` (1.6): Klasörün ve ZIP'in önizlemesi. Resimleri ImageIO, videoları AVFoundation, onun açamadığını `Motor` verir. ZIP'in sadece sondaki listesi okunur.
- `Tekerlek.swift`: Mission Control. NSEvent izleyicisi Mission Control açıkken olay almaz, bu yüzden CGEventTap ile dinler.
- `YeniTxt.swift`, `Ek/Menu.swift`: Sağ tık menüsündeki satır uygulamanın içindeki küçük bir Finder ekinden gelir, dosyayı uygulama oluşturur.
- `Motor/`: Video motoru. `kur.sh` FFmpeg'in sadece okuyan ve çözen parçalarını ve AV1 için dav1d'yi kurar, `film.c` bunları birkaç basit işleve indirir. FFmpeg LGPL 2.1, dav1d BSD lisanslıdır, kaynakları `kur.sh` içindeki adreslerdedir.
- `Ek/Resim`: Finder'daki küçük resim. Film biraz ileriden bir kare verir, siyah kareyi atlar. `Ek/Film`: boşluk tuşundaki önizleme, oynatıcısı `Oynatici.swift`. `Ekler.swift` bunları macOS'a açar ve kapatır.
- `Pencere.swift`, `main.swift`: Menü çubuğu simgesi, düğmeler ve açılış.
- Hiç seçilmemiş klasörde Finder ne yapıyorsa o olur.

## Kurma ve deneme

Commit adında `[masa]` varsa sadece masaüstü, `[yeni]` varsa sadece 1.2'nin özellikleri, `[ara]` varsa sadece klasör boyutu ve kes-taşı, `[uc]` varsa sadece 1.3'ün özellikleri, `[film]` varsa sadece video, `[nereye]` varsa sadece ⌘esc alanı, `[1.6]` varsa sadece 1.6'nın özellikleri denenir, `[hiz]` varsa Finder'ın yeni dosyaya ne kadar sürede yer verdiği ölçülür. `[intel]` Intel Mac'te kurar (orada Finder denemeleri güvenilir değil). Bunlar daha hızlıdır.

`main` dalına kod gelince GitHub uygulamayı kurar (`kur.sh`), gerçek tuşlarla Finder'da dener (`Test/kullan.sh`) ve sonucu `sonuc` dalına koyar: DMG, günlük ve resimler.

Ücretli Apple hesabı olmadan imzalanır. İzinler her yeni sürümde kaybolmasın diye imzadaki kural uygulamanın kimliğine (`local.finderusta.app`) bağlıdır.
