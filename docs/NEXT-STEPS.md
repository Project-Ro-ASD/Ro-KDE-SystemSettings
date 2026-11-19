# Ro Ayarları · Sıradaki işler

Yazı Tipleri için kartlı Ro Açık/Ro Koyu tasarımı seçildi. Geçici Fedora 44
VM önizlemesinde iki tema, açılır liste, yazı tipi diyaloğu ve yan menüde
Geri/İleri doğrulandı. Bu deneme arşiv paketine yalıtılmış güncel QML
kaynaklarını yükledi.

1. [ ] **Normal yükleme yolunu doğrula.** Temiz Fedora 44 derlemesinde RPM/SRPM
   üret. Standart KDE, normal Ro başlatıcısı ve izole Ro önizlemesinde hangi
   QML kaynaklarının seçildiğini karşılaştır. Üretim çözümünde Qt private
   interposition veya QRC gölgelemesini genişletme. Standart KDE Ayarları
   kullanıcı için erişilebilir kalsın.
2. [ ] **Yazı Tipleri kabulünü tamamla.** Ro Açık, Ro Koyu, farklı vurgu,
   %150 ölçek ve büyük yazıyla kontrast, odak ve dar pencereyi dene.
   Geçici profilde gerçek Uygula, Sıfırla, Varsayılanlar, kaydedilmemiş
   değişikliği iptal etme ve yeniden açınca doğru değeri görme testlerini yap.
3. [ ] **KDE güncelleme matrisini çalıştır.** Kalıcı VM kopyalarında minor
   KDE/Qt güncellemesi öncesi ve sonrası Ro görünümünü ve ayara erişimi
   ayrı doğrula. Major sürüm için ayrı deneme yap. Uyumsuzlukta standart KDE
   Ayarları’nın erişilebilir olduğunu doğrula.
4. [ ] **Tasarımı iki KCM’ye genişlet.** Yazı Tipleri kabulünden sonra Fare ve
   Erişilebilirlik sayfalarında kart, kontrol ve odak dilini doğrula.
   Sistem genelindeki stil, renk ve ikon kararlarını Ro-Theme ile eşleştir.
5. [ ] **Performans tabanını yenile.** Aynı KCM, ölçek ve temada stock/Ro için
   ilk görünür kare, sidebar tepkisi ve KCM ilk çizimini ayrı ölç. p50/p95
   kaydet. 60 Hz’de sidebar tepkisi için iki kareyi (~33 ms) hedefle.
   Arama filtreleme ve ilk açılışı profille, yalnız ölçülen darboğazları
   değiştir. Birkaç yüz geçişte PSS, CPU, boşta çizim ve ayar durumunu izle.
6. [ ] **Yayın kabulünü kapat.** Lisans ve kaynak kökeni, kalıcı ayar ve Polkit
   doğrulaması, paket işlemleri ve CI kaynak kimliği kontrolleri tamamlanınca
   yayın hazırlığını yeniden değerlendir.

Daha önceki [kabul ve doğrulama ayrıntıları](REMAINING-WORK.md) geçerlidir.
