# Ro-KDE-SystemSettings

Ro-ASD'nin KDE Plasma **Sistem Ayarları**'na eklediği **Ro sayfası**.

Bu depo KDE'nin Sistem Ayarları uygulamasını çatallamaz, sarmalamaz ve değiştirmez. Fedora'nın `plasma-systemsettings` paketi olduğu gibi kullanılır; Ro'ya özgü ayarlar KDE'nin herkese açık eklenti noktasıyla, sıradan bir **KCM** (ayar modülü) olarak eklenir. KDE güncellendiğinde bu depoda taşınacak bir yama yoktur.

## Ne ekler?

- Sistem Ayarları'nda üst düzey **Ro** kategorisi (`settings-ro.desktop`)
- Bu kategoride **Ro** sayfası (`kcm_ro_settings`):
  - Ro ara rengi (`kdeglobals` → `[Ro] SecondaryColor`)
  - Ro Plasma widget'larının ortak ayarları (`~/.config/rorc`)

Ayrıntılar ve `rorc` sözleşmesi: [docs/RO-SETTINGS-PAGE.md](docs/RO-SETTINGS-PAGE.md).

## Görünüm nereden gelir?

Sistem Ayarları'nın görünümü bu depodan değil, sistemin seçili stilinden ve renk şemasından gelir. Ro görünümü **Ro-Style** (Qt widget stili "Ro") ve Ro-Theme tarafından sağlanır; Sistem Ayarları da diğer KDE uygulamaları gibi bunu kendiliğinden kullanır.

## Mimari ilke

| İhtiyaç | Yol | Yer |
|---|---|---|
| Ro'ya özel ayar | KCM eklentisi | bu depo, `kcm/` |
| Ro kategorisi | `systemsettings/categories/*.desktop` | bu depo, `kcm/` |
| Görünüm | Qt stili + renk şeması | Ro-Style, Ro-Theme |
| Dağıtım kimliği ("Hakkında") | `os-release`, `kcm-about-distrorc` | ro-asd-branding |
| Modül gizleme, varsayılanlar | KDE kiosk / `/etc/xdg` | ro-asd-defaults |

Sembol kancalama (LD_PRELOAD), başlatıcı sarmalayıcı, KDE QML dosyalarının kopyalanması ve Fedora dosyalarının üzerine yazılması bu depoda yasaktır; `tests/test-contract.py` bunu denetler. Ayrıntı: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Geliştirme

```bash
cmake -B build -S . && cmake --build build
python3 scripts/validate.py
python3 tests/test-contract.py
```

RPM derleme ve kurulum testleri tek kullanımlık Fedora 44 konteynerinde çalışır: [tests/README.md](tests/README.md).

## Paket

`ro-kde-systemsettings` (Fedora 44, x86_64): KCM eklentisi, Ro kategorisi ve Türkçe çeviri. Yayın akışı: [packaging/fedora/README.md](packaging/fedora/README.md).
