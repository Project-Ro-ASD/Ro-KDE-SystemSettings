/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

#pragma once

#include <QByteArray>
#include <QColor>
#include <QImage>
#include <QSize>
#include <QString>

// GRUB boot screen background (GitHub #54), shared by the page and the helper.
namespace RoBootScreen
{
// The packaged Ro background (ro-theme) and the theme copied to /boot by ro-grub-theme.
inline constexpr const char *PackagedBackground = "/usr/share/grub/themes/ro/bg.jpg";
inline constexpr const char *ThemeDirGrub2 = "/boot/grub2/themes/ro";
inline constexpr const char *ThemeDirGrub = "/boot/grub/themes/ro";
// The user's background, kept outside /boot so ro-grub-theme can put it back after it
// copies the packaged theme again.
inline constexpr const char *StateDir = "/var/lib/ro-boot-screen";
inline constexpr const char *StateBackground = "/var/lib/ro-boot-screen/background.jpg";
// The choice: [Grub] Background=ro|accent|custom, AccentColor=r,g,b
inline constexpr const char *RecordFile = "/etc/xdg/ro-boot-screenrc";
inline constexpr const char *GrubDefaults = "/etc/default/grub";

inline constexpr const char *HelperId = "org.projectro.bootscreen";
inline constexpr const char *ApplyAction = "org.projectro.bootscreen.apply";

// Largest JPEG the helper accepts.
inline constexpr qsizetype MaxImageBytes = 8 * 1024 * 1024;

// GRUB_GFXMODE from /etc/default/grub (first WxH), 1920x1080 otherwise.
QSize gfxMode();

// Whether /etc/default/grub selects the Ro GRUB theme (ro-grub-theme enable).
bool themeEnabled();

// The Ro background tinted with an accent colour, the dark ramp of the Ro wallpaper
// accent tint (Ro-KDE-Plasma-Workspace tint.frag): luminance keeps the picture,
// hue comes from the accent.
QImage tinted(const QImage &source, const QColor &accent);

// Scales and crops to fill size, centred.
QImage cover(const QImage &source, const QSize &size);

// Baseline JPEG GRUB can read.
QByteArray encodeJpeg(const QImage &image);

// Only checks the JPEG markers and the size; the helper never decodes images.
bool looksLikeJpeg(const QByteArray &data);
}
