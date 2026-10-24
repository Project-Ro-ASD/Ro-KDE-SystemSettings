# Özgün Ro görünümü: tema, günlük kullanım ve mimari teslimi

Temel: `tugbadmrr`, `4a0f33ad2b6689307dc3bc67e0ff937f0212b809`.
Çalışma dalı: `feature/restore-tugbadmrr-ui`. Tarih: 2026-10-23.

**Görsel iyileştirmeler uygulandı; genel günlük kullanım ve production kabulü
verilmedi. SOURCE READY = NO; RO-REPO ADMISSION READY = NO.**
Desteklenen native yükleme sözleşmesi ve lisans/köken engelleri açık.
Yeni attestation: **BLOCKED / NOT VERIFIED**. Reddedilen release workflow'u
tekrar veya alternatif yoldan tetiklenmedi. Mevcut manifest/attestation
kanıtları yeni release doğrulaması yerine kullanılmadı.

## Değişiklikler ve korunan görünüm

- Sidebar, ileri/geri düğmeleri, kategori sunumu, kartlar ve oval kontroller
  geliştiricinin kaynaklarından gelir. PR #8'deki alternatif tasarım kullanılmaz.
- 38 QML dosyasındaki sabit yüzey/vurgu renkleri tema rollerine bağlandı.
  Kartlar `View` renk setini, seçili radyo noktaları `highlightedTextColor`
  kullanır. Gerçek renk örnekleri içeren renk körlüğü simülasyonundaki renkler
  korunur. QSS durum renkleri Qt paletinden okunur; boyutlar değiştirilmez.
- Sabit 120/150 ms renk/ölçek animasyonları `Kirigami.Units.shortDuration`
  kullanır; animasyonlar kaldırılmadı. Yalnız bu değişiklik bütün hareketlerin
  erişilebilirlik veya akıcılık kabulünü sağlamaz.
- Breeze düğmesinde null parent erişimine karşı koruma eklendi. Bu uygulamaya özgü kopya
  düzeltmesidir; hostun Breeze/Kirigami dosyaları değiştirilmedi.
- Eski yükleyicinin çözülemeyen `qInitResources`/`qCleanupResources` çağrıları,
  yinelenen harici RCC kaydı ve `dlopen` kancası kaldırıldı. Derlenmiş kaynaklar
  Qt'nin otomatik kaydıyla bir kez kayıtlı kalır. İlk denemede oluşan stock KCM
  düzenine dönüş gerilemesi ekran karşılaştırmasıyla yakalandı ve düzeltilmeden
  kabul edilmedi.
- Yükleyicinin `/qml/Main.qml` araması CMake'in gerçek
  `/qml/systemsettings/Main.qml` yerleşimini kaçırıyordu. QRC kaydı, KDE'nin
  derlenmiş sidebar çocuklarının çalışmasını tek başına engellemiyordu.
  Dosya yolu düzeltildi; testler gerçek QML kaynak URL'sini de kaydeder.
  Önceki “tam görünüm” ifadesi bu eksikliği kapsamıyordu.
- Tek sütun, sidebar genişliğine bağlı `FixedColumns` ile korunur. İlk
  `SingleColumn` ayarı yeni geri/arama etkileşim testinde eski sayfaya kayma
  yarattığı için 2026-10-24'te değiştirildi; geometri değiştirilmedi. Doğrudan KCM
  açılışında navigasyon seviyesi gerçek sayfayla eşitlenir; ileri/geri geçişi
  klavye odağını hedef sayfaya taşır.
- Üçüncü seviye erişilebilirlik navigasyonu ilk kullanımda yüklenir ve sonra
  korunur. Geri/ileri dönüşte aynı nesnenin kaldığı ayrıca test edilir;
  gerçek KCM'lerin yaşam döngüsüne ve kaydedilmemiş ayarlarına dokunulmaz.

`tests/test-visual-contract.py`, geliştirici temelindeki QML geometri,
yerleşim ve tek satırlık eylem bildirimlerini koruduğumuzu denetler. Bu test
tek başına bütün handler gövdelerinin veya görsel davranışın eşitliği iddiası
değildir; ekran ve runtime kontrolleri ayrıca gerekir.

## Polkit politika/agent kontrolü — 2026-10-24

Gerçek Plasma oturumunda kullanıcı ilk parola penceresinde İptal seçtiğini
doğruladı; yetki verilmedi (exit 1). Exit 3 bekleyen otomatik kontrol FAIL
olarak korundu. İkinci onay sorgusu exit 0 / authorized PASS oldu.
Bu yalnız KDE font politikası/agent sorgusudur; helper ve KCM save çağrılmadı.
Ayrıcalıklı KCM Apply ve stock/Ro karşılaştırması NOT VERIFIED kalır.
[Kanıt ve sınırlar](POLKIT-TEST.md).

## Fonts başlık ve klavye ilerlemesi — 2026-10-24

16 pt taşma düzeltmesi 16/16 tema/font/ölçek kontrolünden geçti; 10 pt özgün
pikseller korundu. Düğme standart Qt AbstractButton oldu; Tab, görünür odak,
erişilebilir rol/ad ve native font diyaloğu açılışı eklendi. Klavye geniş
matrisi **15/16**: tek Cancel dönüşünde uygulama etkinleşmedi. Sonraki beş
stock ve beş Ro tekrarı bunu yeniden üretmedi; odak kararlılığı açık kalır.
Başarısız kayıtlar korunur. [Ayrıntılar](FONTS-KEYBOARD-TEST.md).

## Yeni doğrulamalar

Makinece okunabilir sonuçlar, komut çıktıları, ortam/paket bilgileri ve SHA256
değerleri [kanıt dosyasındadır](evidence/ro-ui-quality/results.json).

Koyu görünümün önceki kaydı (beyaz kartlar, okunamayan yazılar):

![Önceki koyu görünüm](evidence/ro-ui-quality/before-dark.png)

Son görünüm; özgün kartlar, oval kontroller ve gerçekten yüklenen Ro sidebar:

![Düzeltilmiş koyu görünüm](evidence/ro-ui-quality/after-dark.png)

[Açık görünüm](evidence/ro-ui-quality/after-light.png) ·
[16 punto görünüm](evidence/ro-ui-quality/large-font.png) ·
[Tam özgün açık referans](evidence/ro-ui-quality/baseline-full-light.png).

| Kontrol | Sonuç / sınır |
| --- | --- |
| `scripts/validate.py` ve geometri/tema sözleşmesi | PASS |
| QML palet/vurgu değişimi, disabled slider, şekil ve klavye | 4 QtTest sonucu PASS; seçili kontroller, tüm KDE kontrolleri değil |
| RoLight/RoDark, %100/%125/%150/%200 | Gerçek Wayland ekranında sekiz ayrı geçici profil; görsel kayıtlar alındı |
| 16 punto yazı | QSS sabit 13 px kaldırıldı; native alt düğmeler artık tercihe uyuyor. Üst QML düğmesi taşması da düzeltildi: [16/16 test](FONTS-HEADER-TEST.md). Genel erişilebilirlik açık; [widget kanıtı](WIDGET-TEXT-TEST.md) |
| Fonts Apply/Reset/Defaults | Gerçek KCM ve orijinal KDE düğmeleriyle geçici `kdeglobals` kaydı doğrulandı |
| Arama | Fonts için sonuçlar, olmayan sorgu için sıfır satır doğrulandı |
| İleri/geri | 100 singleton isteği ve 100 gerçek pageStack indeksi birlikte doğrulandı; yalnız sinyal sayılması yeterli kabul edilmedi |
| Ertelenen alt sayfa | İlk kullanım öncesi yok; açılış ve geri/ileri sonrası aynı nesnenin korunması doğrulandı |
| Kısa bellek döngüsü | On geçişte bir PSS kaydedildi; bu 100 geçiş uzun süreli sızıntı garantisi değildir |
| Seçili diğer KCM'ler | Workspace, Mouse, Notifications, Accessibility ve Powerdevil açılış kayıtları; donanım/servis işlevleri ayrı doğrulanmalı |
| RPM/SRPM | Disposable Fedora 44 konteynerinde derleme; hosta kurulum yapılmadı |
| RPM işlemleri | Kurulum, yeniden kurulum, yamalı 6.6.4 → stock Fedora 6.7.5 yükseltmesi, sahiplik, kaldırma, stock bütünlüğü |
| Kaynak uyumu | KDE 6.5.6, 6.6.4, 6.6.5, 6.7.5, 6.8.1 üzerinde seçici yaması sıfır fuzz ile uygulanıyor; runtime kabulü değil |
| CI | Normal CI'a sözleşme, QML ve kaynak uyumu kapıları eklendi; bu dal için GitHub CI çalıştırıldığı iddia edilmiyor |

Tam eski Fedora/KF/Qt yığınları bu yeni çalışmada kurulmadı. RPM sürüm
değişimi mevcut konteyner kitaplıklarıyla yapılan paket işlemi testidir.
Ro dosyalarının Fedora yükseltmesinden sonra kalması, arayüzün etkin kaldığı
anlamına gelmez. Oturumun yeniden başlaması sonrası kabul tamamlanmadı.

## Performans kanıtının yorumu

**Sürüm sınırı:** aşağıdaki beş tekrar ölçümü 2026-10-24 `FixedColumns`
düzeltmesinden öncedir. Yeni düzen için performans kabulü ayrıca yapılmalıdır.
Yeni gözlemcili 100 geçişte PSS 136917 → 137317 KiB (+400 KiB) gözlendi;
bu kısa artış sınırsız sızıntı olarak yorumlanmaz ve kararlı bellek PASS sayılmaz.

PSS/RSS ve iki saniyelik boşta CPU, aynı host Wayland ortamında beşer kez
**gözlemci yüklemeden** native uygulama PID'sinden alındı. Bunlar kısa sıcak
açılış gözlemleridir; peak RSS, soğuk açılış veya bütün masaüstü ölçümü değildir.
İlk “görülen hâl” referansındaki yanlış sidebar yolu ayrıca kaydedildi.
Son karşılaştırmada tam özgün sidebar'ı yükleyen ikinci referans kullanılır:
geliştirici commit'inde yalnız iki kaynak sembolü derleme bayraklarıyla ve
yanlış Main.qml yolu geçici kopyada düzeltilmiştir; görseller değiştirilmez.
Bu referans **dokunulmamış commit'in çalıştığı iddiası değildir**. Ham veriler
her iki referansı ayırır; farklı işlev kümesiyle ölçülen stock sonucu da
tasarımlar arası kesin hızlanma iddiası olarak sunulmaz.

Son sayıların tablosu [performans kaydındadır](evidence/ro-ui-quality/performance.md).
Süreç ömrü açılış süresi olarak etiketlenmez. `afterRendering` gözlemi compositor
presentation zamanı değildir; ölçülemeyen açılış/presentation p95 tahmin edilmez.
Sadece bellek sayısını düşürmek için KCM durumları veya görünüm kaldırılmadı.
KCM yaşam döngüsü yeniden yazılmadı; kullanılmayan üçüncü navigasyon sayfası
yalnız ilk erişime kadar ertelenir.

## Kalan hatalar ve doğrulanamayanlar

Adım adım çözüm sırası ve kapanış ölçütleri
[kalan işler kaydındadır](REMAINING-WORK.md).

**2026-10-24 ek doğrulama:** stock ve Ro'da Fonts kaydedilmemiş değişiklikleri,
normal pencere kapatma ve aramadan gerçek fare/klavye seçimi üzerinden
Uygula/Vazgeç/İptal ile **18/18 PASS**. Testin yakaladığı sidebar arama sayfasının
geri kayması, public `ColumnView.FixedColumns` ayarıyla düzeltildi.
[Ayrıntılar ve kapsam sınırı](UNSAVED-CHANGES-TEST.md).

İkinci ek: kategori seçimi ve bekleyen Fonts ayarıyla Back/Forward dahil
**31/31 PASS**. Ro'nun İptal sonrası hedef kategoriye geçmesi engellendi;
Apps & Windows mevcut KDE metadata anahtarıyla `kcm_componentchooser`'a
bağlandı ve gerçek Default Applications arayüzü kaydedildi.
[Yeni kategori/navigasyon kanıtı](evidence/ro-ui-quality/category-navigation.json).

Networking ekinde başlangıç satırı çakışması da yakalandı: gerçek seçim artık
KDE'ye iletilir ve Ro navigasyonu yeni native aktivasyon sinyali olmadan değişmez.
Networking mevcut metadata anahtarıyla `kcm_networkmanagement`'a bağlandı.
Networking **12/12**, önceki regresyonlar **31/31 PASS**; gerçek NetworkManager
durumu salt okunur görüntülendi. Ağ ayarı kaydetme ve Polkit bu sonuçlara dahil
değildir. [Networking kanıtı](evidence/ro-ui-quality/network-category.json).

- Ses KCM'i önceki gözlemcinin doğrudan `qApp->exit()` yolunda 134 ile çıktı.
  Yeni GDB karşılaştırmasında stock ve Ro aynı `PulseAudioQt::Context`
  statik temizliği → QML Loader → QQuickPane → QPixmap SIGABRT zincirini
  gösterdi. Gözlemci KDE'nin normal `window->close()` yoluna düzeltildi;
  stock 3/3 ve Ro 3/3 geçici profil temiz kapandı. Yeni gözlemciyle Fonts
  Apply/Reset/Defaults ve 100 gerçek navigasyon geçişi tekrar geçti.
  [Ek tanı kanıtı](evidence/ro-ui-quality/audio-shutdown-triage.json) ayrı tutulur;
  önceki sonuç dosyası tarihsel kayıttır ve eski gözlemciye aittir.
  Bu ürün/backend düzeltmesi veya gerçek ses oturumu işlev kabulü değildir.
- Önceki stock touchpad çöküşü bağımsız kalır. Önceki stack kaydı PR #8'in
  `7b35b08` commit'indeki kanıtlarında korunur. Bu turda host/provider silinmedi.
- Mouse geçici oturumunda “No pointing devices found” gösterir. Powerdevil ve
  ses gibi oturum servislerine bağımlı sayfaların açılması donanım işlevi PASS
  değildir. İlk testler hostun kullanıcı D-Bus'unu paylaşmaz.
  Sonraki [gerçek oturum salt okunur karşılaştırması](REAL-SESSION-TESTS.md)
  8/8 açılış/kapanış geçti: stock ve Ro 8 Mouse aygıt kaydı ve kayıtlı
  PowerDevil servisi okudu. Ayar değiştirme, ses I/O ve Polkit buna dahil değildir.
- Ayrıcalıklı KCM Apply, stock/Ro yetkilendirme karşılaştırması ve bağımsız ret testi,
  diğer kategorilerde ve diğer KCM'lerle bütün
  kaydedilmemiş ayar yolları, bütün kontrollerin aktif/pasif/hover/focus durumları, ekran okuyucu,
  uzun günlük kullanım ve oturum yeniden başlatma **NOT VERIFIED**.
- PSS kısa ölçümü ve sınırlı render izleme, “animasyon takılmaz” garantisi
  oluşturmaz. Genel **FULL UI PASS / DAILY USE PASS verilmedi**.

## Lisans, köken ve sahiplik

Önceki [49 engellik envanter](https://github.com/Project-Ro-ASD/Ro-KDE-SystemSettings/blob/7b35b08/docs/LICENSE-BLOCKERS.md)
kapatılmadı. Bu dal geliştiricinin eski tabanını kullandığından sonraki audit
dalındaki PO başlık/köken düzeltmeleri otomatik uygulanmış sayılmaz. Yeni renk
değişiklikleri eski dosyaların lisansını temizlemez. RPM/SRPM yalnız yerel test
çıktısıdır; kaynak paketinin üretime kabul edildiği iddia edilmez.

Shell/navigation upstream sahibi **KDE plasma/systemsettings**. Native yama
tabanı **v6.7.5 / d126c08d14a2a0f44a1758fd25e945ae099e34bb**.
Yerel görseller **override**, seçici **izole source patch** prototipidir.
KCM sağlayıcıları, Kirigami ve QQC2 stilleri ayrı upstream sahiplerine aittir;
eski kopyaların tam import revizyonları belirsizliği açık kalır. Ro-Theme'in
paleti okundu; Ro-Theme deposu veya global masaüstü teması değiştirilmedi.

## Güncelleme mimarisinin kararı

[Native köprü prototipi ve KDE/Fedora önerisi](../prototypes/native-bridge/README.md)
ayrıdır. Yalnız sidebar'ı seçen dar yama full KCM/kontrol görünümünü sağlamaz.
Standart Fedora paketi bu yamayı taşımıyorsa yükseltme yükleme noktasını
kaldırır. Eski private yükleyici de desteklenen, minor sürümlere dayanıklı
public sözleşme değildir.

İstenen tam görünüm + güvenlik güncellemelerini engellememe + Fedora
yükseltmesinde kesintisiz görünüm şartları **bugün birlikte kanıtlanmış değil**.
Bu yüzden private API fork'u büyütülmedi. KDE/KCMUtils/ilgili sağlayıcılar ve
Fedora'nın desteklediği görsel yükleme sözleşmesi dış entegrasyon önkoşuludur.
Öneri hazırlandı; upstream'e mesaj/PR gönderilmedi, kabul edilmiş varsayılmadı.

**SOURCE READY: NO.** Yerel görsel düzeltmeler incelenebilir; lisans/köken,
desteklenen yükleyici ve eksik oturum/performance kabulü açık.

**RO-REPO ADMISSION READY: NO / BLOCKED.** Güncellemede zorunlu görünüm şartı,
production kabulü ve yeni attestation sağlanmadı. Sürüm yarışı, versionlock,
Epoch, güncelleme sonrası geri kopyalama, servis, eski KDE ikilisi veya yayın
eklenmedi. PR #7/#8, main, merge, tag/release ve production workflow değişmedi.

## Tekrarlama

```sh
python3 scripts/validate.py
python3 tests/test-visual-contract.py
QT_QPA_PLATFORM=offscreen QT_QUICK_CONTROLS_STYLE=Fusion \
  timeout 60 qmltestrunner-qt6 -input tests/qml -platform offscreen -o -,txt
bash scripts/check-env.sh
bash scripts/fetch-upstream.sh systemsettings
python3 tests/test-native-selector.py
```

Grafik kayıt aracı `scripts/review-native-visuals.py --help` ile belgelenir.
Gözlemci `tests/quality-observer.cpp`, Qt6 Widgets/QuickWidgets/Qml/Quick/Test
ile yalnız test `.so` olarak derlenir. Ölçüm modu gözlemciyi yüklemez.
RPM işlemi aracı `tests/quality-rpm-transactions.py` hostta çalışmayı reddeder.
Geçici profil sonuçları `.work/ro-quality/` altındadır; build, RPM, upstream
checkout ve test kullanıcı dizinleri Git'e eklenmez.
