# Kaydedilmemiş değişiklik testi

Tarih: 2026-10-24. Upstream sahibi: KDE `plasma/systemsettings`.
İncelenen Fedora tabanı: System Settings 6.7.5,
`d126c08d14a2a0f44a1758fd25e945ae099e34bb`.
`ModuleView::resolveChanges()` ve `SettingsBase::queryClose()` değiştirilmedi.
Kayıt altyapısı için yeni upstream source patch'i eklenmez.
Testin yakaladığı sidebar sorunu için aşağıdaki dar QML override düzeltmesi
ayrıca uygulanmıştır; C++ kayıt/yetkilendirme altyapısı değişmez.

## Testin yakaladığı hata ve düzeltme

Önceki `ColumnView.SingleColumn` ayarında Back sonrası sayfa indeksi 0 olmasına
rağmen arama başlığına fareyle basıldığında eski alt kategoriye dönülüyordu.
Ölçülen sonuç: indeks 1, `contentX = 306`, arama merkezi `x = -137`.
Native kategori değişim sinyali gelmeden oluştu; yalnız indeks/sinyal sayan eski
test bu etkileşimi kapsamıyordu. Ekran dışındaki öğeye programatik odak vermek
de bu hatayı gizleyebildiğinden görünür sayfa ve koordinat kontrolleri eklendi.

Yalnız `SideBarItem.qml` içindeki public `columnResizeMode` değeri
`FixedColumns` yapıldı. `defaultColumnWidth: root.width` korunur; her sayfa
sidebar genişliğini kaplar. Önce denenmiş odak sırası/arama odağı değişiklikleri
hatayı düzeltmedi ve kaynakta tutulmadı. Global Kirigami kaynakları veya private
API kancaları değiştirilmedi. `PageRow/ColumnView` sahibi KDE Kirigami'dir;
bu depodaki değişiklik System Settings'e özgü kullanım ayarıdır.

Stock ve düzeltilmiş Ro için **18/18 vaka PASS**.
[Ham komutlar, kaynak/binary hash'leri ve sonuçlar](evidence/ro-ui-quality/unsaved-changes.json)
ayrı kaydedilir. Aynı KDE/Qt yığınında alınan bu sonuç başka minor sürümler için
runtime kabulü değildir. Bu adımın yeni kaynakları için RPM/SRPM yeniden
derlemesi yapılmış sayılmaz; CMake derleme/stage ve native runtime testleri yapılır.

RoLight/RoDark × %100/%125/%150/%200 ve uygulama fontunun gerçekten 16 punto
olduğu ek profil: **9/9 tek görünür sayfa ve sidebar ile eşit sayfa genişliği**.
16 puntoda bazı sabit ölçülü düğmelerin metni daralır; bu sonuç genel büyük
yazı/erişilebilirlik kabulü değildir. Apply/Reset/Defaults, arama, ertelenmiş
alt sayfanın korunması ve 100/100 navigasyon indeksi de yeniden geçti.

![Önce: arama alt sayfanın dışına kayıyor](evidence/ro-ui-quality/search-before-fix.png)

![Sonra: gerçek arama sayfası ve Ro kartları](evidence/ro-ui-quality/search-after-fix.png)

## Kapsam ve gerçek etkileşim

Orijinal `/usr/bin/systemsettings`, gerçek Fonts KCM backend'i ve KDE'nin
`KMessageDialog` diyaloğu kullanılır. Yeni bir kayıt/yetkilendirme yolu yazılmaz.
Her vaka ayrı geçici HOME/config ve özel D-Bus oturumunda çalışır; hosta RPM
kurulmaz, kullanıcının gerçek font ayarı değiştirilmez.

Fonts genel yazısı bir punto artırılarak gerçek değişiklik oluşturulur.
Native Apply düğmesinin etkinliği kontrol edilir. İki yol sınanır:

- Pencerenin normal `close()` yolu; Uygula/Vazgeç/İptal.
- Gerçek geri düğmesi → ana arama sayfası → klavyeyle `Notifications`
  yazma → görünen doğru satırı fare veya Return ile etkinleştirme;
  Uygula/Vazgeç/İptal.

Arama hedefi ilk eşleşme olarak varsayılmaz; KDE birden fazla sonuç döndürür.
Görünürlük bayrağı tek başına yeterli değildir: PageRow sayfa indeksi ve
satırın viewport koordinatları kontrol edilir. Fare basışı/bırakılışı arasında
Qt Quick olaylarının işlenmesi beklenir. Gerçek `clicked` sinyali kaydedilir.
Hedef değişiminde Fonts backend'inin yok edildiği ve Notifications pencere
başlığının geldiği birlikte denetlenir.

Diyalog düğmeleri çeviri metnine göre değil native button role ile seçilir.
Yalnız beklenen `KMessageDialog` yanıtlanır; farklı diyalog reddedilir ve
test başarısız olur. Arama hedefi ve stock Back etiketi bu testte İngilizcedir;
başka dilde eşleşmeyen hedef başarılı sayılmaz.

## Beklenen sonuçlar

| Seçim | Dosya ve backend | Kapatma | Başka KCM'ye geçiş |
| --- | --- | --- | --- |
| İptal | Dosya byte'ları aynı, değişmiş font ve aynı backend korunur | Pencere açık | Fonts açık |
| Vazgeç | Değişmiş font kaydedilmez, dosya byte'ları aynı | Kapanır | Notifications açılır |
| Uygula | Değişmiş font gerçek geçici `kdeglobals` dosyasına yazılır | Kapanır | Notifications açılır |

Sonuçlar **temizlikten önce** kaydedilir. İptal sonrası test temizliği native
Reset ile yapılır; bu işlem, bekleyen ayarın korunması iddiasının kanıtı değildir.
Kapanmış pencere/backend için `QPointer` kullanılır; Qt nesnelerinin silinmesi
test gözlemcisinde geçersiz bellek erişimine dönüştürülmez.

## Tekrarlama

Staged Ro görselleri ve inceleme yükleyicisi normal CMake derlemesiyle
`.work/` altında hazırlanmış olmalıdır. Gözlemci üretim paketine kurulmaz.

```sh
mkdir -p .work/unsaved-review
c++ -std=c++17 -shared -fPIC tests/quality-observer.cpp \
  -o .work/unsaved-review/observer.so \
  $(pkg-config --cflags --libs Qt6Widgets Qt6QuickWidgets Qt6Qml Qt6Quick Qt6Test)
python3 tests/run-unsaved-matrix.py \
  --stage .work/ro-quality/improved-stage \
  --loader .work/ro-quality/improved-build/libsystemsettings_override.so \
  --observer .work/unsaved-review/observer.so \
  --scheme /usr/share/color-schemes/RoDark.colors \
  --output .work/unsaved-review/new-matrix
```

Çıktı dizini yeni olmalıdır. Matris: iki görünüm × (üç kapatma vakası + üç
arama seçeneği × iki giriş yöntemi) = **18 vaka**. Her vakanın komutu,
çıkış durumu ve assertion sonuçları kaydedilir; başarısız vaka üstünden atlanmaz.

## Açık sınırlar

Bu testler gerçek Plasma kullanıcı D-Bus'unu paylaşmaz. Polkit onay/ret,
donanım/oturum servisleri, bütün KCM'ler, kategori tıklaması, bütün tema/ölçekler
ve uzun günlük kullanım kabulünü sağlamaz. İleri/geriyle aynı KCM'ye dönüşteki
bütün kaydedilmemiş ayar senaryoları ayrıca test edilmelidir. Yeni release
attestation hâlâ **BLOCKED / NOT VERIFIED** kalır.
