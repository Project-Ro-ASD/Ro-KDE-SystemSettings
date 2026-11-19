# Kontrol durumları: görünür klavye odağı

2026-10-25. Özgün görsel temel tugbadmrr `4a0f33a`. Mevcut Ro payload'ındaki
ModernRadioButton, ModernSlider ve desktop/Slider odak almasına rağmen test
paletlerinde odak farkı çizmiyordu. Yalnız visualFocus durumunda kenarlık
rengi/kalınlığı değişir. Ölçüler, kartlar, normal/hover/pressed dalları korunur;
yeni ürün nesnesi, animasyon, servis, polling veya backend eklenmez.

Bu System Settings'e özgü mevcut override dosyası uyarlamasıdır. Desktop Slider
upstream sahibi KDE **qqc2-desktop-style**; kurulu dosya sağlayıcısı
`kf6-qqc2-desktop-style 6.31.0-1.fc44`. Modern dosyalar Ro sarmalayıcılarıdır;
kesin ilk import/upstream revizyonları hâlâ köken engelidir. Root lisans veya
bu düzeltmeler eski dosyaların kökenini otomatik temizlemez. Global Ro-Theme
ve kurulu KDE kaynakları değiştirilmedi.

| Test | Önce | Sonra |
| --- | --- | --- |
| Bağımsız Modern bileşenleri | Dört focus vakası FAIL | Genişletilmiş genel QML suite 24/24 PASS |
| desktop/Slider dosyasını açıkça yükleyen fixture | İki focus vakası FAIL | Payload suite 21/21 PASS |
| Geometri/action sözleşmesi | Mevcut taban | 3/3 PASS |

Testler iki **sentetik Kirigami paleti** ve offscreen Fusion renderer kullanır;
gerçek RoLight/RoDark oturumunun tamamını temsil etmez. Hover, disabled fare/
klavye etkileşimi, canlı palet/vurgu değişimi ve görünür focus denetlenir.
Seçili/seçili olmayan radyo focus vakaları vardır. Shared fixture test
tekrarını azaltır. [Ham sonuçlar ve hash'ler](evidence/ro-ui-quality/control-states.json).

```sh
QT_QPA_PLATFORM=offscreen QT_QUICK_CONTROLS_STYLE=Fusion qmltestrunner-qt6 -input tests/qml -platform offscreen -o -,txt
QT_QPA_PLATFORM=offscreen QT_QUICK_CONTROLS_STYLE=Fusion qmltestrunner-qt6 -input tests/payload-qml -platform offscreen -o -,txt
python3 scripts/validate.py
python3 tests/test-visual-contract.py
```

**Önemli yükleme sınırı:** doğrudan dosyayı test etmek, native uygulamanın onu
kullandığını kanıtlamaz. Modern dosyalara repo QML'inde doğrudan referans
bulunmadı; harici kullanım ihtimali yalnız bu aramayla dışlanmaz. Native
motorun Desktop.Slider/RadioButton kimlik kontrolü ayrı bir entegrasyon engeli
buldu; [yükleme raporu](DESKTOP-OVERRIDE-LOAD-STATUS.md). Bu düzeltmeler bütün
KCM'lerde görünür oldu veya FULL UI PASS sağladı denmez. Kaynak lisansları,
güncelleme mimarisi ve eksik gerçek oturum kontrolleri açık kalır.
