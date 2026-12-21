/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

// KDED module: redraws the desktop's folder previews when the accent colour
// changes (Ro-Theme #97). A folder with files in it shows a preview image with
// the folder icon painted into it. Folder View keeps that image in memory and
// only drops it when its "previews" option is switched, so the option is
// switched off and on again through Plasma's scripting interface.

#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QTimer>

#include <KConfigGroup>
#include <KConfigWatcher>
#include <KDEDModule>
#include <KPluginFactory>
#include <KSharedConfig>

using namespace Qt::StringLiterals;

// Folder View as the desktop itself and as a widget on it. Views whose previews
// are off are left alone; the ids of the others are printed for the second step.
static const QString s_hidePreviews = uR"(
var ids = [];
function hide(view) {
    view.currentConfigGroup = ["General"];
    if (String(view.readConfig("previews", true)) === "false") {
        return;
    }
    view.writeConfig("previews", false);
    ids.push(view.id);
}
desktops().forEach(function (desktop) {
    if (desktop.type === "org.kde.plasma.folder") {
        hide(desktop);
    }
    desktop.widgets("org.kde.plasma.folder").forEach(hide);
});
print(ids.join(","));
)"_s;

static const QString s_showPreviews = uR"(
var ids = [%1];
function show(view) {
    if (ids.indexOf(Number(view.id)) < 0) {
        return;
    }
    view.currentConfigGroup = ["General"];
    view.writeConfig("previews", true);
}
desktops().forEach(function (desktop) {
    show(desktop);
    desktop.widgets("org.kde.plasma.folder").forEach(show);
});
)"_s;

class RoFolderAccent : public KDEDModule
{
    Q_OBJECT

public:
    RoFolderAccent(QObject *parent, const QList<QVariant> &)
        : KDEDModule(parent)
        , m_config(KSharedConfig::openConfig(u"kdeglobals"_s))
        , m_watcher(KConfigWatcher::create(m_config))
        , m_lastColours(colours())
    {
        // Long enough for the shell to load the new colours first.
        m_debounce.setSingleShot(true);
        m_debounce.setInterval(1500);
        connect(&m_debounce, &QTimer::timeout, this, &RoFolderAccent::refresh);

        connect(m_watcher.data(), &KConfigWatcher::configChanged, this, [this](const KConfigGroup &group) {
            if (group.name().startsWith(u"Colors:"_s) || group.name() == u"General"_s) {
                m_debounce.start();
            }
        });
        // Colour scheme changes are announced on KGlobalSettings as well.
        QDBusConnection::sessionBus().connect(QString(), u"/KGlobalSettings"_s, u"org.kde.KGlobalSettings"_s, u"notifyChange"_s,
                                              this, SLOT(globalSettingsChanged(int, int)));
    }

private Q_SLOTS:
    void globalSettingsChanged(int type, int)
    {
        // 0 = PaletteChanged
        if (type == 0) {
            m_debounce.start();
        }
    }

    void refresh()
    {
        if (m_running) {
            m_debounce.start();
            return;
        }
        m_config->reparseConfiguration();
        const QString now = colours();
        if (now == m_lastColours) {
            return;
        }
        m_lastColours = now;

        m_running = true;
        auto *watcher = new QDBusPendingCallWatcher(evaluate(s_hidePreviews), this);
        connect(watcher, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher *call) {
            call->deleteLater();
            const QDBusPendingReply<QString> reply = *call;
            if (reply.isError()) {
                // No Plasma shell, or its scripting is locked down: nothing was changed.
                m_running = false;
                return;
            }
            const QString ids = reply.value().trimmed();
            if (ids.isEmpty()) {
                m_running = false;
                return;
            }
            // Folder View has to see the option switched off before it is back on.
            QTimer::singleShot(300, this, [this, ids]() {
                evaluate(s_showPreviews.arg(ids));
                m_running = false;
            });
        });
    }

private:
    QString colours() const
    {
        const KConfigGroup selection = m_config->group(u"Colors:Selection"_s);
        return m_config->group(u"General"_s).readEntry("AccentColor", QString()) + u'|' + selection.readEntry("BackgroundNormal", QString());
    }

    static QDBusPendingCall evaluate(const QString &script)
    {
        QDBusMessage message =
            QDBusMessage::createMethodCall(u"org.kde.plasmashell"_s, u"/PlasmaShell"_s, u"org.kde.PlasmaShell"_s, u"evaluateScript"_s);
        message.setAutoStartService(false);
        message << script;
        return QDBusConnection::sessionBus().asyncCall(message);
    }

    KSharedConfig::Ptr m_config;
    KConfigWatcher::Ptr m_watcher;
    QTimer m_debounce;
    QString m_lastColours;
    bool m_running = false;
};

K_PLUGIN_CLASS_WITH_JSON(RoFolderAccent, "ro_folder_accent.json")

#include "rofolderaccent.moc"
