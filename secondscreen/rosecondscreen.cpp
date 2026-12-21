/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

// KDED module: Plasma gives a newly connected screen no panel and the theme's
// default wallpaper. On a Ro desktop such a screen gets the Ro panel and the
// wallpaper of the main screen, through Plasma's scripting interface. Every
// screen is set up once; a panel removed by the user does not come back.

#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QGuiApplication>
#include <QHash>
#include <QScreen>
#include <QStringList>
#include <QTimer>

#include <KConfigGroup>
#include <KDEDModule>
#include <KPluginFactory>
#include <KSharedConfig>

using namespace Qt::StringLiterals;

// %1: positions ("x,y") of the screens that were not set up yet. Prints the
// number of desktops, then the positions it dealt with. A wallpaper or panel that is already there is kept.
static const QString s_setUp = uR"(
var wanted = [%1];
var keys = {
    "org.kde.image": ["Image", "FillMode", "Color", "Blur", "FollowAccent", "TintSource", "TintColor", "TintStrength", "TintBalance"],
    "org.kde.slideshow": ["SlidePaths", "SlideInterval", "SlideshowMode", "FillMode", "Color", "Blur"],
    "org.kde.color": ["Color"],
    "org.ro.scenes": ["Scene"]
};
function position(screen) {
    var rect = screenGeometry(screen);
    return rect.x + "," + rect.y;
}
function copyWallpaper(from, to) {
    to.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    if (to.wallpaperPlugin !== "org.kde.image" || String(to.readConfig("Image", "")) !== "") {
        return;
    }
    var plugin = from.wallpaperPlugin;
    if (!keys[plugin]) {
        return;
    }
    to.wallpaperPlugin = plugin;
    from.currentConfigGroup = ["Wallpaper", plugin, "General"];
    to.currentConfigGroup = ["Wallpaper", plugin, "General"];
    keys[plugin].forEach(function (key) {
        var value = String(from.readConfig(key, ""));
        if (value !== "") {
            // The running wallpaper gets the value as written: "true" as text would not switch an option on.
            to.writeConfig(key, value === "true" ? true : value === "false" ? false : value);
        }
    });
    to.reloadConfig();
}
var done = [];
var all = desktops().filter(function (desktop) { return desktop.screen >= 0; });
var main = all.filter(function (desktop) { return desktop.screen === 0; })[0];
if (main) {
    all.forEach(function (desktop) {
        if (desktop.screen === 0 || wanted.indexOf(position(desktop.screen)) < 0) {
            return;
        }
        copyWallpaper(main, desktop);
        if (!panels().some(function (panel) { return panel.screen === desktop.screen; })) {
            var before = panels().map(function (panel) { return panel.id; });
            loadTemplate("org.ro.desktop");
            panels().forEach(function (panel) {
                if (before.indexOf(panel.id) < 0) {
                    panel.screen = desktop.screen;
                }
            });
        }
        done.push(position(desktop.screen));
    });
}
print([all.length].concat(done).join(";"));
)"_s;

class RoSecondScreen : public KDEDModule
{
    Q_OBJECT

public:
    RoSecondScreen(QObject *parent, const QList<QVariant> &)
        : KDEDModule(parent)
        , m_state(KSharedConfig::openStateConfig(u"ro-second-screenstaterc"_s))
    {
        // Long enough for the shell to create the desktop of the new screen.
        m_debounce.setSingleShot(true);
        m_debounce.setInterval(3000);
        connect(&m_debounce, &QTimer::timeout, this, &RoSecondScreen::setUp);

        const auto watch = [this](QScreen *screen) {
            // Mirrored screens only become screens of their own when they move.
            connect(screen, &QScreen::geometryChanged, this, &RoSecondScreen::schedule);
            schedule();
        };
        connect(qGuiApp, &QGuiApplication::screenAdded, this, watch);
        const QList<QScreen *> screens = QGuiApplication::screens();
        for (QScreen *screen : screens) {
            watch(screen);
        }
    }

private:
    void schedule()
    {
        m_retries = 5;
        m_debounce.start();
    }

    void retry()
    {
        if (m_retries > 0) {
            --m_retries;
            m_debounce.start();
        }
    }

    static QString identity(const QScreen *screen)
    {
        return QStringList{screen->name(), screen->manufacturer(), screen->model(), screen->serialNumber()}.join(u'|');
    }

    static QString position(const QScreen *screen)
    {
        return u"%1,%2"_s.arg(screen->geometry().x()).arg(screen->geometry().y());
    }

    static bool roDesktop()
    {
        const KSharedConfig::Ptr globals = KSharedConfig::openConfig(u"kdeglobals"_s);
        globals->reparseConfiguration();
        return globals->group(u"KDE"_s).readEntry("LookAndFeelPackage", QString()).startsWith(u"org.ro."_s);
    }

    void setUp()
    {
        const QList<QScreen *> screens = QGuiApplication::screens();
        if (screens.size() < 2 || !roDesktop()) {
            return;
        }
        const QStringList known = m_state->group(u"Screens"_s).readEntry("Done", QStringList());
        QHash<QString, QString> pending; // position -> identity
        QStringList wanted;
        for (const QScreen *screen : screens) {
            if (!known.contains(identity(screen))) {
                pending.insert(position(screen), identity(screen));
                wanted.append(u'"' + position(screen) + u'"');
            }
        }
        if (pending.isEmpty()) {
            return;
        }

        QDBusMessage message =
            QDBusMessage::createMethodCall(u"org.kde.plasmashell"_s, u"/PlasmaShell"_s, u"org.kde.PlasmaShell"_s, u"evaluateScript"_s);
        message.setAutoStartService(false);
        message << s_setUp.arg(wanted.join(u','));
        auto *watcher = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(message), this);
        connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, pending, count = screens.size()](QDBusPendingCallWatcher *call) {
            call->deleteLater();
            const QDBusPendingReply<QString> reply = *call;
            QStringList done = reply.isError() ? QStringList() : reply.value().trimmed().split(u';', Qt::SkipEmptyParts);
            const qsizetype ready = done.isEmpty() ? 0 : done.takeFirst().toInt();
            if (ready < count) {
                // The shell is still starting, or the desktop of a screen is not there yet.
                retry();
            }
            if (done.isEmpty()) {
                return;
            }
            KConfigGroup group = m_state->group(u"Screens"_s);
            QStringList known = group.readEntry("Done", QStringList());
            for (const QString &place : done) {
                const QString id = pending.value(place);
                if (!id.isEmpty() && !known.contains(id)) {
                    known.append(id);
                }
            }
            group.writeEntry("Done", known);
            m_state->sync();
        });
    }

    KSharedConfig::Ptr m_state;
    QTimer m_debounce;
    int m_retries = 0;
};

K_PLUGIN_CLASS_WITH_JSON(RoSecondScreen, "ro_second_screen.json")

#include "rosecondscreen.moc"
