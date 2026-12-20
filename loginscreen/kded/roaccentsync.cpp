/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

// KDED module: copies the user's accent colour to the login screen when it
// changes (GitHub #42). The last user to change the accent wins.

#include "roaccentkeys.h"

#include <QDBusConnection>
#include <QTimer>

#include <KAuth/Action>
#include <KAuth/ExecuteJob>
#include <KConfigGroup>
#include <KConfigWatcher>
#include <KDEDModule>
#include <KPluginFactory>
#include <KSharedConfig>

using namespace Qt::StringLiterals;

class RoAccentSync : public KDEDModule
{
    Q_OBJECT

public:
    RoAccentSync(QObject *parent, const QList<QVariant> &)
        : KDEDModule(parent)
        , m_watcher(KConfigWatcher::create(KSharedConfig::openConfig(u"kdeglobals"_s)))
    {
        m_debounce.setSingleShot(true);
        m_debounce.setInterval(1500);
        connect(&m_debounce, &QTimer::timeout, this, &RoAccentSync::sync);

        connect(m_watcher.data(), &KConfigWatcher::configChanged, this, [this](const KConfigGroup &group) {
            if (group.name().startsWith(u"Colors:"_s) || group.name() == u"General"_s) {
                m_debounce.start();
            }
        });
        // Colour scheme changes are announced on KGlobalSettings as well.
        QDBusConnection::sessionBus().connect(QString(), u"/KGlobalSettings"_s, u"org.kde.KGlobalSettings"_s, u"notifyChange"_s,
                                              this, SLOT(globalSettingsChanged(int, int)));

        // A change made while logged out (or before the first login) is caught up once.
        QTimer::singleShot(10000, this, &RoAccentSync::sync);
    }

private Q_SLOTS:
    void globalSettingsChanged(int type, int)
    {
        // 0 = PaletteChanged
        if (type == 0) {
            m_debounce.start();
        }
    }

    void sync()
    {
        if (m_running || !RoAccentKeys::followAccentEnabled()) {
            return;
        }
        const RoAccentKeys::ColorMap colours = RoAccentKeys::currentUserColors();
        if (colours.isEmpty()) {
            return;
        }
        const QString digest = RoAccentKeys::digest(colours);
        KConfigGroup state = KSharedConfig::openStateConfig()->group(u"RoLoginAccent"_s);
        if (state.readEntry("LastSynced", QString()) == digest) {
            return;
        }

        KAuth::Action action(QString::fromLatin1(RoAccentKeys::SyncAction));
        action.setHelperId(QString::fromLatin1(RoAccentKeys::HelperId));
        action.addArgument(u"colors"_s, colours);
        KAuth::ExecuteJob *job = action.execute();
        m_running = true;
        connect(job, &KJob::result, this, [this, digest](KJob *job) {
            m_running = false;
            if (job->error()) {
                qWarning("ro_login_accent: %s", qPrintable(job->errorString()));
                return;
            }
            KConfigGroup state = KSharedConfig::openStateConfig()->group(u"RoLoginAccent"_s);
            state.writeEntry("LastSynced", digest);
            state.sync();
        });
        job->start();
    }

private:
    KConfigWatcher::Ptr m_watcher;
    QTimer m_debounce;
    bool m_running = false;
};

K_PLUGIN_CLASS_WITH_JSON(RoAccentSync, "ro_login_accent.json")

#include "roaccentsync.moc"
