# Ro ekranlarının bakımı

Ro ekranları (`overrides/`) KDE'nin QML dosyalarının Ro tasarımıyla yeniden
yazılmış halleridir. KDE bir ekrana yeni ayar eklediğinde ya da bir adı
kaldırdığında bunu Ro ekranına **bir insan** taşır. Otomatik birleştirme
yapılmaz: yeni bir upstream sürümünün Ro stilinde doğru göründüğünü yalnız
gözle doğrulamak mümkündür.

Bu arada kullanıcı bozuk ekran görmez. Her grup `overrides/skin-groups.json`
içinde doğrulandığı sürümü (`validated`, `major.minor`) taşır. Çalışan Plasma,
KF veya Qt farklıysa kanca o grubu kapatır ve stok KDE ekranı açılır.

## Ne zaman

`fedora-watch` iş akışı her gün Fedora 44'ü (updates ve updates-testing)
tarar ve şu başlıklarla issue açar:

| Issue | Anlamı | Yapılacak |
| --- | --- | --- |
| `Fedora plasma-systemsettings X` | Fedora yeni System Settings çıkardı. Ro deposu önceliklidir, kullanıcı Fedora'nınkini almaz. | Aşağıdaki "Yeni Fedora sürümü" |
| `Fedora Qt 6.N private API` | Yeni Qt, bizim derlemenin istediği özel API'yi sağlamıyor; o Qt güncellemesi takılır. | Aynı kaynağı yeniden derle (`RELEASE_TAG` +1, `qt_private_api`) |
| `Ro ekranları plasma/kf/qt X.Y doğrulaması` | Doğrulanmamış bir sürüm geliyor; gelince ilgili gruplar stok ekrana düşer. | Aşağıdaki "Ekranları doğrulama" |

## Yeni Fedora sürümü (plasma-systemsettings)

1. Fedora 44 konteynerinde `dnf download --source plasma-systemsettings`.
2. `packaging/fedora/plasma-systemsettings/plasma-systemsettings.spec.fedora`
   dosyasını yeni spec ile, `baseline.json`'u (NEVR, Source0 SHA256,
   `upstream_tag`, `qt_private_api`) yeni değerlerle değiştir.
3. `patches/systemsettings/0001-ro-skin-hook.patch` yeni kaynağa uygulanıyor
   mu bak (`tests/build-plasma-systemsettings.sh` dener). Yama yalnız çağrı
   noktalarını içerir; uygulanmazsa satırları yeni kaynağa taşı.
4. Plasma `major.minor` değiştiyse "Ekranları doğrulama"yı da yap.
5. `release-plasma-systemsettings.yml`'i elle (dry run) çalıştır, sonra
   `plasma-systemsettings-v<Version>-<Release>` etiketini at.

## Ekranları doğrulama

1. Yeni sürümü içeren Fedora 44 konteynerinde iki paketi derle ve kur
   (`tests/prepare-fedora44.sh`, `tests/build-plasma-systemsettings.sh`,
   `tests/test-build-rpm.sh`).
2. Upstream değişikliklerini oku: her grubun upstream dosyası
   ve o sürüm aralığındaki commit'ler (ör. `git log vA..vB -- kcms/<kcm>/ui`).
   Kaldırılan `kcm.*` adları sessizce `undefined` döner; hata vermez, bu yüzden
   C++ başlıklarındaki `Q_PROPERTY`/`Q_INVOKABLE` değişikliklerine özellikle bak.
3. Yeni ayarları Ro ekranına, o dosyadaki mevcut satır/kart kalıbıyla ekle.
   Metinleri upstream'deki `i18n` çağrısıyla **birebir** kullan; çeviri KDE
   kataloğundan gelir.
4. `tests/test-skin-runtime.sh`: her ekran QML hatasız açılmalı, bütün gruplar
   etkin olmalı, `tests/check-skin-i18n.py` çevrilmemiş metin bulmamalı.
5. `tests/review-skin-screens.sh` ekran görüntülerine bak; gerekirse gerçek
   Plasma oturumunda dene.
6. `overrides/skin-groups.json` içinde `validated` sürümünü yükselt, sürüm çıkar.

## Çeviriler

`overrides/translations/<alan>.po` yalnız Ro'nun eklediği veya değiştirdiği
Türkçe metinleri taşır. Derlemede kurulu upstream kataloğuyla birleşir (Ro
girdileri önce gelir) ve kanca birleşik kataloğu yalnız Türkçe için kullanır.
Yeni bir Ro metni yazarken mümkünse upstream metnini kullan; değilse İngilizce
msgid ile yaz ve Türkçesini buraya ekle.

## Hata ayıklama

- `QT_LOGGING_RULES=org.ro.systemsettings.skin=true systemsettings` hangi grubun
  neden etkin/pasif olduğunu yazar.
- `RO_SYSTEMSETTINGS_SKIN=0 systemsettings` Ro ekranlarını kapatır (stok ile
  karşılaştırma ve destek için).
