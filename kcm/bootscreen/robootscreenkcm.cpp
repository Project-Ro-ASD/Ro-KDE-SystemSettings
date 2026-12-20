/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

#include "robootscreenkcm.h"

#include "robootscreen.h"

#include <QDir>
#include <QFile>
#include <QImageReader>
#include <QStandardPaths>

#include <KAuth/Action>
#include <KAuth/ActionReply>
#include <KAuth/ExecuteJob>
#include <KConfig>
#include <KConfigGroup>
#include <KLocalizedString>
#include <KPluginFactory>
#include <KSharedConfig>

using namespace Qt::StringLiterals;

K_PLUGIN_CLASS_WITH_JSON(RoBootScreenKcm, "kcm_ro_bootscreen.json")

namespace
{
QString accentString(const QColor &color)
{
    return u"%1,%2,%3"_s.arg(color.red()).arg(color.green()).arg(color.blue());
}

// Decodes an image the user picked, with a memory limit (unprivileged, in the page).
QImage readImage(const QString &path)
{
    QImageReader reader(path);
    reader.setAutoTransform(true);
    reader.setAllocationLimit(256); // MB
    return reader.read();
}
}

RoBootScreenKcm::RoBootScreenKcm(QObject *parent, const KPluginMetaData &data)
    : KQuickConfigModule(parent, data)
{
    setButtons(Help | Apply | Default);
    setAuthActionName(QString::fromLatin1(RoBootScreen::ApplyAction));
}

QString RoBootScreenKcm::mode() const
{
    return m_mode;
}

void RoBootScreenKcm::setMode(const QString &mode)
{
    if (mode != u"ro"_s && mode != u"accent"_s && mode != u"custom"_s) {
        return;
    }
    if (mode == m_mode) {
        return;
    }
    m_mode = mode;
    m_dirty = true;
    Q_EMIT changed();
    updatePreview();
    updateState();
}

QUrl RoBootScreenKcm::customImage() const
{
    return m_customImage;
}

void RoBootScreenKcm::setCustomImage(const QUrl &url)
{
    if (url == m_customImage) {
        return;
    }
    m_customImage = url;
    m_mode = u"custom"_s;
    m_dirty = true;
    Q_EMIT changed();
    updatePreview();
    updateState();
}

QUrl RoBootScreenKcm::preview() const
{
    return m_preview;
}

bool RoBootScreenKcm::hasCustomImage() const
{
    return !m_customImage.isEmpty() || (m_savedMode == u"custom"_s && QFile::exists(QString::fromLatin1(RoBootScreen::StateBackground)));
}

QSize RoBootScreenKcm::screenSize() const
{
    return RoBootScreen::gfxMode();
}

bool RoBootScreenKcm::themeEnabled() const
{
    return RoBootScreen::themeEnabled();
}

bool RoBootScreenKcm::accentOutdated() const
{
    return m_savedMode == u"accent"_s && m_mode == u"accent"_s && !m_dirty && m_savedAccent != accentString(currentAccent());
}

QString RoBootScreenKcm::errorText() const
{
    return m_errorText;
}

bool RoBootScreenKcm::notAuthorized() const
{
    return m_notAuthorized;
}

void RoBootScreenKcm::reapply()
{
    m_dirty = true;
    Q_EMIT changed();
    updatePreview();
    updateState();
}

QColor RoBootScreenKcm::currentAccent() const
{
    // The accent as Plasma applies it to the colour scheme.
    KSharedConfigPtr globals = KSharedConfig::openConfig(u"kdeglobals"_s);
    globals->reparseConfiguration();
    const QColor accent = globals->group(u"Colors:View"_s).readEntry("DecorationFocus", QColor());
    return accent.isValid() ? accent : QColor(0x3d, 0xae, 0xe9);
}

QImage RoBootScreenKcm::render() const
{
    const QSize size = RoBootScreen::gfxMode();
    if (m_mode == u"custom"_s) {
        QImage source;
        if (m_customImage.isLocalFile()) {
            source = readImage(m_customImage.toLocalFile());
        } else if (m_customImage.isEmpty() && m_savedMode == u"custom"_s) {
            source = readImage(QString::fromLatin1(RoBootScreen::StateBackground));
        }
        return RoBootScreen::cover(source, size);
    }
    const QImage packaged = readImage(QString::fromLatin1(RoBootScreen::PackagedBackground));
    if (m_mode == u"accent"_s) {
        return RoBootScreen::tinted(RoBootScreen::cover(packaged, size), currentAccent());
    }
    return RoBootScreen::cover(packaged, size);
}

void RoBootScreenKcm::updatePreview()
{
    m_rendered = render();
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::CacheLocation) + u"/ro-boot-screen"_s;
    QDir().mkpath(dir);
    // A new name each time so the QML Image does not show its cached copy.
    for (const QString &old : QDir(dir).entryList({u"preview-*.jpg"_s}, QDir::Files)) {
        QFile::remove(dir + u'/' + old);
    }
    if (m_rendered.isNull()) {
        m_preview = QUrl();
    } else {
        const QString path = u"%1/preview-%2.jpg"_s.arg(dir).arg(++m_previewSerial);
        m_rendered.scaledToWidth(960, Qt::SmoothTransformation).save(path, "jpeg", 85);
        m_preview = QUrl::fromLocalFile(path);
    }
    Q_EMIT previewChanged();
}

void RoBootScreenKcm::load()
{
    const KConfig record(QString::fromLatin1(RoBootScreen::RecordFile), KConfig::SimpleConfig);
    const KConfigGroup grub = record.group(u"Grub"_s);
    m_savedMode = grub.readEntry("Background", u"ro"_s);
    if (m_savedMode != u"accent"_s && m_savedMode != u"custom"_s) {
        m_savedMode = u"ro"_s;
    }
    m_savedAccent = grub.readEntry("AccentColor", QString());
    m_mode = m_savedMode;
    m_customImage = QUrl();
    m_dirty = false;
    m_notAuthorized = false;
    setErrorText(QString());
    Q_EMIT errorTextChanged();
    Q_EMIT changed();
    updatePreview();
    updateState();
}

void RoBootScreenKcm::defaults()
{
    setMode(u"ro"_s);
}

void RoBootScreenKcm::save()
{
    if (!m_dirty || !RoBootScreen::themeEnabled()) {
        return;
    }
    if (m_mode == u"custom"_s && m_customImage.isEmpty() && m_savedMode != u"custom"_s) {
        setErrorText(i18ndc("kcm_ro_bootscreen", "@info:status", "Choose an image first."));
        setNeedsSave(true);
        return;
    }

    KAuth::Action action(QString::fromLatin1(RoBootScreen::ApplyAction));
    action.setHelperId(QString::fromLatin1(RoBootScreen::HelperId));
    action.addArgument(u"mode"_s, m_mode);
    const QString accent = accentString(currentAccent());
    if (m_mode == u"accent"_s) {
        action.addArgument(u"accent"_s, accent);
    }
    if (m_mode != u"ro"_s) {
        const QByteArray jpeg = RoBootScreen::encodeJpeg(m_rendered);
        if (!RoBootScreen::looksLikeJpeg(jpeg)) {
            setErrorText(i18ndc("kcm_ro_bootscreen", "@info:status", "The image could not be prepared for the boot screen."));
            setNeedsSave(true);
            return;
        }
        action.addArgument(u"image"_s, jpeg);
    }

    const QString mode = m_mode;
    KAuth::ExecuteJob *job = action.execute();
    connect(job, &KJob::result, this, [this, mode, accent](KJob *job) {
        if (job->error()) {
            // Closing the password dialog is the user's choice, not an error: a quiet
            // notice, the change stays and Apply can be pressed again.
            if (job->error() == KAuth::ActionReply::UserCancelledError || job->error() == KAuth::ActionReply::AuthorizationDeniedError) {
                m_notAuthorized = true;
                setErrorText(QString());
                Q_EMIT errorTextChanged();
            } else {
                m_notAuthorized = false;
                setErrorText(job->errorString().isEmpty() ? i18ndc("kcm_ro_bootscreen", "@info:status", "The boot screen background could not be changed.") : job->errorString());
            }
            setNeedsSave(true);
            return;
        }
        m_notAuthorized = false;
        setErrorText(QString());
        Q_EMIT errorTextChanged();
        m_savedMode = mode;
        m_savedAccent = mode == u"accent"_s ? accent : QString();
        m_customImage = QUrl();
        m_dirty = false;
        Q_EMIT changed();
        updateState();
    });
    job->start();
}

void RoBootScreenKcm::updateState()
{
    if (!RoBootScreen::themeEnabled()) {
        // Nothing to apply while the Ro GRUB theme is off: no password prompt.
        setNeedsSave(false);
        setRepresentsDefaults(true);
        return;
    }
    const bool accentChanged = m_mode == u"accent"_s && m_savedAccent != accentString(currentAccent());
    setNeedsSave(m_dirty && (m_mode != m_savedMode || !m_customImage.isEmpty() || accentChanged));
    setRepresentsDefaults(m_mode == u"ro"_s);
}

void RoBootScreenKcm::setErrorText(const QString &text)
{
    if (m_errorText == text) {
        return;
    }
    m_errorText = text;
    Q_EMIT errorTextChanged();
}

#include "robootscreenkcm.moc"
