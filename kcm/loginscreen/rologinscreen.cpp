/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

#include "rologinscreen.h"

#include "roaccentkeys.h"
#include "rowallpaper.h"

#include <QFile>
#include <QUrl>

#include <KAuth/Action>
#include <KAuth/ActionReply>
#include <KAuth/ExecuteJob>
#include <KConfig>
#include <KConfigGroup>
#include <KLocalizedString>
#include <KPluginFactory>

using namespace Qt::StringLiterals;

K_PLUGIN_CLASS_WITH_JSON(RoLoginScreen, "kcm_ro_loginscreen.json")

namespace
{
constexpr const char *GreeterPreview = "/usr/share/ro-plasma-login/preview/GreeterPreview.qml";
constexpr const char *GreeterQml = "/usr/share/ro-plasma-login/greeter";
}

RoLoginScreen::RoLoginScreen(QObject *parent, const KPluginMetaData &data)
    : KQuickConfigModule(parent, data)
{
    setButtons(Help | Apply | Default);
    setAuthActionName(QString::fromLatin1(RoAccentKeys::SaveAction));
}

bool RoLoginScreen::followAccent() const
{
    return m_current.followAccent;
}

void RoLoginScreen::setFollowAccent(bool value)
{
    Values values = m_current;
    values.followAccent = value;
    setValues(values);
}

bool RoLoginScreen::tintWallpaper() const
{
    return m_current.tintWallpaper;
}

void RoLoginScreen::setTintWallpaper(bool value)
{
    Values values = m_current;
    values.tintWallpaper = value;
    setValues(values);
}

bool RoLoginScreen::card() const
{
    return m_current.card;
}

void RoLoginScreen::setCard(bool value)
{
    Values values = m_current;
    values.card = value;
    setValues(values);
}

bool RoLoginScreen::greeterInstalled() const
{
    return QFile::exists(QString::fromLatin1(GreeterQml));
}

QUrl RoLoginScreen::previewSource() const
{
    const QString path = QString::fromLatin1(GreeterPreview);
    return QFile::exists(path) ? QUrl::fromLocalFile(path) : QUrl();
}

QUrl RoLoginScreen::wallpaper() const
{
    return RoWallpaper::lockScreenWallpaper();
}

QString RoLoginScreen::errorText() const
{
    return m_errorText;
}

bool RoLoginScreen::notAuthorized() const
{
    return m_notAuthorized;
}

void RoLoginScreen::load()
{
    const KConfig system(QString::fromLatin1(RoAccentKeys::SystemOptionsFile), KConfig::SimpleConfig);
    const KConfigGroup greeter = system.group(QString::fromLatin1(RoAccentKeys::GreeterGroup));
    Values values;
    values.followAccent = greeter.readEntry("FollowAccent", true);
    values.tintWallpaper = greeter.readEntry("TintWallpaper", false);
    values.card = greeter.readEntry("Card", false);
    m_saved = values;
    m_notAuthorized = false;
    setErrorText(QString());
    Q_EMIT errorTextChanged();
    setValues(values);
}

void RoLoginScreen::defaults()
{
    setValues(Values());
}

void RoLoginScreen::save()
{
    KAuth::Action action(QString::fromLatin1(RoAccentKeys::SaveAction));
    action.setHelperId(QString::fromLatin1(RoAccentKeys::HelperId));
    action.addArgument(u"followAccent"_s, m_current.followAccent);
    action.addArgument(u"tintWallpaper"_s, m_current.tintWallpaper);
    action.addArgument(u"card"_s, m_current.card);
    if (m_current.followAccent) {
        action.addArgument(u"colors"_s, RoAccentKeys::currentUserColors());
    }

    const Values saving = m_current;
    KAuth::ExecuteJob *job = action.execute();
    connect(job, &KJob::result, this, [this, saving](KJob *job) {
        if (job->error()) {
            // Closing the password dialog is the user's choice, not an error: a quiet
            // notice, the change stays and Apply can be pressed again.
            if (job->error() == KAuth::ActionReply::UserCancelledError || job->error() == KAuth::ActionReply::AuthorizationDeniedError) {
                m_notAuthorized = true;
                setErrorText(QString());
                Q_EMIT errorTextChanged();
            } else {
                m_notAuthorized = false;
                setErrorText(job->errorString().isEmpty() ? i18ndc("kcm_ro_loginscreen", "@info:status", "The login screen settings could not be saved.") : job->errorString());
            }
            setNeedsSave(true);
            return;
        }
        m_notAuthorized = false;
        setErrorText(QString());
        Q_EMIT errorTextChanged();
        m_saved = saving;
        updateState();
    });
    job->start();
}

void RoLoginScreen::setValues(const Values &values)
{
    if (values == m_current) {
        updateState();
        return;
    }
    m_current = values;
    Q_EMIT changed();
    updateState();
}

void RoLoginScreen::updateState()
{
    setNeedsSave(!(m_current == m_saved));
    setRepresentsDefaults(m_current == Values());
}

void RoLoginScreen::setErrorText(const QString &text)
{
    if (m_errorText == text) {
        return;
    }
    m_errorText = text;
    Q_EMIT errorTextChanged();
}

#include "rologinscreen.moc"
