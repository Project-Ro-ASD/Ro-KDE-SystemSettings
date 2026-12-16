/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "roskin.h"

#include <QApplication>
#include <QDir>
#include <QDirIterator>
#include <QEvent>
#include <QFile>
#include <QFileInfo>
#include <QHash>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLoggingCategory>
#include <QQmlAbstractUrlInterceptor>
#include <QQmlEngine>
#include <QSet>
#include <QTemporaryDir>
#include <QTimer>
#include <QUrl>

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
    // Optional parts are checked against the same running versions.
    for (QJsonObject *part : {&m.translations, &m.categories, &m.stylesheet, &m.placement}) {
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
 * Redirects stock qrc URLs of overridden directories into a per-process
 * mirror. The mirror holds the stock files of that directory, copied from the
 * running KDE build, with the Ro files on top. Sibling QML files therefore
 * always match the installed upstream version.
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

    bool hasOverrides() const
    {
        return !m_overrides.isEmpty();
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
        const QString mirror = mirrorFor(dir);
        if (mirror.isEmpty()) {
            return url;
        }
        const QString local = mirror + QLatin1Char('/') + QFileInfo(path).fileName();
        return QFileInfo::exists(local) ? QUrl::fromLocalFile(local) : url;
    }

private:
    QString mirrorFor(const QString &dir)
    {
        if (const auto it = m_mirrors.constFind(dir); it != m_mirrors.constEnd()) {
            return it.value();
        }
        QString result;
        if (!m_root) {
            m_root = std::make_unique<QTemporaryDir>(QDir::tempPath() + QStringLiteral("/ro-systemsettings-skin-XXXXXX"));
        }
        const QString target = m_root->path() + dir;
        if (m_root->isValid() && QDir().mkpath(target) && copyStock(dir, target) && copyRo(dir, target)) {
            result = target;
        } else {
            qCWarning(ROSKIN) << "Cannot prepare" << dir << "- group" << m_groupOfDir.value(dir) << "falls back to the stock screen";
        }
        m_mirrors.insert(dir, result);
        return result;
    }

    // Stock files of the directory (and its subdirectories) from the running build.
    static bool copyStock(const QString &dir, const QString &target)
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
            const QString out = target + file.mid(source.size());
            QDir().mkpath(QFileInfo(out).path());
            QFile in(file);
            QFile copy(out);
            if (!in.open(QIODevice::ReadOnly) || !copy.open(QIODevice::WriteOnly)) {
                return false;
            }
            const QByteArray data = in.readAll();
            // A QML module built without its source text cannot be mirrored.
            if (data.isEmpty() && (file.endsWith(QLatin1String(".qml")) || file.endsWith(QLatin1String(".js")))) {
                return false;
            }
            copy.write(data);
        }
        return true;
    }

    bool copyRo(const QString &dir, const QString &target) const
    {
        const auto files = m_overrides.value(dir);
        for (auto it = files.begin(); it != files.end(); ++it) {
            const QString out = target + QLatin1Char('/') + it.key();
            QFile::remove(out);
            if (!QFile::copy(it.value(), out)) {
                return false;
            }
        }
        return true;
    }

    QHash<QString, QHash<QString, QString>> m_overrides; // dir -> file name -> Ro file
    QHash<QString, QString> m_groupOfDir;
    QHash<QString, QString> m_mirrors;
    std::unique_ptr<QTemporaryDir> m_root;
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
    static Interceptor *interceptor = nullptr;
    if (!interceptor) {
        interceptor = new Interceptor; // lives for the process, like the engine
    }
    if (interceptor->hasOverrides()) {
        engine->addUrlInterceptor(interceptor);
    }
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
        raw.insert(QStringLiteral("X-KDE-System-Settings-Parent-Category"), place.value(QStringLiteral("parent")).toString());
        raw.remove(QStringLiteral("X-KDE-System-Settings-Parent-Category-V2"));
        if (place.contains(QStringLiteral("weight"))) {
            raw.insert(QStringLiteral("X-KDE-Weight"), place.value(QStringLiteral("weight")).toInt());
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
