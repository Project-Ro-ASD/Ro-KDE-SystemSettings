/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

#include "rowallpaper.h"

#include <QDir>
#include <QFileInfo>
#include <QGuiApplication>
#include <QPalette>
#include <QStandardPaths>

#include <KConfigGroup>
#include <KSharedConfig>

using namespace Qt::StringLiterals;

namespace
{
// A wallpaper package: pick an image from contents/images (or images_dark on a dark palette).
QString packageImage(const QString &dir)
{
    const bool dark = qGuiApp && qGuiApp->palette().window().color().lightness() < 128;
    const QStringList folders = dark ? QStringList{u"contents/images_dark"_s, u"contents/images"_s} : QStringList{u"contents/images"_s};
    for (const QString &folder : folders) {
        const QDir images(dir + u'/' + folder);
        const QFileInfoList files = images.entryInfoList({u"*.png"_s, u"*.jpg"_s, u"*.jpeg"_s, u"*.webp"_s, u"*.svg"_s}, QDir::Files, QDir::Name);
        if (!files.isEmpty()) {
            // Largest by name sorts last for the usual WxH names; the preview only needs one.
            return files.constLast().absoluteFilePath();
        }
    }
    return QString();
}

QString resolve(const QString &value)
{
    if (value.isEmpty()) {
        return QString();
    }
    const QUrl url(value);
    const QString path = url.isLocalFile() ? url.toLocalFile() : value;
    const QFileInfo info(path);
    if (info.isDir()) {
        return packageImage(info.absoluteFilePath());
    }
    if (info.isFile()) {
        return info.absoluteFilePath();
    }
    // A package name (e.g. "Next") under the wallpapers data dirs.
    const QString package = QStandardPaths::locate(QStandardPaths::GenericDataLocation, u"wallpapers/"_s + value, QStandardPaths::LocateDirectory);
    return package.isEmpty() ? QString() : packageImage(package);
}
}

namespace RoWallpaper
{
QUrl lockScreenWallpaper()
{
    const KSharedConfigPtr config = KSharedConfig::openConfig(u"kscreenlockerrc"_s);
    const KConfigGroup greeter = config->group(u"Greeter"_s);
    if (greeter.readEntry("WallpaperPlugin", u"org.kde.image"_s) != u"org.kde.image"_s) {
        return QUrl();
    }
    const KConfigGroup general = greeter.group(u"Wallpaper"_s).group(u"org.kde.image"_s).group(u"General"_s);
    QString image = resolve(general.readEntry("Image", QString()));
    if (image.isEmpty()) {
        // The look-and-feel default wallpaper.
        const KConfigGroup wallpaper = KSharedConfig::openConfig(u"plasmarc"_s)->group(u"Wallpapers"_s);
        image = resolve(wallpaper.readEntry("defaultWallpaperTheme", QString()));
    }
    return image.isEmpty() ? QUrl() : QUrl::fromLocalFile(image);
}
}
