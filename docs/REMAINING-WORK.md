# Kalan işler ve kabul sırası

Tarih: 2026-10-23. Görsel temel: `tugbadmrr / 4a0f33a`.
Çalışma: `feature/restore-tugbadmrr-ui`.

Özgün görünüm, tema düzeltmeleri, gerçek Fonts kaydı ve 100 navigasyon
geçişi için kanıt var. Bunlar bütün KCM'lerin günlük kullanım kabulü değildir.
Mevcut sonuçlar [teslim raporunda](RO-UI-QUALITY-REPORT.md) korunur.

## 1. Test kaynaklı kapanış hatasını ayır — bu turda düzeltildi

Önceki gözlemci doğrudan `qApp->exit()` çağırıyordu. Stock ve Ro ses KCM
yığınları aynı zinciri gösterdi: süreç sonundaki `PulseAudioQt::Context`
temizliği → QML Loader → QQuickPane → QCursor/QPixmap → SIGABRT.
Bu koşul, normal pencere kapatmayı temsil etmiyordu.

Gözlemci artık KDE'nin `window->close()` yolunu çalıştırıyor; kapanış kabulünü
ayrıca kaydediyor ve başarılı durumda Qt'nin normal son pencere kapanışını
bekliyor. Stock üç, Ro üç ayrı geçici profilde temiz kapandı. Fonts
Apply/Reset/Defaults ve 100 geçiş de yeni gözlemciyle tekrar kontrol edildi.
[Tanı ve tekrar sonuçları](evidence/ro-ui-quality/audio-shutdown-triage.json).

Bu bir ürün/backend düzeltmesi değildir. Eski SIGABRT kayıtları silinmedi.
Özel D-Bus ve test gözlemcisi dışındaki gerçek ses oturumu kabulü hâlâ açık.
Stock touchpad çöküşü bundan ayrı izlenir; bu turda yeniden doğrulanmadı.

## 2. Günlük kullanımda veri kaybı ve yetkilendirme kapısını kapat — açık

**2026-10-24 ilerlemesi:** Fonts ile pencere kapatma ve aramadan gerçek
fare/klavye seçimi için Uygula/Vazgeç/İptal matrisi stock + Ro **18/18 PASS**.
Testin bulduğu arama odağı/sayfa geri kayması `SideBarItem.qml` içinde
`FixedColumns` seçimiyle düzeltildi. [Test ve kapsamı](UNSAVED-CHANGES-TEST.md).
Kategori ve bekleyen Fonts ayarıyla geri/ileri eklendi: genişletilmiş matris
**31/31 PASS**. İptal sonrası yanlış kategoriye geçiş ve Apps & Windows'un
native KCM bağlantısı düzeltildi. Tüm kategori yolları, diğer KCM'ler, gerçek
oturum servisleri ve Polkit nedeniyle 2. adım tümüyle kapanmadı.

Networking için 12 ek vaka ve yeni kaynaklarla 31 regresyon vakası geçti.
Başlangıç alt satırı/üst satır çakışması nedeniyle satır eşitliği tek başına
kullanılmaz; yeni native aktivasyon sinyali beklenir. Networking native KCM'ye
metadata ile bağlandı. Ağ profili/bağlantı değişimi ve Polkit hâlâ açık.

On görünür ana kategori ayrı geçici profillerde gerçek tıklamayla açıldı:
**10/10 açılış PASS**; geçerli native modül başlığı var, görünür plugin/QML
yükleme hata paneli yok. [Açılış kanıtı](evidence/ro-ui-quality/category-openings.json).
Bu, alt KCM'lerin tamamını veya gerçek oturum servislerinin işlevlerini kapsamaz.

Gerçek Plasma kullanıcı D-Bus'unda stock/Ro Mouse, Sound, Power Management,
Notifications açılış/kapanışı **8/8 PASS**. Stock/Ro Mouse 8 backend aygıt kaydı
okuyor; PowerDevil servisi ikisinde de kayıtlı. Özel bus referansında sırasıyla
0/false. [Gerçek oturum kapsamı](REAL-SESSION-TESTS.md). Target ayar kaydı ve
ayrıcalıklı KCM kaydı denenmedi; 2. adımın bunları kapsayan kabulü hâlâ açık.

Polkit: gerçek oturumda kullanıcı İptal seçimini doğruladı, sorgu exit 1 ile
yetki vermedi; exit 3 bekleyen otomatik kontrol FAIL olarak korundu. Ardından
onay sorgusu exit 0 / authorized PASS oldu. Helper/KCM save çalıştırılmadı.
[Ham sonuçlar ve sınırlar](POLKIT-TEST.md). Ayrıcalıklı KCM Apply, stock/Ro
karşılaştırması ve bağımsız ret/başarısız kimlik doğrulama senaryoları açık.

Önce Fonts gibi geri alınabilir ayarlarda kaydedilmemiş değişiklikle başka
KCM'ye geçiş denenmeli. İptal, kaydet ve vazgeç seçeneklerinin her biri;
ileri/geri, arama sonucu ve pencere kapatmayla ayrı doğrulanmalı. Amaç yalnız
diyaloğun görünmesi değil, seçilen davranışın ve gerçek dosya kaydının doğru
olmasıdır. Otomasyon hâlâ geçici kullanıcı profilinde çalışmalıdır.

Ardından gerçek Plasma oturumunda ses, fare/touchpad ve güç yönetimi işlevleri
stock/Ro karşılaştırılmalı. Geçici oturumda servisin veya cihazın bulunmaması
PASS sayılmaz. Polkit için parola/onay, iptal ve ret; aynı KDE yetkilendirme
yoluyla test edilmeli. Gerçek parola kullanıcı tarafından girilir; kayda alınmaz.

**Kapanış ölçütü:** veri kaybı yok; aynı eylem stock ile aynı kayıt ve
yetkilendirme sonucunu veriyor; başarısızlık ve iptal yolu da kanıtlı.

## 3. Kalan görünüm ve erişilebilirlik açıklarını gider — açık

2026-10-24: beş sabit 13 px QSS kuralı kaldırıldı. Üç Breeze widget'ında
16 pt tercihine uyum ve görünür odak geçti; 10 pt altı ekran görüntüsü byte
eşit. Native Fonts'ta açık/koyu × 10/16 pt önce/sonra 8 açılış temiz,
footer 16 pt yazısı 18 → 28 px; 10 pt ölçüleri aynı.
[Ölçümler ve sınırlar](WIDGET-TEXT-TEST.md). Bu kayıttaki başlık düğmesi
taşması aşağıdaki adımda giderildi; QTabBar/QGroupBox başlıklarının runtime
kontrolü ve genel kabul açık.

Sonraki düzeltme: Fonts başlık düğmesi içerikle büyüyor; 16 pt taşma
giderildi, 10 pt açık/koyu tam pencere pikselleri korundu. İki tema × iki
font × dört ölçekte **16/16 PASS**. [Kanıt ve kapsam](FONTS-HEADER-TEST.md).
Düğme standart AbstractButton oldu; Tab, görünür odak, erişilebilir rol/ad ve
native diyalog aktivasyonu eklendi. Geniş klavye matrisi **15/16**: tek vakada
Cancel sonrası ana pencere etkinleşmedi/odak dönmedi. Sonraki stock ve Ro beşer
tekrarda bu sorun gözlenmedi; kapanmış sayılmaz. [Klavye kanıtı](FONTS-KEYBOARD-TEST.md).
2026-10-25: on ek Ro odak izi geçti; dialog transient parent ana pencere.
Gerçek oturum manuel Space/Enter → Cancel vakasında kullanıcı odak dönüşünü
doğruladı (tek manuel vaka PASS); önceki aralıklı otomasyon hatası kapanmaz.
Dar pencere düzeni ve diğer kontroller ayrıca açık.

Sekiz tema/ölçek kaydı mevcut. Sıradaki hedefler: aktif/pasif pencere,
hover, klavye focus, disabled ve seçili durumlar; tema/vurgu değişiminde
açık kalan KCM'lerin yeniden renklenmesi. Üç seçili widget
odağı görünür bulundu; bütün focus durumları için genel kabul henüz yok. Sorunlar ölçülerek, özgün kart/sidebar/oval geometrisi
korunarak düzeltilmeli. Ekran okuyucu kabulü ayrıca gerekli.

**Kapanış ölçütü:** kontrol okunabilir, klavyeyle erişilebilir ve odak görünür;
%100/%125/%150/%200 ile büyük yazıda kesilme/taşma yok. Global tema sorunu
Ro-Theme'e aittir; bu depoda genel tema değişikliği yapılmaz.

## 4. Performans kabulündeki ölçüm boşluklarını kapat — açık

2026-10-24'teki `FixedColumns` düzeltmesi sonrasında önceki beş tekrar ölçümü
yeni arayüz durumuna otomatik taşınmaz. Yeni gözlemcili 100 geçişte PSS
136917 → 137317 KiB (+400 KiB) oldu. Bu kısa ve instrumentasyonlu artış için
kararlı bellek/sızıntı kararı verilmez; uzun döngü ve gözlemcisiz ölçüm gerekir.

Beş tekrar PSS/RSS ve kısa boşta CPU ölçümü mevcut; tam özgün referansa göre
bellek gerilemesi gözlenmedi. Açılış süresi, ilk sunulan kare ve compositor
presentation p95 henüz ölçülmedi. `afterRendering` p95 bunların yerine geçmez.

Sıra: ilk görünür/sunulan kare tanımını ve ekran yenilemesini kaydet; aynı
KCM/ekran koşulunda beş stock ve Ro tekrarı al; boşta sürekli çizim olup
olmadığını incele; navigasyon ve KCM yükleme sürelerini ayrı raporla. Sonra
uzun oturum ve tekrarlı navigasyonla belleğin kararlı hâle gelip gelmediğini
kontrol et. Profiling ile sonuç ölçümü ayrı tutulmalı.

**Kapanış ölçütü:** açılış/PSS mevcut tam görsel referanstan kötüleşmiyor,
boşta sürekli yeniden çizim yok; navigasyon p95 en fazla iki ekran yenileme
aralığı. Ölçülemeyen metrik NOT VERIFIED kalır. Yeni daemon/polling eklenmez.

## 5. Lisans ve köken envanterini geri getirilen ağaçla eşleştir — açık

Önceki 49 engellik liste kapatılmadı. Bu sayı, geri getirilen dalın yeni ve
tamamlanmış bir lisans denetimi olarak sunulmamalı. Her dosya için kaynak
proje/dosya, ilk import commit'i, mümkünse kesin upstream revizyonu,
korunan bildirimler ve downstream değişikliklerin yazarlığı eşleştirilmeli.
Sonraki audit dalındaki PO düzeltmeleri bu eski tabanda var sayılmamalı.

Önce Git geçmişi ve karşılaştırılabilir upstream kaynaklarıyla kanıt topla;
kalan özgün Ro dosyaları için geliştiricinin mevcut lisans beyanını bul.
Kanıt yoksa izin uydurma veya salt SPDX ekleyerek dosyayı temiz sayma.

**Kapanış ölçütü:** dağıtılacak her dosyanın kaynağı ve uygulanabilir lisans
kanıtı var; belirsiz kaynak production payload'a girmiyor.

## 6. Güncelleme mimarisini somut kabul testinden geçir — BLOCKED

Bu, yayına giden yoldaki temel mimari engel. Eski private yükleyici yalnız
inceleme aracıdır. Küçük native seçici yaması sidebar'ı açıyor fakat bütün
KCM/kontrol görünümünü taşımıyor. Standart Fedora RPM'i yükleme noktasını
kaldırıyorsa Ro dosyalarının diskte kalması yeterli değildir.

Önce her görsel override için sahibi ve ihtiyaç duyduğu yükleme noktası
çıkarılmalı. Mevcut [dar prototip/öneri](../prototypes/native-bridge/README.md)
üzerinden KDE/Fedora'nın taşıyabileceği sözleşmenin bütün görünümü karşılayıp
karşılamadığı değerlendirilmelidir. Dış projelerin kabulü henüz yok; bu turda
kimseye mesaj veya PR gönderilmez. Private kancalar genişletilmez.

Desteklenen bir sözleşme elde edilirse ayrı Ro görsel paketiyle gerçek Fedora
yığınlarında eski → yeni RPM yükseltmesi, yeniden oturum açma, Ro görünümünün
etkinliği ve stock bütünlüğü birlikte test edilir. İki önceki minor ve sonraki
erişilebilir aday için runtime matrisi gerekir; yamanın sıfır fuzz uygulanması
bunun yerine geçmez.

**Kapanış ölçütü:** standart Fedora güvenlik/KDE güncellemesi sonrası tam Ro
görünümü etkin; sürüm yarışı, Epoch, versionlock, geri kopyalama, eski ikili
veya güncelleme bekletme yok. Bu koşul sağlanamıyorsa mimari BLOCKED kalır.

## 7. Kabul kararlarını ayrı ver

- Görsel/günlük kullanım: **NOT VERIFIED**; yukarıdaki oturum ve ölçüm açıkları var.
- SOURCE READY: **NO**; lisans/köken, yükleyici ve kabul testleri açık.
- RO-REPO ADMISSION READY: **NO / BLOCKED**; güncelleme devamlılığı kanıtlanmadı.
- Yeni attestation: **BLOCKED / NOT VERIFIED**; reddedilen release doğrulaması
  tekrar veya başka yoldan tetiklenmez. Eski kanıtlar bunun yerine geçmez.

Sabit 13 px widget yazısı ve büyük yazıda Fonts başlık taşması düzeltildi.
Sıradaki uygulama işi kalan klavye/odak ve tema durumlarını doğrulamaktır. Gerçek oturumda işlevsel KCM
ve ayrıcalıklı kayıt karşılaştırmaları da açık kalır.
Mimari ve köken incelemesi de üretime hazırlık önkoşulu olarak açık tutulur.
Production kurulum/yayın, push, PR değişikliği, merge veya tag bu turda yapılmadı.
