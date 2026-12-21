/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

// KAuth helper for the GRUB boot screen background (GitHub #54).
//
// org.projectro.bootscreen.apply (administrator) writes only:
//   - the background of the Ro GRUB theme in /boot (bg.jpg, the file theme.txt names)
//     and the fixed list of menu art PNGs (select_*, scrollbar_thumb_*, icons/*),
//   - the user's background and menu art kept in /var/lib/ro-boot-screen (ro-grub-theme puts them back),
//   - the choice in /etc/xdg/ro-boot-screenrc.
// It never decodes images: the page sends a baseline JPEG and small RGBA PNGs it made itself,
// the helper checks the markers/chunks and the size and copies the bytes. It runs no commands.

#include "robootscreen.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QList>
#include <QPair>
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
constexpr auto FilePermissions = QFileDevice::ReadOwner | QFileDevice::WriteOwner | QFileDevice::ReadGroup | QFileDevice::ReadOther;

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

// Refuses symlinks and non-directories; checks an existing directory without creating it.
bool isSafeExistingDirOrMissing(const QString &path)
{
    const QFileInfo info(path);
    if (!info.exists()) {
        return !info.isSymLink();
    }
    return info.isDir() && !info.isSymLink();
}

// Ensures path exists as a real directory (not a symlink).
bool ensureSafeDir(const QString &path)
{
    if (!isSafeExistingDirOrMissing(path)) {
        return false;
    }
    if (!QFileInfo::exists(path) && !QDir().mkpath(path)) {
        return false;
    }
    const QFileInfo info(path);
    return info.isDir() && !info.isSymLink();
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

bool removeIfRegularFile(const QString &path)
{
    const QFileInfo info(path);
    if (info.isSymLink()) {
        return false;
    }
    if (!info.exists()) {
        return true;
    }
    return info.isFile() && QFile::remove(path);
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
    // --- 1. Validate all arguments and target paths before the first write. ---
    const QString mode = args.value(u"mode"_s).toString();
    if (mode != u"ro"_s && mode != u"accent"_s && mode != u"custom"_s) {
        return failure(1, u"Unknown background"_s);
    }
    const QString accent = args.value(u"accent"_s).toString();
    // anchoredPattern: "$" alone would also accept a trailing newline.
    static const QRegularExpression rgb(QRegularExpression::anchoredPattern(u"\\d{1,3},\\d{1,3},\\d{1,3}"_s));
    if (!accent.isEmpty() && !rgb.match(accent).hasMatch()) {
        return failure(1, u"Invalid accent colour"_s);
    }

    const bool hasMenuArtArg = args.contains(u"menuArt"_s);
    if (hasMenuArtArg && mode != u"accent"_s) {
        return failure(1, u"menuArt is only accepted with accent mode."_s);
    }

    const QString dir = themeDir();
    if (dir.isEmpty()) {
        return failure(2, u"The Ro GRUB theme is not enabled (ro-grub-theme enable)."_s);
    }

    const QString stateDir = QString::fromLatin1(RoBootScreen::StateDir);
    const QString state = QString::fromLatin1(RoBootScreen::StateBackground);
    const QString stateMenuDir = QString::fromLatin1(RoBootScreen::StateMenuDir);
    const QString stateMenuIconsDir = stateMenuDir + u"/icons"_s;
    const QString bootIconsDir = dir + u"/icons"_s;

    if (!isSafeExistingDirOrMissing(stateDir) || !isSafeExistingDirOrMissing(stateMenuDir)
        || !isSafeExistingDirOrMissing(stateMenuIconsDir) || !isSafeExistingDirOrMissing(bootIconsDir)) {
        return failure(4, u"Refusing to write through a symlinked directory."_s);
    }

    QByteArray bgData;
    QList<QPair<const char *, QByteArray>> menuArtWrites;

    if (mode == u"ro"_s) {
        QFile packaged(QString::fromLatin1(RoBootScreen::PackagedBackground));
        if (!packaged.open(QIODevice::ReadOnly)) {
            return failure(3, u"The Ro background is missing (ro-theme)."_s);
        }
        bgData = packaged.readAll();
    } else {
        bgData = args.value(u"image"_s).toByteArray();
        if (!RoBootScreen::looksLikeJpeg(bgData)) {
            return failure(1, u"The background is not a JPEG image or is too large."_s);
        }
    }

    if (mode == u"accent"_s) {
        if (hasMenuArtArg) {
            const QVariant raw = args.value(u"menuArt"_s);
            if (raw.typeId() != QMetaType::QVariantMap) {
                return failure(1, u"Invalid menuArt argument."_s);
            }
            const QVariantMap map = raw.toMap();
            for (auto it = map.cbegin(); it != map.cend(); ++it) {
                const char *canonical = RoBootScreen::findMenuArtFile(it.key());
                if (!canonical) {
                    return failure(1, u"Disallowed menuArt filename."_s);
                }
                if (it.value().typeId() != QMetaType::QByteArray) {
                    return failure(1, u"Invalid menuArt payload."_s);
                }
                const QByteArray bytes = it.value().toByteArray();
                if (!RoBootScreen::looksLikeSmallPng(bytes)) {
                    return failure(1, u"A menuArt file is not a valid small RGBA PNG."_s);
                }
                menuArtWrites.append({canonical, bytes});
            }
        }
    } else {
        // Restore packaged menu art files (read all before the first write).
        const QString packagedBase = QString::fromLatin1(RoBootScreen::PackagedThemeDir);
        for (const char *canonical : RoBootScreen::MenuArtFiles) {
            const QString srcPath = packagedBase + u'/' + QLatin1StringView(canonical);
            if (!QFileInfo::exists(srcPath)) {
                continue;
            }
            QFile file(srcPath);
            if (!file.open(QIODevice::ReadOnly)) {
                return failure(3, u"Could not read packaged menu file %1"_s.arg(QLatin1StringView(canonical)));
            }
            const QByteArray bytes = file.readAll();
            if (!RoBootScreen::looksLikeSmallPng(bytes)) {
                return failure(3, u"Packaged menu file %1 failed validation."_s.arg(QLatin1StringView(canonical)));
            }
            menuArtWrites.append({canonical, bytes});
        }
    }

    // A copy made by an older ro-theme may have no icons folder yet.
    if (!menuArtWrites.isEmpty() && !ensureSafeDir(bootIconsDir)) {
        return failure(5, u"Could not create %1; /boot may be read-only or full."_s.arg(bootIconsDir));
    }

    // --- 2. State directory copies (/var/lib/ro-boot-screen). ---
    if (mode != u"ro"_s) {
        if (!ensureSafeDir(stateDir) || !writeFile(state, bgData, FilePermissions)) {
            return failure(4, u"Could not write %1"_s.arg(state));
        }
    }
    if (mode == u"accent"_s && !menuArtWrites.isEmpty()) {
        if (!ensureSafeDir(stateMenuDir) || !ensureSafeDir(stateMenuIconsDir)) {
            return failure(4, u"Could not create %1"_s.arg(stateMenuDir));
        }
        for (const auto &entry : menuArtWrites) {
            const QString dest = stateMenuDir + u'/' + QLatin1StringView(entry.first);
            if (!writeFile(dest, entry.second, FilePermissions)) {
                return failure(4, u"Could not write %1"_s.arg(dest));
            }
        }
    }

    // --- 3. /boot theme files. ---
    const QString background = dir + u"/bg.jpg"_s;
    if (!writeFile(background, bgData, FilePermissions)) {
        return failure(5, u"Could not write %1; /boot may be read-only or full."_s.arg(background));
    }
    for (const auto &entry : menuArtWrites) {
        const QString dest = dir + u'/' + QLatin1StringView(entry.first);
        if (!writeFile(dest, entry.second, FilePermissions)) {
            return failure(5, u"Could not write %1; /boot may be read-only or full."_s.arg(dest));
        }
    }

    // Clean up obsolete state files for non-accent / ro modes.
    if (mode == u"ro"_s) {
        removeIfRegularFile(state);
    }
    if (mode != u"accent"_s) {
        for (const char *canonical : RoBootScreen::MenuArtFiles) {
            const QString stateFile = stateMenuDir + u'/' + QLatin1StringView(canonical);
            removeIfRegularFile(stateFile);
        }
    }

    // --- 4. Record file (/etc/xdg/ro-boot-screenrc). ---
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
