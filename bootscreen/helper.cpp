/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

// KAuth helper for the GRUB boot screen background (GitHub #54).
//
// org.projectro.bootscreen.apply (administrator) writes only:
//   - the background of the Ro GRUB theme in /boot (bg.jpg, the file theme.txt names),
//   - the user's background kept in /var/lib/ro-boot-screen (ro-grub-theme puts it back),
//   - the choice in /etc/xdg/ro-boot-screenrc.
// It never decodes images: the page sends a baseline JPEG it made itself, the helper
// checks the JPEG markers and the size and copies the bytes. It runs no commands.

#include "robootscreen.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QRegularExpression>
#include <QSaveFile>

#include <KAuth/ActionReply>
#include <KAuth/HelperSupport>
#include <KConfig>
#include <KConfigGroup>

#include <sys/stat.h>

using namespace Qt::StringLiterals;
using KAuth::ActionReply;

namespace
{
ActionReply failure(int code, const QString &message)
{
    ActionReply reply = ActionReply::HelperErrorReply(code);
    reply.setErrorDescription(message);
    return reply;
}

// The Ro theme copied to /boot by ro-grub-theme; empty when it is not there.
QString themeDir()
{
    for (const char *dir : {RoBootScreen::ThemeDirGrub2, RoBootScreen::ThemeDirGrub}) {
        const QFileInfo info(QString::fromLatin1(dir));
        if (info.isDir() && !info.isSymLink() && QFileInfo::exists(info.absoluteFilePath() + u"/theme.txt"_s)) {
            return info.absoluteFilePath();
        }
    }
    return QString();
}

bool writeFile(const QString &path, const QByteArray &data, QFileDevice::Permissions permissions)
{
    if (QFileInfo(path).isSymLink()) {
        return false;
    }
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly)) {
        return false;
    }
    if (file.write(data) != data.size()) {
        file.cancelWriting();
        return false;
    }
    if (!file.commit()) {
        return false;
    }
    QFile::setPermissions(path, permissions);
    return true;
}
}

class RoBootScreenHelper : public QObject
{
    Q_OBJECT

public Q_SLOTS:
    ActionReply apply(const QVariantMap &args);
};

ActionReply RoBootScreenHelper::apply(const QVariantMap &args)
{
    const QString mode = args.value(u"mode"_s).toString();
    if (mode != u"ro"_s && mode != u"accent"_s && mode != u"custom"_s) {
        return failure(1, u"Unknown background"_s);
    }
    const QString accent = args.value(u"accent"_s).toString();
    static const QRegularExpression rgb(u"^\\d{1,3},\\d{1,3},\\d{1,3}$"_s);
    if (!accent.isEmpty() && !rgb.match(accent).hasMatch()) {
        return failure(1, u"Invalid accent colour"_s);
    }

    const QString dir = themeDir();
    if (dir.isEmpty()) {
        return failure(2, u"The Ro GRUB theme is not enabled (ro-grub-theme enable)."_s);
    }

    QByteArray data;
    const QString state = QString::fromLatin1(RoBootScreen::StateBackground);
    if (mode == u"ro"_s) {
        QFile packaged(QString::fromLatin1(RoBootScreen::PackagedBackground));
        if (!packaged.open(QIODevice::ReadOnly)) {
            return failure(3, u"The Ro background is missing (ro-theme)."_s);
        }
        data = packaged.readAll();
    } else {
        data = args.value(u"image"_s).toByteArray();
        if (!RoBootScreen::looksLikeJpeg(data)) {
            return failure(1, u"The background is not a JPEG image or is too large."_s);
        }
        if (!QDir().mkpath(QString::fromLatin1(RoBootScreen::StateDir))
            || !writeFile(state, data, QFileDevice::ReadOwner | QFileDevice::WriteOwner | QFileDevice::ReadGroup | QFileDevice::ReadOther)) {
            return failure(4, u"Could not write %1"_s.arg(state));
        }
    }

    const QString background = dir + u"/bg.jpg"_s;
    if (!writeFile(background, data, QFileDevice::ReadOwner | QFileDevice::WriteOwner | QFileDevice::ReadGroup | QFileDevice::ReadOther)) {
        return failure(5, u"Could not write %1; /boot may be read-only or full."_s.arg(background));
    }
    if (mode == u"ro"_s) {
        QFile::remove(state);
    }

    KConfig record(QString::fromLatin1(RoBootScreen::RecordFile), KConfig::SimpleConfig);
    KConfigGroup grub = record.group(u"Grub"_s);
    grub.writeEntry("Background", mode);
    if (mode == u"accent"_s) {
        grub.writeEntry("AccentColor", accent);
    } else {
        grub.deleteEntry("AccentColor");
    }
    if (!record.sync()) {
        return failure(6, u"Could not write %1"_s.arg(QString::fromLatin1(RoBootScreen::RecordFile)));
    }
    chmod(RoBootScreen::RecordFile, 0644);
    return ActionReply::SuccessReply();
}

KAUTH_HELPER_MAIN("org.projectro.bootscreen", RoBootScreenHelper)

#include "helper.moc"
