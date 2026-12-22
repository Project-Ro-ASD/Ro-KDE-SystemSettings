/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "roskin.h"

#include <QApplication>
#include <QCryptographicHash>
#include <QDateTime>
#include <QDir>
#include <QDirIterator>
#include <QEvent>
#include <QFile>
#include <QFileInfo>
#include <QFileSelector>
#include <QHash>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLoggingCategory>
#include <QMutex>
#include <QQmlAbstractUrlInterceptor>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWidget>
#include <QSet>
#include <QStandardPaths>
#include <QTemporaryDir>
#include <QTimer>
#include <QUrl>

#include <KCModule>
#include <KLocalizedString>
#include <kcoreaddons.h>

#include <algorithm>
#include <memory>

Q_LOGGING_CATEGORY(ROSKIN, "org.ro.systemsettings.skin", QtInfoMsg)

namespace
{
// Qt caches palette() brushes in QSS. Refresh once after the palette settles.
class PaletteRefresh final : public QObject
{
public:
    explicit PaletteRefresh(QApplication *app)
        : QObject(app)
    {
        app->installEventFilter(this);
    }

    bool eventFilter(QObject *receiver, QEvent *event) override
    {
        if (receiver == qApp && event->type() == QEvent::ApplicationPaletteChange && !m_pending) {
            m_pending = true;
            QTimer::singleShot(0, this, [this] {
                const QString sheet = qApp->styleSheet();
                if (!sheet.isEmpty()) {
                    qApp->setStyleSheet(sheet);
                }
                m_pending = false;
            });
        }
        return false;
    }

private:
    bool m_pending = false;
};

struct Group {
    QString id;
    bool active = false;
    bool intercept = true; // false: served through importPaths (Ro-only QML modules)
    QString reason;
    QStringList needs;
    QStringList importPaths; // absolute
    QHash<QString, QString> files; // qrc path ("/kcm/x/main.qml") -> absolute Ro file
};

struct Manifest {
    bool loaded = false;
    QString baseDir;
    QList<Group> groups;
    QJsonObject translations;
    QJsonObject categories;
    QJsonObject stylesheet;
    QJsonObject placement;
    QJsonObject pages;
};

QString majorMinor(const QString &version)
{
    const QStringList parts = version.split(QLatin1Char('.'));
    return parts.size() >= 2 ? parts[0] + QLatin1Char('.') + parts[1] : version;
}

bool skinDisabledByUser()
{
    return qEnvironmentVariable("RO_SYSTEMSETTINGS_SKIN") == QLatin1String("0");
}

// Versions of the running system, compared at major.minor granularity.
QHash<QString, QString> runningVersions(const QString &plasmaVersion)
{
    return {
        {QStringLiteral("plasma"), majorMinor(plasmaVersion)},
        {QStringLiteral("kf"), majorMinor(KCoreAddons::versionString())},
        {QStringLiteral("qt"), majorMinor(QString::fromLatin1(qVersion()))},
    };
}

// Empty string = compatible; otherwise the reason it is not.
QString checkVersions(const QJsonObject &validated, const QHash<QString, QString> &running)
{
    if (validated.isEmpty()) {
        return QStringLiteral("no validated versions recorded");
    }
    for (auto it = validated.begin(); it != validated.end(); ++it) {
        const QString have = running.value(it.key());
        const QString want = majorMinor(it.value().toString());
        if (have.isEmpty()) {
            return QStringLiteral("unknown version key '%1'").arg(it.key());
        }
        if (have != want) {
            return QStringLiteral("%1 %2 running, validated for %3").arg(it.key(), have, want);
        }
    }
    return {};
}

QString manifestPath()
{
    const QString env = qEnvironmentVariable("RO_SYSTEMSETTINGS_SKIN_MANIFEST");
    return env.isEmpty() ? QString::fromLatin1(RoSkin::DefaultManifest) : env;
}

Manifest &manifest(const QString &plasmaVersion = {})
{
    static Manifest m;
    static bool parsed = false;
    if (parsed) {
        return m;
    }
    parsed = true;

    if (skinDisabledByUser()) {
        qCInfo(ROSKIN) << "Ro skin disabled by RO_SYSTEMSETTINGS_SKIN=0";
        return m;
    }
    QFile file(manifestPath());
    if (!file.open(QIODevice::ReadOnly)) {
        return m; // skin package not installed: stock System Settings
    }
    QJsonParseError error;
    const QJsonObject root = QJsonDocument::fromJson(file.readAll(), &error).object();
    if (error.error != QJsonParseError::NoError || root.value(QStringLiteral("schema")).toInt() != 1) {
        qCWarning(ROSKIN) << "Ignoring invalid Ro skin manifest" << file.fileName() << error.errorString();
        return m;
    }
    if (root.value(QStringLiteral("hook")).toInt() > RoSkin::HookVersion) {
        qCWarning(ROSKIN) << "Ro skin manifest needs a newer hook; using stock System Settings";
        return m;
    }

    m.loaded = true;
    m.baseDir = QFileInfo(file).absolutePath();
    const QHash<QString, QString> running = runningVersions(plasmaVersion);

    const QJsonArray groups = root.value(QStringLiteral("groups")).toArray();
    for (const QJsonValue &value : groups) {
        const QJsonObject object = value.toObject();
        Group group;
        group.id = object.value(QStringLiteral("id")).toString();
        group.intercept = object.value(QStringLiteral("intercept")).toBool(true);
        group.reason = checkVersions(object.value(QStringLiteral("validated")).toObject(), running);
        for (const QJsonValue &need : object.value(QStringLiteral("needs")).toArray()) {
            group.needs.append(need.toString());
        }
        for (const QJsonValue &path : object.value(QStringLiteral("importPaths")).toArray()) {
            group.importPaths.append(m.baseDir + QLatin1Char('/') + path.toString());
        }
        const QJsonObject files = object.value(QStringLiteral("files")).toObject();
        for (auto it = files.begin(); it != files.end(); ++it) {
            const QString target = m.baseDir + QLatin1Char('/') + it.value().toString();
            if (!QFileInfo::exists(target)) {
                group.reason = QStringLiteral("missing file %1").arg(target);
                break;
            }
            group.files.insert(QDir::cleanPath(it.key()), target);
        }
        group.active = group.reason.isEmpty() && !group.files.isEmpty();
        m.groups.append(group);
    }
    // A group whose dependency is inactive must not show a half-working screen.
    for (bool changed = true; changed;) {
        changed = false;
        for (Group &group : m.groups) {
            if (!group.active) {
                continue;
            }
            for (const QString &need : std::as_const(group.needs)) {
                const auto dep = std::find_if(m.groups.cbegin(), m.groups.cend(), [&](const Group &g) {
                    return g.id == need;
                });
                if (dep == m.groups.cend() || !dep->active) {
                    group.active = false;
                    group.reason = QStringLiteral("needs inactive group %1").arg(need);
                    changed = true;
                    break;
                }
            }
        }
    }
    for (const Group &group : std::as_const(m.groups)) {
        qCInfo(ROSKIN).noquote() << "group" << group.id << (group.active ? QStringLiteral("active") : QStringLiteral("inactive: ") + group.reason);
    }
    m.translations = root.value(QStringLiteral("translations")).toObject();
    m.categories = root.value(QStringLiteral("categories")).toObject();
    m.stylesheet = root.value(QStringLiteral("stylesheet")).toObject();
    m.placement = root.value(QStringLiteral("placement")).toObject();
    m.pages = root.value(QStringLiteral("pages")).toObject();
    // Optional parts are checked against the same running versions.
    for (QJsonObject *part : {&m.translations, &m.categories, &m.stylesheet, &m.placement, &m.pages}) {
        if (!part->isEmpty()) {
            const QString reason = checkVersions(part->value(QStringLiteral("validated")).toObject(), running);
            part->insert(QStringLiteral("active"), reason.isEmpty());
            if (!reason.isEmpty()) {
                qCInfo(ROSKIN).noquote() << "optional part inactive:" << reason;
            }
        }
    }
    return m;
}

QString partPath(const QJsonObject &part, const char *key)
{
    if (!part.value(QStringLiteral("active")).toBool()) {
        return {};
    }
    const QString path = manifest().baseDir + QLatin1Char('/') + part.value(QLatin1String(key)).toString();
    return QFileInfo::exists(path) ? path : QString();
}

/*
 * Redirects stock qrc URLs of overridden directories into a mirror. The mirror
 * holds the stock files of that directory, copied from the running KDE build,
 * with the Ro files on top. Sibling QML files therefore always match the
 * installed upstream version.
 *
 * Mirrors live under $XDG_CACHE_HOME/ro-systemsettings-skin/, one directory per
 * content hash. The same content keeps the same path and file times across
 * runs, so Qt's QML disk cache compiles each file once instead of on every
 * start (a fresh temporary path per process defeated it and made every page
 * compile its controls again). New stock or Ro content gets a new directory.
 */
class Interceptor : public QQmlAbstractUrlInterceptor
{
public:
    Interceptor()
    {
        for (const Group &group : std::as_const(manifest().groups)) {
            if (!group.active || !group.intercept) {
                continue;
            }
            for (auto it = group.files.begin(); it != group.files.end(); ++it) {
                const QString dir = QFileInfo(it.key()).path();
                m_overrides[dir].insert(QFileInfo(it.key()).fileName(), it.value());
                m_groupOfDir.insert(dir, group.id);
            }
        }
    }

    QUrl intercept(const QUrl &url, DataType type) override
    {
        // qmldir files are never redirected: module and plugin registration stay stock.
        if (url.scheme() != QLatin1String("qrc") || (type != QmlFile && type != JavaScriptFile)) {
            return url;
        }
        const QString path = QDir::cleanPath(url.path());
        const QString dir = QFileInfo(path).path();
        if (!m_overrides.contains(dir)) {
            return url;
        }
        const Mirror &mirror = mirrorFor(dir);
        const QString name = QFileInfo(path).fileName();
        if (mirror.path.isEmpty() || !mirror.files.contains(name)) {
            return url;
        }
        return QUrl::fromLocalFile(mirror.path + QLatin1Char('/') + name);
    }

private:
    struct Mirror {
        QString path; // empty: use the stock screen
        QSet<QString> files; // top-level file names present in the mirror
    };

    // relative path -> content
    using Content = QList<std::pair<QString, QByteArray>>;

    const Mirror &mirrorFor(const QString &dir)
    {
        if (const auto it = m_mirrors.constFind(dir); it != m_mirrors.constEnd()) {
            return it.value();
        }
        Mirror mirror;
        Content content;
        if (readStock(dir, content) && readRo(dir, content)) {
            mirror.path = writeMirror(dir, content);
            for (const auto &[relative, data] : std::as_const(content)) {
                if (!relative.contains(QLatin1Char('/'))) {
                    mirror.files.insert(relative);
                }
            }
        }
        if (mirror.path.isEmpty()) {
            qCWarning(ROSKIN) << "Cannot prepare" << dir << "- group" << m_groupOfDir.value(dir) << "falls back to the stock screen";
        }
        return m_mirrors.insert(dir, mirror).value();
    }

    // Stock files of the directory (and its subdirectories) from the running build.
    static bool readStock(const QString &dir, Content &content)
    {
        const QString source = QLatin1Char(':') + dir;
        if (!QFileInfo(source).isDir()) {
            return true; // directory only exists in Ro (new screen)
        }
        QDirIterator it(source, QDir::Files, QDirIterator::Subdirectories);
        while (it.hasNext()) {
            const QString file = it.next();
            if (it.fileName() == QLatin1String("qmldir")) {
                continue; // keep the mirror a plain directory import
            }
            QFile in(file);
            if (!in.open(QIODevice::ReadOnly)) {
                return false;
            }
            const QByteArray data = in.readAll();
            // A QML module built without its source text cannot be mirrored.
            if (data.isEmpty() && (file.endsWith(QLatin1String(".qml")) || file.endsWith(QLatin1String(".js")))) {
                return false;
            }
            content.append({file.mid(source.size() + 1), data});
        }
        return true;
    }

    bool readRo(const QString &dir, Content &content) const
    {
        const auto files = m_overrides.value(dir);
        for (auto it = files.begin(); it != files.end(); ++it) {
            QFile in(it.value());
            if (!in.open(QIODevice::ReadOnly)) {
                return false;
            }
            content.removeIf([&](const auto &entry) {
                return entry.first == it.key();
            });
            content.append({it.key(), in.readAll()});
        }
        return true;
    }

    QString writeMirror(const QString &dir, Content &content)
    {
        std::sort(content.begin(), content.end());
        QCryptographicHash hash(QCryptographicHash::Sha256);
        hash.addData(dir.toUtf8());
        for (const auto &[relative, data] : std::as_const(content)) {
            hash.addData(relative.toUtf8());
            hash.addData(QByteArray::number(data.size()));
            hash.addData(data);
        }
        const QString key = QString::fromLatin1(hash.result().toHex().left(24));

        const QString cache = QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation);
        if (!cache.isEmpty()) {
            const QString root = cache + QStringLiteral("/ro-systemsettings-skin/") + key;
            const QString target = root + dir;
            const QString complete = root + QStringLiteral("/.complete");
            m_usedKeys.insert(key);
            if (QFileInfo::exists(complete)) {
                touch(complete);
                return target;
            }
            QDir(root).removeRecursively(); // left over from an interrupted run
            // Build next to the final place and rename, so a concurrent
            // System Settings never sees a half-written mirror.
            const QString staging = root + QStringLiteral(".tmp-") + QString::number(QCoreApplication::applicationPid());
            QDir(staging).removeRecursively();
            if (writeFiles(staging + dir, content) && QFile(staging + QStringLiteral("/.complete")).open(QIODevice::WriteOnly)
                && (QDir().rename(staging, root) || QFileInfo::exists(complete))) {
                QDir(staging).removeRecursively();
                if (!m_pruned) {
                    m_pruned = true;
                    pruneOldMirrors(cache + QStringLiteral("/ro-systemsettings-skin"), m_usedKeys);
                }
                return target;
            }
            QDir(staging).removeRecursively();
            qCWarning(ROSKIN) << "Cannot write the mirror cache under" << root << "- using a temporary directory";
        }

        // No usable cache directory: a per-process mirror (compiled every run).
        if (!m_tempRoot) {
            m_tempRoot = std::make_unique<QTemporaryDir>(QDir::tempPath() + QStringLiteral("/ro-systemsettings-skin-XXXXXX"));
        }
        const QString target = m_tempRoot->path() + dir;
        return m_tempRoot->isValid() && writeFiles(target, content) ? target : QString();
    }

    static bool writeFiles(const QString &target, const Content &content)
    {
        for (const auto &[relative, data] : content) {
            const QString out = target + QLatin1Char('/') + relative;
            if (!QDir().mkpath(QFileInfo(out).path())) {
                return false;
            }
            QFile file(out);
            if (!file.open(QIODevice::WriteOnly) || file.write(data) != data.size()) {
                return false;
            }
        }
        return true;
    }

    // Marks a mirror as used (its .complete file's modification time).
    static void touch(const QString &path)
    {
        QFile file(path);
        if (file.open(QIODevice::ReadWrite)) {
            file.setFileTime(QDateTime::currentDateTime(), QFileDevice::FileModificationTime);
        }
    }

    // Mirrors of older KDE or Ro versions: removed when unused for 30 days.
    // Runs once per process, only after it wrote a new mirror (an upgrade).
    static void pruneOldMirrors(const QString &cacheRoot, const QSet<QString> &keep)
    {
        const QDateTime limit = QDateTime::currentDateTime().addDays(-30);
        const QFileInfoList entries = QDir(cacheRoot).entryInfoList(QDir::Dirs | QDir::NoDotAndDotDot);
        for (const QFileInfo &entry : entries) {
            if (keep.contains(entry.fileName())) {
                continue;
            }
            const QFileInfo complete(entry.filePath() + QStringLiteral("/.complete"));
            const QDateTime used = complete.exists() ? complete.lastModified() : entry.lastModified();
            if (used.isValid() && used < limit) {
                QDir(entry.filePath()).removeRecursively();
            }
        }
    }

    QHash<QString, QHash<QString, QString>> m_overrides; // dir -> file name -> Ro file
    QHash<QString, QString> m_groupOfDir;
    QHash<QString, Mirror> m_mirrors;
    QSet<QString> m_usedKeys;
    bool m_pruned = false;
    std::unique_ptr<QTemporaryDir> m_tempRoot;
};

/*
 * The only URL interceptor on the engine. It applies the Ro overrides and Qt's
 * file selectors ("+dark/File.qml") and remembers the answers.
 *
 * KQuickConfigModule adds a QQmlFileSelector to the shared engine for every
 * page, and QML asks the interceptors each time it looks up a type, also from
 * running JavaScript. Every selector then checks the same set of paths again;
 * with a few pages kept this took a sixth of the time to open a page.
 * dropPageSelectors() removes them, this class does their work once per file.
 */
class CachingInterceptor : public QQmlAbstractUrlInterceptor
{
public:
    QUrl intercept(const QUrl &url, DataType type) override
    {
        // Same rule as Qt's file selector: qmldir files stay as they are.
        if (type == QmldirFile) {
            return url;
        }
        // Called from the GUI thread and from the QML type loader's thread.
        const QMutexLocker lock(&m_mutex);
        if (type == UrlString) {
            return m_selector.select(url); // images and other data: may change
        }
        const auto key = std::pair(url, int(type));
        if (const auto it = m_known.constFind(key); it != m_known.constEnd()) {
            return it.value();
        }
        const QUrl result = m_selector.select(m_overrides.intercept(url, type));
        m_known.insert(key, result);
        return result;
    }

private:
    QMutex m_mutex;
    Interceptor m_overrides;
    QFileSelector m_selector;
    QHash<std::pair<QUrl, int>, QUrl> m_known;
};
}

namespace RoSkin
{
void init(const QString &plasmaVersion)
{
    const QJsonObject &part = manifest(plasmaVersion).translations;
    const QString dir = partPath(part, "dir");
    if (dir.isEmpty()) {
        return;
    }
    const QJsonArray domains = part.value(QStringLiteral("domains")).toArray();
    for (const QJsonValue &domain : domains) {
        KLocalizedString::addDomainLocaleDir(domain.toString().toUtf8(), dir);
    }
}

void install(QQmlEngine *engine)
{
    const Manifest &m = manifest();
    if (!m.loaded || !engine) {
        return;
    }
    static auto *const interceptor = new CachingInterceptor; // lives for the process, like the engine
    engine->addUrlInterceptor(interceptor);
    for (const Group &group : m.groups) {
        if (group.active) {
            for (const QString &path : group.importPaths) {
                engine->addImportPath(path);
            }
        }
    }
    const QString qss = partPath(m.stylesheet, "file");
    if (!qss.isEmpty()) {
        if (QFile file(qss); file.open(QIODevice::ReadOnly)) {
            qApp->setStyleSheet(QString::fromUtf8(file.readAll()));
            static auto *const refresh = new PaletteRefresh(qApp);
            Q_UNUSED(refresh)
        }
    }
}

void dropPageSelectors(QQmlEngine *engine)
{
    if (!manifest().loaded) {
        return;
    }
    const auto interceptors = engine->urlInterceptors();
    for (QQmlAbstractUrlInterceptor *interceptor : interceptors) {
        // How QQmlFileSelector::get() recognises its own interceptors.
        const QUrl answer = interceptor->intercept(QUrl(QStringLiteral(":")), QQmlAbstractUrlInterceptor::UrlString);
        if (answer == QUrl(QStringLiteral("type:fileselector"))) {
            engine->removeUrlInterceptor(interceptor); // its page still owns it
        }
    }
}

StyleHold::StyleHold(const QString &pluginId)
{
    const QJsonArray modules = manifest().stylesheet.value(QStringLiteral("holdFor")).toArray();
    if (modules.contains(pluginId) && !qApp->styleSheet().isEmpty()) {
        m_sheet = qApp->styleSheet();
        qApp->setStyleSheet({});
    }
}

StyleHold::~StyleHold()
{
    if (!m_sheet.isEmpty()) {
        qApp->setStyleSheet(m_sheet);
    }
}

namespace
{
QObject *qmlRoot(KCModule *module)
{
    const auto *view = module->widget()->findChild<QQuickWidget *>();
    return view ? view->rootObject() : nullptr;
}
}

void returnToPage(KCModule *module)
{
    const QObject *root = qmlRoot(module);
    auto *page = root ? qobject_cast<KAbstractConfigModule *>(root->property("kcm").value<QObject *>()) : nullptr;
    if (page) {
        page->load();
    } else {
        module->load();
    }
}

int keptPages(KCModule *module)
{
    const QJsonObject &part = manifest().pages;
    if (!part.value(QStringLiteral("active")).toBool()
        // Widget pages (kcm_networkmanagement) may bring their own QML engine. Qt's
        // composite types are shared by the whole process: while such an engine
        // lives, pages loaded later fail with "Cannot assign object of type ...".
        || !module->inherits("KCModuleQml")
        || part.value(QStringLiteral("except")).toArray().contains(module->metaData().pluginId())) {
        return 0;
    }
    if (const QObject *root = qmlRoot(module)) {
        const auto *stack = root->property("pageStack").value<QObject *>();
        if (stack && stack->property("depth").toInt() > 1) {
            return 0;
        }
    }
    return part.value(QStringLiteral("keep")).toInt();
}

QList<KPluginMetaData> placeModules(QList<KPluginMetaData> modules)
{
    const QJsonObject &part = manifest().placement;
    if (!part.value(QStringLiteral("active")).toBool()) {
        return modules;
    }
    const QJsonObject places = part.value(QStringLiteral("modules")).toObject();
    for (KPluginMetaData &module : modules) {
        const QJsonObject place = places.value(module.pluginId()).toObject();
        if (place.isEmpty()) {
            continue;
        }
        QJsonObject raw = module.rawData();
        if (place.contains(QStringLiteral("parent"))) {
            raw.insert(QStringLiteral("X-KDE-System-Settings-Parent-Category"), place.value(QStringLiteral("parent")).toString());
            raw.remove(QStringLiteral("X-KDE-System-Settings-Parent-Category-V2"));
        }
        if (place.contains(QStringLiteral("weight"))) {
            raw.insert(QStringLiteral("X-KDE-Weight"), place.value(QStringLiteral("weight")).toInt());
        }
        // Hook 2: a Ro icon, so that no two neighbouring pages share one.
        if (place.contains(QStringLiteral("icon"))) {
            QJsonObject plugin = raw.value(QStringLiteral("KPlugin")).toObject();
            plugin.insert(QStringLiteral("Icon"), place.value(QStringLiteral("icon")).toString());
            raw.insert(QStringLiteral("KPlugin"), plugin);
        }
        // Keep the plugin file so the module still loads from the same place.
        module = KPluginMetaData(raw, module.fileName());
    }
    return modules;
}

QStringList categoryDirs()
{
    const QString dir = partPath(manifest().categories, "dir");
    return dir.isEmpty() ? QStringList() : QStringList{dir};
}
}
