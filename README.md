# Ro-KDE-SystemSettings

KDE Plasma **Sistem Ayarları**'nın Ro görünümü ve Ro'ya özgü ayarları.

KDE'nin Sistem Ayarları çatallanmaz ve dışarıdan müdahale edilmez. Fedora'nın
`plasma-systemsettings` paketi tek küçük bir yamayla ("Ro kancası") yeniden
derlenir. Kanca, Ro ekip tasarımlarını Sistem Ayarları'nın kendi QML motoruna
Qt'nin herkese açık API'siyle yükler. Ayrıntı: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Ne içerir?

- **Ro kabuğu:** yan menü, kategori kartları, Geri/İleri gezinme, Tez Ayarlar sayfası
- **Ro tasarımlı KCM sayfaları:** Fare, Erişilebilirlik, Ekran, Ses, Yazı Tipleri,
  Bildirimler, Güç, Giriş Ekranı, Genel Davranış, Öntanımlı Uygulamalar,
  Canlandırmalar, Güncellemeler, Hakkında, Karşılama
- **Ro ayarları**, ayrı bir Ro bölümü olmadan ait oldukları kategorilerde: Ara Renk
  (Görünüş), Uygulama Başlatıcı ve Kontrol Merkezi (Çalışma Alanı), Panel Saati ve
  Hava Durumu (Dil ve Zaman) ([docs/RO-SETTINGS-PAGE.md](docs/RO-SETTINGS-PAGE.md))

## Paketler

| Paket | Kaynak | Ne |
| --- | --- | --- |
| `plasma-systemsettings` (`.roasdN`) | `packaging/fedora/plasma-systemsettings/`, `hook/`, `patches/` | Fedora'nın System Settings'i + Ro kancası |
| `ro-kde-systemsettings` | `packaging/fedora/ro-kde-systemsettings.spec` | Ro ekranları (`overrides/`), Ro sayfası (`kcm/`) |

## Güvenlik ağı

Her ekran grubu doğrulandığı Plasma/KF/Qt sürümünü taşır. Çalışan sürüm
farklıysa o grup için stok KDE ekranı açılır; yarı bozuk Ro ekranı görünmez.
`RO_SYSTEMSETTINGS_SKIN=0 systemsettings` Ro ekranlarını tamamen kapatır.
Yeni KDE sürümlerinde yapılacaklar: [docs/SKIN-MAINTENANCE.md](docs/SKIN-MAINTENANCE.md).

## Geliştirme ve test

```bash
python3 scripts/validate.py
python3 tests/test-contract.py
```

Paket derleme, kurulum ve ekran testleri tek kullanımlık Fedora 44
konteynerinde: [tests/README.md](tests/README.md).
