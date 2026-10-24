# Polkit kontrolü ve insan etkileşimi sınırı

Bu araç yalnız yetki sorgusudur. Native System Settings test PID'si adına
kurulu KDE `org.kde.fontinst.manage` politikası `pkcheck` ile sorgulanır.
Font helper'ı, font kurulumu veya ayrıcalıklı KCM save/Apply çağrılmaz.
Bu, ayrıcalıklı KCM kaydı için uçtan uca PASS değildir.

## Doğrulanan etkileşimsiz adım

2026-10-24: gerçek Plasma D-Bus'unda orijinal `/usr/bin/systemsettings`, Ro
inceleme katmanı ve geçici HOME ile Fonts sayfası render edildi. D-Bus PID'si
yalnız testin child PID'siyle, executable yolu orijinal ikiliyle eşleşti.
`pid,start-time,uid` üçlüsü kullanıldı; PID yeniden kullanımına karşı başlangıç
zamanı kontrol edildi. İş bitince yalnız aynı test penceresi kapatıldı.

Sonuç **exit 2 / authentication-required**: yetki verilmedi, kimlik doğrulama
gerektiği bildirildi. Bu sonuç onay/iptal/ret diyaloğunun çalıştığı iddiası
değildir. [Kaynak/policy/binary hash'leri ve ham sonuç](evidence/ro-ui-quality/polkit-noninteractive.json).
Çıkış kodları kurulu `pkcheck(1)` man sayfasından doğrulandı:
0 yetkili, 1 yetkisiz, 2 etkileşim/agent yok, 3 kullanıcı iptali, 126 argüman,
127 sorgu hatası. Stderr kimlik doğrulama istediğini belirtiyorsa 2 ayrıca
`authentication-required` olarak kaydedilir.

## İptal ve onay adımları

Araç varsayılan olarak etkileşimsizdir. `--interactive --expect cancelled`
veya `--interactive --expect authorized` yalnız kullanıcı sistemin kendi
parola penceresinde bulunabildiğinde çalıştırılır. Önce iptal, sonra onay
denenmesi cache'in iptal kontrolünü gizlemesini önler. Mevcut yetki cache'i
zorla silinmez, policy/rule değiştirilmez ve alternatif agent kurulmaz.
Parola sohbetten veya araç argümanından alınmaz; auth penceresi yakalanmaz.

Hazır komutun temel biçimi:

```sh
python3 scripts/review-native-polkit.py \
  --stage .work/network-category-review/ro-stage \
  --loader .work/network-category-review/ro-build/libsystemsettings_override.so \
  --observer .work/polkit-review/observer.so \
  --scheme /usr/share/color-schemes/RoDark.colors \
  --output .work/polkit-review/new-probe
```

Çıktı dizini yeni olmalıdır. Capture runner mevcut System Settings varsa
çalışmayı reddeder; test başka pencereye yönlendirilmez. En fazla 180 saniye
açık tutulan pencere geçici profile aittir. Kapatma ve timeout temizliği
yalnız doğrulanan kendi PID/start-time kimliğine uygulanır.

## Gerçek oturumda insan etkileşimli sonuçlar — 2026-10-24

Kullanıcı hazır olduğunu belirttikten sonra önce İptal, sonra onay denendi.
İlk sorguda kullanıcı sistem parola penceresini görüp **İptal** seçtiğini
sohbette açıkça doğruladı. `pkcheck` **exit 1 / not-authorized** döndürdü.
Bu nedenle `--expect cancelled` (exit 3) otomatik kontrolü **FAIL** oldu;
ham sonuç değiştirilmedi. Gözlenen İptal davranışı yetki vermedi, fakat
çıkış kodu tek başına iptali diğer ret nedenlerinden ayırmıyor.

İkinci sorgu **exit 0 / authorized**, beklenen sonuç **PASS** döndürdü.
Her iki testte orijinal System Settings PID'si doğrulandı; yalnız kendi
penceresi kapatıldı ve capture exit 0 oldu. Helper çalıştırılmadı, ayar
kaydedilmedi, parola okunmadı veya kaydedilmedi.
[Ham iki sonuç ve kapsam](evidence/ro-ui-quality/polkit-interactive.json).

Bu kanıt kurulu KDE politikası ve mevcut Plasma auth agent'ı içindir.
Stock/Ro ayrıcalıklı KCM Apply karşılaştırması, kimlik doğrulama başarısızlığı
ve bağımsız policy ret senaryosu **NOT VERIFIED** kalır.
**Ayrıcalıklı native KCM save: NOT VERIFIED.** Yeni attestation
**BLOCKED / NOT VERIFIED**; bu sorgu bunun yerine geçmez.
