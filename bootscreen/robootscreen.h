/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

#pragma once

#include <array>

#include <QByteArray>
#include <QColor>
#include <QImage>
#include <QMap>
#include <QSize>
#include <QString>

// GRUB boot screen background and accent menu art (GitHub #54), shared by the page and the helper.
namespace RoBootScreen
{
// The packaged Ro background and theme (ro-theme) and the theme copied to /boot by ro-grub-theme.
inline constexpr const char *PackagedThemeDir = "/usr/share/grub/themes/ro";
inline constexpr const char *PackagedBackground = "/usr/share/grub/themes/ro/bg.jpg";
inline constexpr const char *ThemeDirGrub2 = "/boot/grub2/themes/ro";
inline constexpr const char *ThemeDirGrub = "/boot/grub/themes/ro";
// The user's background and menu art, kept outside /boot so ro-grub-theme can put them back
// after it copies the packaged theme again.
inline constexpr const char *StateDir = "/var/lib/ro-boot-screen";
inline constexpr const char *StateBackground = "/var/lib/ro-boot-screen/background.jpg";
inline constexpr const char *StateMenuDir = "/var/lib/ro-boot-screen/menu";
// The choice: [Grub] Background=ro|accent|custom, AccentColor=r,g,b
inline constexpr const char *RecordFile = "/etc/xdg/ro-boot-screenrc";
inline constexpr const char *GrubDefaults = "/etc/default/grub";

inline constexpr const char *HelperId = "org.projectro.bootscreen";
inline constexpr const char *ApplyAction = "org.projectro.bootscreen.apply";

// Largest JPEG the helper accepts.
inline constexpr qsizetype MaxImageBytes = 8 * 1024 * 1024;
// Limits for accent menu PNG files accepted by the helper.
inline constexpr qsizetype MaxMenuArtBytes = 32 * 1024;
inline constexpr quint32 MaxMenuArtDimension = 64;

// Fixed list of menu art filenames shared by the page and the helper.
inline constexpr std::array<const char *, 22> MenuArtFiles = {
    "select_c.png",
    "select_e.png",
    "select_n.png",
    "select_ne.png",
    "select_nw.png",
    "select_s.png",
    "select_se.png",
    "select_sw.png",
    "select_w.png",
    "scrollbar_thumb_c.png",
    "scrollbar_thumb_e.png",
    "scrollbar_thumb_n.png",
    "scrollbar_thumb_ne.png",
    "scrollbar_thumb_nw.png",
    "scrollbar_thumb_s.png",
    "scrollbar_thumb_se.png",
    "scrollbar_thumb_sw.png",
    "scrollbar_thumb_w.png",
    "icons/ro.png",
    "icons/fedora.png",
    "icons/gnu-linux.png",
    "icons/linux.png",
};

// Returns the canonical literal from MenuArtFiles if name is allowed, or nullptr otherwise.
const char *findMenuArtFile(const QString &name);

// GRUB_GFXMODE from /etc/default/grub (first WxH), 1920x1080 otherwise.
QSize gfxMode();

// Whether /etc/default/grub selects the Ro GRUB theme (ro-grub-theme enable).
bool themeEnabled();

// Recolours only the waves of the Ro GRUB picture using OKLab (lightness kept,
// accent hue applied, warm gold lines preserved). Returns source unchanged if
// the horizon cannot be detected cleanly.
QImage accentWaves(const QImage &source, const QColor &accent);

// Recoloured select box, scrollbar thumb, and Ro ring icon PNGs (name -> bytes).
// Missing packaged files are skipped.
QMap<QString, QByteArray> menuArt(const QColor &accent);

// Scales and crops to fill size, centred.
QImage cover(const QImage &source, const QSize &size);

// Baseline JPEG GRUB can read.
QByteArray encodeJpeg(const QImage &image);

// Only checks the JPEG markers and the size; the helper never decodes images.
bool looksLikeJpeg(const QByteArray &data);

// Validates a small 8-bit non-interlaced RGBA PNG (1..64 px, <= 32 KiB, allowed chunks only).
// The helper never decodes images.
bool looksLikeSmallPng(const QByteArray &data);
}
