/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

// KDED module: prepares the blurred/tinted background and accent-recoloured
// logo sheet for the Ro login splash screen so Splash.qml only opens them.

#include "splashimages.h"

#include <QCryptographicHash>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QImage>
#include <QMetaObject>
#include <QSaveFile>
#include <QStandardPaths>
#include <QThreadPool>
#include <QTimer>
#include <QVariantMap>

#include <KConfigGroup>
#include <KConfigWatcher>
#include <KDEDModule>
#include <KPluginFactory>
#include <KSharedConfig>

#include <algorithm>

using namespace Qt::StringLiterals;

namespace {

constexpr int kFormatVersion = 1;
constexpr int kStartDelayMs = 15000;
constexpr int kDebounceMs = 3000;
// plasmashell can start late on a slow login; ask again this many times.
constexpr int kMaxRetries = 8;
constexpr qint64 kSlideshowMinIntervalMs = 5 * 60 * 1000;

constexpr QLatin1StringView kLogoSheetPath("/usr/share/plasma/look-and-feel/org.ro.dark/contents/splash/logo-sheet.png");

QColor parseColour(const QString &value)
{
    const QString trimmed = value.trimmed();
    if (trimmed.isEmpty()) {
        return {};
    }
    const QStringList parts = trimmed.split(u',');
    if (parts.size() >= 3) {
        bool okR = false, okG = false, okB = false;
        const int r = parts[0].trimmed().toInt(&okR);
        const int g = parts[1].trimmed().toInt(&okG);
        const int b = parts[2].trimmed().toInt(&okB);
        if (okR && okG && okB) {
            return QColor(std::clamp(r, 0, 255), std::clamp(g, 0, 255), std::clamp(b, 0, 255));
        }
    }
    QColor named(trimmed);
    return named.isValid() ? named : QColor();
}

struct JobInput {
    QString cacheDir;
    QString bgPath;
    QString logoPath;
    QString statePath;
    QString logoSheetPath;
    QString plugin;
    QString wallpaperFile;
    qint64 wallpaperMtime = 0;
    qint64 logoSheetMtime = 0;
    bool hasWallpaper = false;
    bool hasLogoSheet = false;
    SplashImages::TintOptions tint;
    QColor accentColor;
    QString digest;
    QString nonWallpaperKey;
};

struct JobOutput {
    bool wroteBg = false;
    bool wroteLogo = false;
};

QString computeDigest(const JobInput &in)
{
    QCryptographicHash hash(QCryptographicHash::Sha256);
    auto add = [&hash](const QString &s) {
        hash.addData(s.toUtf8());
        hash.addData(QByteArrayView("\0", 1));
    };
    add(QString::number(kFormatVersion));
    add(in.plugin);
    add(in.hasWallpaper ? in.wallpaperFile : QString());
    add(QString::number(in.wallpaperMtime));
    add(in.hasLogoSheet ? in.logoSheetPath : QString());
    add(QString::number(in.logoSheetMtime));
    add(in.tint.enabled ? u"1"_s : u"0"_s);
    add(in.tint.color.isValid() ? in.tint.color.name(QColor::HexRgb) : QString());
    add(QString::number(in.tint.strength, 'f', 4));
    add(QString::number(in.tint.balance, 'f', 4));
    add(in.accentColor.isValid() ? in.accentColor.name(QColor::HexRgb) : QString());
    return QString::fromLatin1(hash.result().toHex());
}

QString computeNonWallpaperKey(const JobInput &in)
{
    return QStringLiteral("%1|%2|%3|%4|%5|%6")
        .arg(in.tint.enabled ? 1 : 0)
        .arg(in.tint.color.name(QColor::HexRgb))
        .arg(in.tint.strength, 0, 'f', 4)
        .arg(in.tint.balance, 0, 'f', 4)
        .arg(in.accentColor.name(QColor::HexRgb))
        .arg(in.logoSheetMtime);
}

QString readStateFile(const QString &path)
{
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        return {};
    }
    return QString::fromLatin1(file.readAll()).trimmed();
}

void writeStateFile(const QString &path, const QString &digest)
{
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly)) {
        return;
    }
    file.write(digest.toLatin1());
    file.commit();
}

bool saveImageAtomic(const QImage &image, const QString &path, const char *format, int quality)
{
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly)) {
        return false;
    }
    if (!image.save(&file, format, quality)) {
        file.cancelWriting();
        return false;
    }
    return file.commit();
}

} // namespace

class RoSplashBackground : public KDEDModule
{
    Q_OBJECT

public:
    RoSplashBackground(QObject *parent, const QList<QVariant> &)
        : KDEDModule(parent)
        , m_config(KSharedConfig::openConfig(u"kdeglobals"_s))
        , m_watcher(KConfigWatcher::create(m_config))
    {
        m_debounce.setSingleShot(true);
        m_debounce.setInterval(kDebounceMs);
        connect(&m_debounce, &QTimer::timeout, this, &RoSplashBackground::refresh);

        connect(m_watcher.data(), &KConfigWatcher::configChanged, this, [this](const KConfigGroup &group) {
            if (group.name().startsWith(u"Colors:"_s) || group.name() == u"General"_s) {
                m_debounce.start();
            }
        });
        QDBusConnection::sessionBus().connect(QString(), u"/KGlobalSettings"_s, u"org.kde.KGlobalSettings"_s, u"notifyChange"_s,
                                              this, SLOT(globalSettingsChanged(int, int)));
        QDBusConnection::sessionBus().connect(u"org.kde.plasmashell"_s, u"/PlasmaShell"_s, u"org.kde.PlasmaShell"_s,
                                              u"wallpaperChanged"_s, this, SLOT(wallpaperChanged(uint)));

        // Prepare once after login settles.
        QTimer::singleShot(kStartDelayMs, this, &RoSplashBackground::refresh);
    }

private Q_SLOTS:
    void globalSettingsChanged(int type, int)
    {
        // 0 = PaletteChanged
        if (type == 0) {
            m_debounce.start();
        }
    }

    void wallpaperChanged(uint screen)
    {
        if (screen == 0) {
            m_debounce.start();
        }
    }

    void refresh()
    {
        if (m_running) {
            m_pending = true;
            return;
        }
        m_config->reparseConfiguration();

        m_running = true;
        QDBusMessage msg =
            QDBusMessage::createMethodCall(u"org.kde.plasmashell"_s, u"/PlasmaShell"_s, u"org.kde.PlasmaShell"_s, u"wallpaper"_s);
        msg.setAutoStartService(false);
        msg << static_cast<uint>(0);

        auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(msg), this);
        connect(watcher, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher *call) {
            call->deleteLater();
            const QDBusPendingReply<QVariantMap> reply = *call;
            if (reply.isError()) {
                finishJob();
                if (m_retries < kMaxRetries) {
                    ++m_retries;
                    QTimer::singleShot(kStartDelayMs, this, &RoSplashBackground::refresh);
                }
                return;
            }
            m_retries = 0;
            startJob(reply.value());
        });
    }

private:
    QColor readAccentColor() const
    {
        // plasma-apply-colorscheme -a updates [Colors:Selection] DecorationFocus
        // without rewriting [General] AccentColor, so prefer DecorationFocus.
        const KConfigGroup selection = m_config->group(u"Colors:Selection"_s);
        const QColor focus = parseColour(selection.readEntry("DecorationFocus", QString()));
        if (focus.isValid()) {
            return focus;
        }
        const QColor accent = parseColour(m_config->group(u"General"_s).readEntry("AccentColor", QString()));
        if (accent.isValid()) {
            return accent;
        }
        return parseColour(selection.readEntry("BackgroundNormal", QString()));
    }

    QColor readSelectionColor() const
    {
        return parseColour(m_config->group(u"Colors:Selection"_s).readEntry("BackgroundNormal", QString()));
    }

    void startJob(const QVariantMap &wp)
    {
        JobInput in;
        const QString genericCache = QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation);
        if (genericCache.isEmpty()) {
            finishJob();
            return;
        }
        in.cacheDir = genericCache + u"/ro-splash"_s;
        in.bgPath = in.cacheDir + u"/background.jpg"_s;
        in.logoPath = in.cacheDir + u"/logo.png"_s;
        in.statePath = in.cacheDir + u"/state"_s;
        in.logoSheetPath = QString(kLogoSheetPath);

        const QFileInfo logoInfo(in.logoSheetPath);
        in.hasLogoSheet = logoInfo.isFile() && logoInfo.isReadable();
        if (in.hasLogoSheet) {
            in.logoSheetMtime = logoInfo.lastModified().toMSecsSinceEpoch();
        }

        in.plugin = wp.value(u"wallpaperPlugin"_s).toString();
        const bool supportedPlugin = (in.plugin == u"org.kde.image"_s || in.plugin == u"org.kde.slideshow"_s);
        if (supportedPlugin) {
            const QString resolved = SplashImages::resolveWallpaperFile(wp.value(u"Image"_s).toString());
            if (!resolved.isEmpty()) {
                const QFileInfo wpInfo(resolved);
                if (wpInfo.isFile() && wpInfo.isReadable()) {
                    in.wallpaperFile = resolved;
                    in.wallpaperMtime = wpInfo.lastModified().toMSecsSinceEpoch();
                    in.hasWallpaper = true;
                }
            }
        }

        in.accentColor = readAccentColor();
        in.tint.enabled = wp.value(u"FollowAccent"_s, false).toBool();
        const QString tintSource = wp.value(u"TintSource"_s, u"system"_s).toString();
        if (tintSource == u"system"_s) {
            in.tint.color = readSelectionColor();
        } else {
            in.tint.color = parseColour(wp.value(u"TintColor"_s).toString());
        }
        in.tint.strength = std::clamp(wp.value(u"TintStrength"_s, 100.0).toDouble() / 100.0, 0.0, 1.0);
        in.tint.balance = std::clamp(wp.value(u"TintBalance"_s, 0.0).toDouble() / 100.0, -1.0, 1.0);

        in.digest = computeDigest(in);
        in.nonWallpaperKey = computeNonWallpaperKey(in);

        const QString lastDigest = readStateFile(in.statePath);
        const bool bgOk = !in.hasWallpaper || QFileInfo::exists(in.bgPath);
        const bool logoOk = !in.hasLogoSheet || QFileInfo::exists(in.logoPath);
        if (in.digest == lastDigest && bgOk && logoOk) {
            finishJob();
            return;
        }

        // Throttle slideshow wallpaper writes to at most once per 5 minutes.
        const qint64 nowMs = QDateTime::currentMSecsSinceEpoch();
        if (in.plugin == u"org.kde.slideshow"_s && in.nonWallpaperKey == m_lastNonWallpaperKey && m_lastSlideshowWriteMs > 0
            && (nowMs - m_lastSlideshowWriteMs) < kSlideshowMinIntervalMs) {
            finishJob();
            return;
        }

        const bool isSlideshow = (in.plugin == u"org.kde.slideshow"_s);
        const QString nonWpKey = in.nonWallpaperKey;

        m_pool.start([this, in, isSlideshow, nonWpKey, nowMs]() {
            QDir().mkpath(in.cacheDir);
            JobOutput out;
            QColor centerColor(7, 16, 24);

            bool bgExpectedOk = !in.hasWallpaper;
            bool logoExpectedOk = !in.hasLogoSheet;
            if (in.hasWallpaper) {
                const QImage src(in.wallpaperFile);
                if (!src.isNull()) {
                    const SplashImages::BackgroundResult bg = SplashImages::makeBackground(src, in.tint);
                    if (!bg.image.isNull()) {
                        centerColor = bg.centerColor;
                        out.wroteBg = saveImageAtomic(bg.image, in.bgPath, "JPG", 90);
                        bgExpectedOk = out.wroteBg;
                    }
                } else {
                    QFile::remove(in.bgPath);
                    bgExpectedOk = true;
                }
            } else {
                QFile::remove(in.bgPath);
            }

            if (in.hasLogoSheet) {
                const QImage sheet(in.logoSheetPath);
                if (!sheet.isNull()) {
                    const SplashImages::LogoResult logo = SplashImages::makeLogo(sheet, in.accentColor, centerColor);
                    if (!logo.image.isNull()) {
                        out.wroteLogo = saveImageAtomic(logo.image, in.logoPath, "PNG", -1);
                        logoExpectedOk = out.wroteLogo;
                    }
                }
            }

            if (bgExpectedOk && logoExpectedOk) {
                writeStateFile(in.statePath, in.digest);
            }

            QMetaObject::invokeMethod(
                this,
                [this, out, isSlideshow, nonWpKey, nowMs]() {
                    m_lastNonWallpaperKey = nonWpKey;
                    if (isSlideshow && out.wroteBg) {
                        m_lastSlideshowWriteMs = nowMs;
                    }
                    finishJob();
                },
                Qt::QueuedConnection);
        });
    }

    void finishJob()
    {
        m_running = false;
        if (m_pending) {
            m_pending = false;
            m_debounce.start();
        }
    }

    KSharedConfig::Ptr m_config;
    KConfigWatcher::Ptr m_watcher;
    QTimer m_debounce;
    QString m_lastNonWallpaperKey;
    qint64 m_lastSlideshowWriteMs = 0;
    bool m_running = false;
    bool m_pending = false;
    int m_retries = 0;
    // Last member: its destructor waits for a running job before the rest goes away.
    QThreadPool m_pool;
};

K_PLUGIN_CLASS_WITH_JSON(RoSplashBackground, "ro_splash_background.json")

#include "rosplashbackground.moc"
