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

### Kategori ve bekleyen ayarla geri/ileri — 2026-10-24

Genişletilmiş matris **31/31 PASS**: önceki 18 vaka + kategori seçiminde
Uygula/Vazgeç/İptal × fare/Return × stock/Ro (12 vaka) + Ro'da bekleyen Fonts
ayarıyla Back/Forward (1 vaka). Aynı backend, bekleyen font ve dosya byte'ları
her iki yön değişiminde korunur; beklenmeyen diyalog sayısı sıfırdır.
[Komutlar, kaynak/stage hash'leri ve sonuçlar](evidence/ro-ui-quality/category-navigation.json).

Bu test iki ek hata buldu:

- KDE'nin İptal kararı sonrası Ro `CategoriesPage.qml` yine hedef kategorinin
  başlığını ve sayfasını seçiyordu. Artık `loadModule()` dönüşünden sonra
  native `activeCategoryRow` hedefle eşleşmeden Ro kategori durumunu değiştirmez.
- Ro'nun ek grup seviyesiyle Apps & Windows açılışı, geçerli plugin metadata'sı
  olmayan ara kategori üzerinden “Could not find plugin” gösteriyordu.
  `settings-applications.desktop` içindeki mevcut KDE
  `X-KDE-System-Settings-Category-Module=kcm_componentchooser` anahtarı gerçek
  sağlayıcıyı bağlar. Anahtarın okunması System Settings v6.7.5 `MenuItem.cpp` ve
  `SettingsBase.cpp` üzerinde doğrulandı. Yeni yükleyici veya KCM backend'i yoktur.

Stock modelinde Apps & Windows bir bölüm başlığıdır; aynı native Default
Applications KCM'sine stock'ta Default Applications kategorisi, Ro'da Apps &
Windows grubu seçilerek gidilir. Stock İptal sonrası özgün Fonts alt sayfasını
gösterebilir; ortak koşul eski kategori/backend, bekleyen ayar ve dosyanın
korunmasıdır. Ro için ek koşul yanlış hedef başlığına geçmeyip ana listede
kalmasıdır. Test bu görsel farkı veri güvenliğiyle karıştırmaz.

Default Applications sağlayıcısı test hostunda
`plasma-workspace-libs-6.7.5-1.fc44` paketindedir (KDE plasma-workspace).
Gerçek KCM, uygulama seçenekleri ve dört Ro kartıyla ayrıca render edildi;
Defaults/Reset/Apply ile bu KCM'nin ayarlarını kaydetme testi yapılmadı.

![Native Default Applications ve Ro kartları](evidence/ro-ui-quality/default-applications.png)

Bu dar kapsam tüm kategori ağacını, tüm KCM'leri, donanım servislerini veya
Polkit'i kapatmaz. Sidebar başlığı/taşma gibi bütün görsel durumlar için genel
FULL UI PASS verilmez. Önceki 18-vaka ve hata kayıtları korunur.

### Networking ve başlangıç satırı çakışması

Networking eklendiğinde bir sınır daha görüldü: doğrudan Fonts açılışında
`activeCategoryRow` değeri 2, Networking'in üst düzey satırı da 2 olabiliyor.
Eski handler bu eşitliği “zaten açık” sayıp native `loadModule()` çağrısını
atlıyordu; bekleyen ayar diyaloğu açılmadan sidebar başka gruba geçiyordu.
Yalnız çağrı sonrasındaki satır eşitliğine bakmak da İptal'i ayırt edemez.

Handler artık her gerçek seçim isteğini KDE'ye iletir. Ro'nun kategori geçişi,
çağrı sırasında yeni `activeCategoryRowChanged` sinyali ve hedef satırın native
durumla eşleşmesiyle doğrulanır. Sayaç tek bir QML integer property ve native
signal bağlantısıdır; servis, polling veya yeni kayıt/Polkit yolu eklenmez.
KDE v6.7.5 `SidebarMode::loadModule()` başarılı kategori aktivasyonunda sinyali
verir, `resolveChanges()` İptal döndürdüğünde önce çıkar. Başka KDE minor
yığınlarındaki runtime davranışı bu testten çıkarılmaz.

`settings-network.desktop`, mevcut native kategori modülü anahtarıyla
`kcm_networkmanagement`'a bağlandı. Aynı QML ile yalnız bu anahtar geçici
stage'den kaldırıldığında beklenen başarısızlık yeniden oluştu: kategori
aktivasyonu var ama geçerli modül başlığı yok. Anahtarla gerçek QWidget KCM'si
açılır. Sağlayıcı test hostunda `plasma-nm-6.7.5-1.fc44` paketindedir.

Networking/Wi-Fi & Internet seçimi için stock/Ro × fare/Return × üç seçenek
**12/12 PASS**; önceki tam matris yeni kaynaklarla **31/31 PASS**. Toplam 43
başarılı vaka yanında metadata kaldırma negatif testi ayrı saklanır.
Satır numarası aynı kalan Ro İptal vakalarında gerçek diyalog görülür, aktivasyon
sinyali sıfırdır ve bekleyen Fonts ayarı korunur. Kabul edilenlerde sinyal
birdir ve native Wi-Fi & Networking modülü açılır.
[Networking kanıtı](evidence/ro-ui-quality/network-category.json).

NetworkManager'ın mevcut durum verisini gösteren native ekran yerelde
incelendi. Ağ tanımlayıcıları içerdiğinden tam görüntü Git'e eklenmedi; yerel
yolu ve SHA256 değeri kanıtta saklanır. Ağ profili kaydetme, bağlantı değiştirme
ve Polkit onay/ret denenmedi. Geçici profilde kaydedilen ayar yalnız Fonts'tur.

Yeni Networking alt kümesi:

```sh
python3 tests/run-unsaved-matrix.py \
  --stage .work/network-category-review/ro-stage \
  --loader .work/network-category-review/ro-build/libsystemsettings_override.so \
  --observer .work/network-category-review/observer-final.so \
  --scheme /usr/share/color-schemes/RoDark.colors \
  --routes category --category-family network \
  --output .work/network-category-review/new-network-matrix
```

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

Çıktı dizini yeni olmalıdır. Güncel varsayılan matris **31 vaka** içerir.
Eski 18-vaka alt kümesi `--routes close search`, yeni 13-vaka alt kümesi
`--routes category history` ile çalıştırılabilir. Her vakanın komutu,
çıkış durumu ve assertion sonuçları kaydedilir; başarısız vaka üstünden atlanmaz.

## Açık sınırlar

On ana giriş (Input & Output, Connected Devices, Networking, Appearance &
Style, Quick Settings, Apps & Windows, Workspace, Security & Privacy,
Language & Time, System) `tests/run-category-smoke.py` ile ayrı profillerde
gerçek tıklamayla sınandı: **10/10 PASS**. Native modül başlığı boş olmamalı
ve görünür “Could not find plugin”/QML yükleme hata paneli bulunmamalıdır.
Wildcard başlık yalnız bu genel açılış taramasında kullanılır; 43-vaka
matrisindeki belirli modül başlığı kontrollerinin yerine geçmez.
[Ham açılış kayıtları](evidence/ro-ui-quality/category-openings.json).

Bu testler gerçek Plasma kullanıcı D-Bus'unu paylaşmaz. Polkit onay/ret,
donanım/oturum servisleri, bütün KCM'ler, bütün kategori yolları, bütün tema/ölçekler
ve uzun günlük kullanım kabulünü sağlamaz. İleri/geriyle diğer KCM'lerdeki
kaydedilmemiş ayar senaryoları ayrıca test edilmelidir. Yeni release
attestation hâlâ **BLOCKED / NOT VERIFIED** kalır.
