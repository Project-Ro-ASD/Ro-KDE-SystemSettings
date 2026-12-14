# Ro-KDE-SystemSettings

Ro-ASD için KDE Plasma **System Settings (Sistem Ayarları)** entegrasyon ve downstream özelleştirme bileşeni.

Bu depo yeni bir ayarlar uygulaması yazmaz. KDE'nin mevcut System Settings kabuğunu ve ilgili KCM bileşenlerini kullanmaya devam eder; Ro-ASD'ye özel isim, açıklama, System Settings'e özgü görsel, düzen ve gerektiğinde kaynak kod değişikliklerini küçük ve izlenebilir bir downstream katmanda tutar.

## Amaç

- KDE System Settings davranışını korumak
- Ro-ASD'ye özel değişiklikleri upstream KDE kaynaklarından ayırmak
- mümkün olduğunda patch yerine override kullanmak
- KDE güncellemelerinde taşınması kolay küçük değişiklikler üretmek
- Fedora/Ro-ASD paketleme ve test zinciri için tek sahiplik noktası oluşturmak

## Bu depo ne değildir?

- `Ro-Settings` gibi bağımsız bir ayarlar uygulaması değildir.
- Genel Plasma tema, icon theme, cursor veya wallpaper deposu değildir. Bunlar `Ro-Theme` sorumluluğundadır.
- Genel dağıtım kimliği deposu değildir. Bu alan `ro-asd-branding` tarafından sahiplenilir.
- Genel sistem/masaüstü varsayılanlarının sahibi değildir. Bu alan `ro-asd-defaults` sorumluluğundadır.
- KDE kaynak ağacının tam fork'u değildir.

## Yapı

```text
.roasd/                 Ro-ASD component metadata
assets/                 Yalnız System Settings'e özgü görseller
docs/                   Mimari, ownership ve upstream haritası
overrides/              Metadata / translation / QML override katmanı
packaging/fedora/       Fedora RPM entegrasyonu
patches/                Upstream KDE projesine göre ayrılmış patch'ler
scripts/                Doğrulama ve bakım araçları
tests/                  Component ve runtime smoke testleri
VERSION                  Component sürümü
```

## Ro ayarlar sayfası

`kcm/` altında `kcm_ro_settings` adlı ayrı bir System Settings sayfası ve üst düzey `Ro` kategorisi bulunur. Sayfa, Ro'nun ara rengini (`kdeglobals` → `[Ro] SecondaryColor`) ve Ro Plasma widget'larının ortak ayarlarını (`~/.config/rorc`) düzenler. Kaydederken renk değişikliğini D-Bus ile bildirir ve çalışan widget'lara Plasma betiği üzerinden değerleri gönderir. Sayfa ayrı bir `ro-systemsettings-page` RPM alt paketinde paketlenir; ayrıntılar ve `rorc` sözleşmesi [docs/RO-SETTINGS-PAGE.md](docs/RO-SETTINGS-PAGE.md) içindedir.

## Patch yaklaşımı

Değişikliklerde tercih sırası:

1. mevcut KDE yapılandırma/metadata mekanizması
2. güvenli asset veya metadata override
3. dar kapsamlı QML/runtime override
4. yalnız gerekiyorsa upstream kaynağa patch

Tam KDE kaynak kodu bu depoya vendörlenmez.

Bir patch eklenirken hangi KDE projesine ait olduğu, hangi upstream sürüm/commit üzerinde hazırlandığı ve neden gerekli olduğu belgelenir. İlk upstream haritası için [docs/UPSTREAM-COMPONENTS.md](docs/UPSTREAM-COMPONENTS.md) dosyasına bak.

## Component bilgisi

```text
Ro-ASD type:       component
class:             desktop-integration
component id:      ro-kde-systemsettings
next version:      0.1.1
Fedora baseline:   44
```

Makinece okunabilir tanım `.roasd/component.json` dosyasındadır.

## Doğrulama

```bash
python3 scripts/validate.py
```

GitHub Actions aynı component sözleşmesini pull request ve `main` değişikliklerinde kontrol eder.

## Durum

Fedora 44 x86_64 için somut RPM/SRPM, CMake derlemesi ve Ro-Repo V2 üretici yayın akışı mevcuttur. Sonraki sürüm hazırlığı `0.1.1`'dir; henüz yayımlanmamıştır.

`ro-systemsettings` Fedora'nın `/usr/bin/systemsettings` programını yalnızca kendi sürecine özel XDG/QML yolları ve QSS ile başlatır. Fedora paketi değiştirilmez; global oturum ortamı kurulmaz. Eski `0.1.0` paketinden yükseltme global environment/profile dosyalarını kaldırır. Menüde Ro girdisi `ro-systemsettings.desktop` olarak ayrıdır.

Preload kararlılık nedeniyle kapalıdır. Özel QML kabuğu ve KCM kaynak değişimleri mevcut başlatıcıyla etkinleşmez; derlenen override kitaplığı ve RCC kullanılmıyor. [Etkinlik denetimi](docs/INTEGRATION-STATUS.md) ve [G14 kabul prosedürü](docs/PLASMA-ACCEPTANCE.md) bu sınırı açıklar. Fedora sürümüyle görsel/KCM kabul testi ve eksik upstream kaynak/lisans kayıtları üretim öncesi tamamlanmalıdır. [Paketleme ve yayın adımları](packaging/fedora/README.md), [testler](tests/README.md), [hazırlık kanıtları](docs/PRODUCER-READINESS.md).

## Lisans

Depo kökündeki `LICENSE` GPLv3 metnidir; paket farklı GPL/LGPL lisanslı KDE dosyaları da içerir. Dosya başlıkları korunur. RPM SPDX birleşimi, lisans seçimleri ve eksik köken kayıtları [docs/LICENSING.md](docs/LICENSING.md) içindedir; tüm paketi GPLv3 olarak yeniden lisanslamaz.
