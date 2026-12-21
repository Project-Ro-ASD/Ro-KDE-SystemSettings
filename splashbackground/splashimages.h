/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

#pragma once

#include <QColor>
#include <QImage>
#include <QSize>
#include <QString>

namespace SplashImages {

struct TintOptions {
    bool enabled = false;
    QColor color;
    double strength = 1.0; // 0.0 .. 1.0
    double balance = 0.0;  // -1.0 .. 1.0
};

struct BackgroundResult {
    QImage image;
    double brightness = 0.0; // 90th percentile centre luma before darkening (0..1)
    double dim = 0.22;       // applied black overlay opacity (0.22..0.72)
    QColor centerColor;      // average colour of the centre square after darkening
};

struct LogoResult {
    QImage image;
    QColor ringColor; // final ring colour after any contrast adjustment
};

// Resolves a wallpaper path (file:// URL, local file, or KPackage folder) to an
// image file. Prefers contents/images_dark over contents/images and picks the
// image closest to targetSize (preferring sizes >= targetSize).
QString resolveWallpaperFile(const QString &source, const QSize &targetSize = QSize(1920, 1080));

// Builds the 960x540 blurred, optionally tinted, brightness-darkened background.
BackgroundResult makeBackground(const QImage &source, const TintOptions &tint);

// Recolours the saturated blue ring pixels of the sprite sheet to accent, keeps
// alpha and neutral grey text intact, and raises ring lightness if needed so
// contrast against backgroundCenter reaches at least 3:1.
LogoResult makeLogo(const QImage &sheet, const QColor &accent, const QColor &backgroundCenter);

// Helpers exposed for tests and consistency checks.
double relativeLuminance(const QColor &color);
double contrastRatio(const QColor &a, const QColor &b);
QColor ensureContrast(const QColor &foreground, const QColor &background, double minRatio = 3.0);

} // namespace SplashImages
