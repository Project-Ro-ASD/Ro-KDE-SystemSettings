# Beş tekrarlı kısa Wayland ölçümü

Uygulama PID'si; gözlemci yok. İki ve dört saniyede smaps/CPU örneği.
CPU sütunu iki saniyelik boşta pencerenin medyanıdır; sürekli sıfır CPU iddiası değildir.

| Varyant | PSS medyan (MiB) | RSS medyan (MiB) | Boşta CPU (s / 2 s) |
| --- | ---: | ---: | ---: | ---: |
| Tam özgün Ro + yalnız açılma/yol uyumluluk düzeltmeleri | 124.99 | 279.65 | 0.00 |
| İyileştirilmiş Ro | 123.52 | 268.71 | 0.00 |
| Stock Fedora KDE (farklı görsel/işlev kümesi) | 131.94 | 277.54 | 0.00 |
| İlk görülen karışık sidebar referansı | 123.40 | 277.57 | 0.00 |

Tam referansa göre medyan fark: PSS -1.47 MiB; RSS -10.94 MiB.

Örneklem küçük; PSS paylaşılan sayfalara göre değişir. Peak RSS, soğuk açılış,
süreç ömründen çıkarılmış açılış süresi veya bütün masaüstü karşılaştırması değildir.

Gözlemcili ayrı 100 geçişte sidebar afterRendering aralığı p95: 22.28 ms; 1349 aralık örneği.
Bu ölçüm compositor presentation zamanı değildir; presentation p95 = NOT VERIFIED.
Ham beşli örnekler, iki zaman noktası ve CPU tickleri results.json içindedir.
