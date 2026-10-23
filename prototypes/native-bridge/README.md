# Native yükleme noktası: yalnız kısmi fizibilite prototipi

**BLOCKED — tam Ro görünümü veya güncelleme dayanıklılığı kabulü değildir.**

Upstream sahibi `plasma/systemsettings`; taban `v6.7.5`, commit
`d126c08d14a2a0f44a1758fd25e945ae099e34bb`. Yama önceki Draft PR #8'de
denenmiş dar seçicidir: `app/SidebarMode.cpp`, 29 ekleme / 8 silme.
Bu dalda yeni bir executable veya KCM host yazılmaz. Yama production spec'e
eklenmez. Reddedilen 203 satırlık alternatif Ro tasarımı kullanılmaz.

Seçici yalnız `RO_SYSTEMSETTINGS_SKIN=1` ile
`/usr/share/ro-kde-systemsettings/native/Main.qml` yükler. İncelemede oraya
geliştiricinin mevcut sekiz sidebar QML dosyası kopyalanır; navigasyon modülü
ayrı import yolundan gelir. Engine, context ve native modeller korunur.
Yükleme başarısızsa stock kök kullanılır. Bu kurtarma davranışı, kullanıcının
Ro görünümü zorunlu kabul şartını karşılamaz.

## Deney ve sınır

`python3 tests/test-native-selector.py` beş gerçek KDE etiketi üzerinde sıfır
fuzz ile **kaynak uygulanabilirliğini** denetler. Offset kabul edilir;
çalışan Fedora paket yığını veya tüm gelecek minor sürümler için garanti değildir.

`scripts/review-native-visuals.py --native-shell --binary ...` native prototipi
**LD_PRELOAD olmadan** kaydeder. `--loader` ile birlikte kullanımı reddedilir.
KCM kartlarının kaybı bu deneyde beklenen bir **kabul başarısızlığıdır**:
seçici KCM'lerin farklı engine/resource yükleme noktalarını kapsamaz.

Stock Fedora yükseltmesi yamalı binary'yi değiştirir. Kaynak paketin diskte
kalması bunu çözmez. Önceki izole DNF işlemleri için PR #8'deki
`7b35b08` / `docs/evidence/native-prototype/results-2026-10-23.json` kaydı
korunur; bu dalın yeni tam görünüm doğrulaması olarak kullanılmaz.

## KDE/Fedora'ya önerilecek desteklenen sözleşme

1. **System Settings:** dağıtım adından bağımsız, sürümlenmiş bir görsel paket
   seçimi; native navigasyon/model/arama sözleşmesinin belgelenmesi. Görsel
   sağlayıcıya ayar kaydetme, yetkilendirme veya KCM yaşam döngüsü aktarılmaz.
2. **KCMUtils/KCM sağlayıcıları:** uygulama kapsamındaki görsel sağlayıcının
   KCM engine'lerine desteklenen bir yolla iletilmesi. KCM kimliği ve sürümüne
   göre açıkça izin verilen görseller; global QRC gölgelemesi veya private
   backend özelliklerine garantisiz bağımlılık yok. Mevcut KCM'lerin buna
   katılımı incelenmeden tam görünüm korunuyor denemez.
3. **Kontroller:** mümkün olan yerlerde public Qt Quick Controls stil API'si
   ve KDE paleti. Explicit stil importları ve private Breeze bileşenleri
   nedeniyle bütün kontrollerin bu yolla değişeceği varsayılmaz. Genel kontrol
   tasarımı gerektiğinde Ro-Theme/KDE bileşen sahibinin sorumluluğundadır.
4. **Fedora:** yükleme noktası Fedora'nın taşıdığı KDE kaynak/paketinde bulunmalı;
   yalnız Ro SRPM rebuild'inde bulunması kesintisiz görünüm şartını sağlamaz.

Bu maddeler **öneridir; kabul edilmiş veya uygulanmış public API değildir**.
Tam çözüm KCMUtils ve birden çok sağlayıcıya yayılabileceği için küçük bir
ekip açısından bakım maliyeti henüz kabul edilemez/belirsizdir. Dar seçiciyi
büyük bir private API fork'una dönüştürmek yerine mimari geliştirme burada
durdurulur ve dış entegrasyon önkoşulu raporlanır.

## Paket/güncelleme kuralları

Ro görselleri kendi RPM dosyalarına ve bağımsız sürümüne sahip olur. Fedora
KDE paketiyle `Epoch`, `Obsoletes`, sürüm öne geçirme veya versionlock yarışı
yapılmaz. Güncelleme sonrası binary/RCC geri kopyalanmaz; daemon ve eski KDE
ikilisi tutulmaz. Fedora'da desteklenen yükleme noktası ve gerçek paket
işlemleriyle görsel süreklilik kanıtı gelmeden **ADMISSION READY = NO**.
