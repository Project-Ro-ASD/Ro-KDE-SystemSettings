# Widget yazı boyutu ve görünür odak kontrolü

2026-10-24. Özgün görsel temel tugbadmrr `4a0f33a`; KDE System Settings
`v6.7.5 / d126c08d14a2a0f44a1758fd25e945ae099e34bb`.
Bu değişiklik upstream kaynak yaması değil, mevcut System Settings'e özgü
`overrides/theme/tabs.qss` uyarlamasıdır. Beş sabit `font-size: 13px`
kuralı kaldırıldı; renkler, radius, padding ve yerleşim kuralları korunur.
Kontroller kullanıcı fontunu miras alır; büyük yazıda doğal boyutları büyür.
Global Ro-Theme değiştirilmedi. Eski yükleyici yalnız izole incelemede kullanıldı.

## Bulgular

| Kontrol | Önce | Sonra |
| --- | --- | --- |
| 16 pt QPushButton/QToolButton/QComboBox | Yazı yüksekliği 18 px; tercih uygulanmıyor | 28 px; tercih uygulanıyor |
| 10 pt üç widget | Yazı yüksekliği 18 px | Aynı ölçüler ve size hint; altı normal/focus PNG byte eşit |
| Klavye odağı, üç Breeze widget | Görünür | Görünür; odak stili değiştirilmedi |
| Native Fonts, iki tema × iki font × önce/sonra | 8 açılış/kapanış temiz | 16 pt footer yazıları 18 → 28 px; düğme yüksekliği 36 → 43 px |
| Native Fonts 10 pt | Kart/sidebar ve footer ölçüleri | Öncekiyle aynı |

[Ham ölçümler, komutlar ve hash'ler](evidence/ro-ui-quality/widget-text-scaling.json).
[Önce 16 pt](evidence/ro-ui-quality/widget-font-before-dark-16.png) ·
[Sonra 16 pt](evidence/ro-ui-quality/widget-font-after-dark-16.png).

Test-only `tests/widget-text-smoke.cpp`, Qt Widgets/Breeze ile üç kontrolün
font metriklerini ve Tab odağının görüntüde fark oluşturmasını denetler.
Ürün uygulaması, KCM altyapısı veya servis değildir.

```sh
c++ -std=c++17 -fPIC tests/widget-text-smoke.cpp -o .work/widget-text-review/probe $(pkg-config --cflags --libs Qt6Widgets Qt6Test)
QT_QPA_PLATFORM=offscreen .work/widget-text-review/probe overrides/theme/tabs.qss 10 .work/widget-text-review/recheck-10
QT_QPA_PLATFORM=offscreen .work/widget-text-review/probe overrides/theme/tabs.qss 16 .work/widget-text-review/recheck-16
```

Önceki QSS için aynı testin 16 pt çıkışı 1'dir; hata kaydı korunur.
Gerçek KDE capture komutları kanıt JSON'undadır. Observer, footer metriklerini
salt okunur kaydeder; capture geçici HOME ve özel D-Bus kullanır.

## Açık sınırlar

QTabBar/QGroupBox başlıkları için ayrıca runtime tipografi kontrolü gerekir.
Tüm kontrollerin tüm durumları, ekran okuyucu ve tüm ölçek/font kombinasyonları
bu testin kapsamında değildir. 16 pt Fonts üstündeki “Tümünü Ayarla…” metni
hâlâ kesiliyor; QML erişilebilirlik işi açık. Bu tur yeni performans kabulü
veya **FULL UI PASS** verilmez. Minor KDE güncellemelerinde stillerin font
mirası ve layout davranışı tekrar test edilmelidir; desteklenen native yükleme
sözleşmesi sorunu çözülmüş değildir. Yeni attestation **BLOCKED / NOT VERIFIED**.
