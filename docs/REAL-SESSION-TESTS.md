# Gerçek Plasma servisleriyle salt okunur doğrulama

2026-10-24; orijinal Fedora 44 `/usr/bin/systemsettings` ve geçici HOME/config.
Ro yalnız test sürecinin staged görselleri/inceleme yükleyicisiyle etkinleştirilir.
KCM sağlayıcıları, kayıt ve yetkilendirme kodları değiştirilmedi.

## Özel ve gerçek kullanıcı D-Bus'unun farkı

Önceki özel D-Bus testinde Mouse `KWinWaylandBackend` aygıt sayısı **0**,
PowerDevil servis kaydı **false**. Aynı gözlemciyle gerçek Plasma kullanıcı
D-Bus'unda stock ve Ro Mouse aygıt sayısı **8**, PowerDevil servis kaydı
**true**. Sayı fiziksel fare sayısı olarak yorumlanmaz; backend'in aygıt kayıtlarıdır.

Stock/Ro × Mouse, Sound, Power Management ve Notifications açılışı/kapanışı:
**8/8 PASS**. Mouse aygıt listesi ve PowerDevil servis erişimi pozitif olarak
okundu. Audio/Notifications için arayüz render/kapanış kontrolü var; ses I/O,
bildirim gönderme veya bütün modellerin satır sayısı kabulü yok.

[Komutlar, kaynak hash'leri ve sonuçlar](evidence/ro-ui-quality/real-session-readonly.json).
Tam görüntüler olası yerel aygıt bilgileri nedeniyle `.work/real-session-review/`
altında tutulur; hash'leri kayıtta saklanır.

## Mevcut uygulamayı koruma

`--real-session-read-only` açıkken:

- Gerçek `org.kde.KWin` servisi bulunmalı.
- Mevcut `org.kde.systemsettings` varsa, dosya/profil yaratılmadan test reddedilir.
- Başlatma sonrası D-Bus sahibinin PID'si yalnız bu testin kendi child PID'si
  olmalıdır; yabancı pencere etkinleştirilmez veya değiştirilmez.
- Sadece listelenmiş native read-only KCM'ler, orijinal ikili ve gözlemci
  kullanılabilir. Apply/Reset/Defaults eylemleri, unsaved testleri, ölçüm modu
  ve alternatif ikili reddedilir.
- Devralınmış `RO_REVIEW_*` ayarları temizlenir; bu modda dolaylı eylem
  seçilemez. Oturum yapılandırması hâlâ geçici HOME'dadır.

Koruma gerçek D-Bus üzerinde de sınandı: kendi Mouse testi açıkken ikinci
Fonts çağrısı exit 2 ile reddedildi, çıktı dizini yaratılmadı ve ilk Mouse
testi aynı 8 aygıt kaydıyla tamamlandı.

## Tekrarlama

Normal Qt test gözlemcisi derlendikten sonra:

```sh
python3 tests/run-real-session-readonly.py \
  --stage .work/network-category-review/ro-stage \
  --loader .work/network-category-review/ro-build/libsystemsettings_override.so \
  --observer .work/real-session-review/observer-final.so \
  --scheme /usr/share/color-schemes/RoDark.colors \
  --output .work/real-session-review/new-comparison
```

System Settings açıkken bu test çalışmaz; uygulama zorla kapatılmaz.

## Açık kabul sınırları

Bu sonuç tam kullanıcı ayar profiliyle günlük kullanım kabulü değildir.
Mouse ayarı, ses seviyesi/çıkışı, güç profili/parlaklık/askıya alma, bildirim
ayarları değiştirilmedi. Polkit onay/iptal/ret ve ayrıcalıklı KCM kaydı
**NOT VERIFIED**. Eski stock touchpad çöküşü ayrı kalır; bu test touchpad
KCM'sinin onarıldığını kanıtlamaz. Yeni attestation **BLOCKED / NOT VERIFIED**.
