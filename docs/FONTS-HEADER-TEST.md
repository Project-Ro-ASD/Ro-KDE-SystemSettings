# Fonts başlık düğmesi: büyük yazıda taşma düzeltmesi

2026-10-24. Görsel temel `tugbadmrr / 4a0f33a`. Fonts KCM sahibi KDE
**plasma-workspace** (`plasma-workspace-libs 6.7.5`); uygulama kabuğu
**systemsettings v6.7.5 / d126c08d14a2a0f44a1758fd25e945ae099e34bb**.
Bu değişiklik mevcut Ro `kcm_fonts/main.qml` override'ındadır; upstream kaynak
patch'i, yeni KCM veya global Ro-Theme değişikliği değildir.

## Sorun ve düzeltme

“Tümünü Ayarla…” metni 16 pt büyüdüğünde sabit 180×32 düğmenin dışına taşıyordu.
Qt'nin `truncated` özelliği false kalıyordu; bu yüzden yalnız bu özelliği
kontrol etmek yanlış PASS verebilirdi. Önceki sürümün gerçek native capture'ında
label'ın düğme sınırlarının dışına çıktığı kaydedildi.

Düğme artık içerik genişliği +24 ve yüksekliği +8 ile, **en az 180×32** olur.
10 pt ölçüsü, kartlar, renk, 16 radius ve native `kcm.adjustAllFonts()` çağrısı
korunur. 16 pt ölçüsü 210×37 olur. Bu iki adaptif boyut değişikliği görsel
sözleşmede açık bir erişilebilirlik istisnasıdır; diğer geometri/action
karşılaştırmaları aynen sürer.

## Sonuç

- RoLight/RoDark × 10/16 pt × %100/%125/%150/%200: **16/16 PASS**.
- Gerçek orijinal KDE Fonts sayfası, geçici HOME ve özel D-Bus ile açılır/kapanır.
- Label görünür, doğal metin ölçüsü sığar ve düğme içinde kalır.
- 10 pt: aynı güncel ekran koşullarındaki önce/sonra tam pencere pikselleri
  açık ve koyu temada aynıdır. Tarihsel farklı boyutlu capture'lar karşılaştırma
  kanıtı yapılmadı.
- Önceki 16 pt taşma kaydı negatif referans olarak korunur.

[Ham sonuçlar ve komutlar](evidence/ro-ui-quality/fonts-header-fit.json).
[Önce](evidence/ro-ui-quality/fonts-header-before-16.png) ·
[Sonra](evidence/ro-ui-quality/fonts-header-after-16.png).

```sh
python3 tests/run-font-header-matrix.py   --stage .work/font-header-review/ro-stage   --loader .work/font-header-review/ro-build/libsystemsettings_override.so   --observer .work/font-header-review/observer.so   --output .work/font-header-review/new-matrix
```

Stage/loader CMake ile yalnız `.work/` altına derlenir/kurulur; host RPM'ine
kurulmaz. Observer test-only shared library'dir, Qt6 Widgets/QuickWidgets/Qml/
Quick/Test ile derlenir. Eski yükleyici yalnız inceleme aracıdır.

## Açık sınırlar

Sonraki [klavye çalışması](FONTS-KEYBOARD-TEST.md) Tab/rol/ad ve native diyalog
aktivasyonu ekledi; odak dönüşünde geniş matris 15/16 olduğu için kararlılık
açık. Dar penceredeki başlık düzeni ve diğer kontroller ayrıca açık. Hover/disabled/aktif-pasif,
canlı tema değişimi ve ekran okuyucu için genel kabul verilmez. FULL UI PASS,
SOURCE READY veya Ro-Repo kabulü verilmez. Performans ve güncelleme mimarisi
ayrı açık kalır. Yeni attestation **BLOCKED / NOT VERIFIED**.
