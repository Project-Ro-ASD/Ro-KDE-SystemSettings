# Fonts: klavye erişimi ve açık odak dönüşü sorunu

2026-10-24. Görsel temel tugbadmrr `4a0f33a`; önceki taşma düzeltmesi
`e2f902c`. Fonts sağlayıcısı KDE **plasma-workspace**, native uygulama
**systemsettings v6.7.5 / d126c08d14a2a0f44a1758fd25e945ae099e34bb**.
Kurulu Qt 6.11.2; başka Qt/KDE paket yığınları için runtime kabulü verilmez.

## Değişiklik

Ro başlık düğmesinin yalnız MouseArea içeren Rectangle'ı standart Qt Quick
Controls `AbstractButton` ile değiştirildi. Aynı merkezlenmiş içerik, palet,
oval arka plan ve adaptif 180×32 minimum korunur. Normal görünümün açık/koyu
10 pt tam pencere pikselleri öncekiyle aynı. Tab odağı görünür kenarlıkla
belirtilir. Açık `Accessible.name`, düğmenin görünen metnini kullanır.
Space kontrolün kendi davranışıdır; Return/Enter mevcut `clicked` yoluna
bağlanır. `onClicked` yine doğrudan **kcm.adjustAllFonts()** çağırır.
Yeni ayar backend'i, auth yolu, üretim servisi veya global tema değişikliği yok.
Bu bir System Settings'e özgü QML override; upstream C++ yaması değil.

## Testler ve açık sonuç

| Kontrol | Sonuç |
| --- | --- |
| İlk probe | Tab ve üç tuş diyaloğu açtı; erişilebilir ad boştu. Ad eklendi. Beklenen dialog sınıfı testte düzeltildi. |
| İlk geniş matris | 13/16; bazı Cancel dönüşlerinde odak kaybı nedeniyle sonraki Enter denenemedi. |
| Asenkron odak gözlemli geniş matris | **15/16**; tek vakada Enter diyaloğu açtı ancak Cancel sonrası uygulama etkin değildi ve odak 2 saniyede dönmedi. |
| Stock beş tekrar | Space/fare native diyaloğu açıp iptal etti; odak kaybı gözlenmedi. Return/Enter açmadı. Ro'ya özel tüm kriterleri karşılamaması stock işlev hatası diye sunulmaz. |
| Ro beş tekrar | 5/5; Tab, görünür focus, erişilebilir rol/ad, Space/Return/Enter/fare ile 20 native dialog açılışı ve Cancel geçti. Altı font ayarı ve config değişmedi. |
| Varsayılan görünüm | Açık/koyu 10 pt önce/sonra pikseller aynı. |
| Host | `rpm -V plasma-systemsettings` exit 0, boş çıktı; ikili SHA256 öncekiyle aynı. |

**Odak dönüşü kararlılığı açık kalır.** Sonraki başarılı beş tekrar, önceki
başarısız vakayı silmez. Sorunun Ro, Qt/KDE veya Wayland pencere etkinleştirme
koşullarından hangisine ait olduğu belirlenmedi. Stock'a bağımsız hata olarak
atanmaz. Odak test tarafından zorla geri verilmez; uygulama backend'ine
kanıtsız workaround eklenmez. Gerçek oturumda tekrarlanabilir manuel senaryo
ve pencere etkinleşme/odak izi sıradaki tanı adımıdır.

[Ham sonuçlar ve başarısız kayıtlar](evidence/ro-ui-quality/fonts-keyboard.json) ·
[Görünür odak](evidence/ro-ui-quality/fonts-keyboard-focus.png).
Stock probe'unun boş accessible-name sonucu, gerçek ekran okuyucu testi değildir.
Matrisin erken sürümleri genel font + config'i kontrol eder; son karşılaştırma
font/fixed/smallestReadableFont/toolBarFont/menuFont/activeFont değerlerinin
altısını denetler. İlk yanlış label seçimi fit kanıtı yapılmadı.

## Tekrarlama

```sh
python3 tests/run-font-header-matrix.py --keyboard \
  --stage .work/font-header-review/keyboard-stage \
  --loader .work/font-header-review/ro-build/libsystemsettings_override.so \
  --observer .work/font-header-review/stock-compare-observer.so \
  --output .work/font-header-review/new-keyboard-matrix
```

Stage ve observer yalnız `.work/` içindedir. `--font-header-keyboard` yalnız
izole Fonts capture'ına izin verir; gerçek kullanıcı bus'ı, actions/save,
measure veya başka KCM ile birleştirilemez. Dört yasak kombinasyonun exit 2
ile output oluşturmadan reddedildiği doğrulandı. Diyaloglar yalnız testin kendi
sürecinde açılır ve Reject/Cancel uygulanır. Beklenmeyen dialog sınıfı testte
FAIL olur; parola, font kurulumu veya privileged helper çağrılmaz.

Genel FULL UI/DAILY USE PASS verilmez. SOURCE READY **NO**, Ro-Repo kabulü
**NO / BLOCKED**. Yeni attestation **BLOCKED / NOT VERIFIED**. Dar pencere,
diğer kontroller, canlı tema/vurgu ve ekran okuyucu testleri açık.

## 2026-10-25 odak izi ve gerçek manuel vaka

Ro on ek tekrarda Tab/rol/ad ve dört dialog açma/Cancel kontrolünü geçti.
Native diyalogların QWidget parent ve transient parent bağlantısı ana
System Settings penceresine gidiyor; sahipsiz dialog varsayımı bu kayıtlarda
desteklenmiyor. Stock beş ek tekrarda Space/fare ve odak dönüşü gözlendi.
Bunlar önceki aralıklı otomasyon hatasının kök nedenini kanıtlamaz.

Gerçek Plasma kullanıcı bus'ında orijinal native Ro inceleme penceresi geçici
HOME ile açıldı. KWin ve testin kendi PID kimliği doğrulandı; mevcut başka
System Settings penceresi devralınmadı. Kullanıcı Space/Enter ile açıp Cancel
ettiğinde iki denemede de odak ve klavye kullanımının korunduğunu açıkça
doğruladı. Pencere temiz kapandı (exit 0). Otomasyon bu manuel vakada tuş
göndermedi. **Manuel vaka PASS**; genel odak kararlılığı ve FULL UI kabulü
hâlâ verilmez. Host ayar kaydı veya ayrıcalıklı işlem yapılmadı.
[Odak izleri, native guard ve manuel gözlem](evidence/ro-ui-quality/fonts-focus-trace.json).
