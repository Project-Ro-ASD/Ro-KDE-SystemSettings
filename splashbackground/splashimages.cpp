/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

#include "splashimages.h"

#include <QDir>
#include <QFileInfo>
#include <QRegularExpression>
#include <QUrl>

#include <algorithm>
#include <cmath>
#include <vector>

namespace SplashImages {

namespace {

constexpr int kBgWidth = 960;
constexpr int kBgHeight = 540;
// Equivalent of (x 780..1140, y 360..720) at 1920x1080.
constexpr int kCenterX = 390;
constexpr int kCenterY = 180;
constexpr int kCenterSize = 180;
// Fitted to the approved picture (MultiEffect blur 1.0 / blurMax 64 at 1920px).
constexpr double kBlurSigma = 10.0;

inline double clamp01(double v)
{
    return std::clamp(v, 0.0, 1.0);
}

inline double srgbToLinear(double c)
{
    return c <= 0.04045 ? (c / 12.92) : std::pow((c + 0.055) / 1.055, 2.4);
}

// Same hash dither as wallpaper tint.frag (±0.5/255).
inline double hashDither(double x, double y)
{
    const double s = std::sin(x * 127.1 + y * 311.7) * 43758.5453;
    const double frac = s - std::floor(s);
    return (frac - 0.5) / 255.0;
}

double hue2rgb(double p, double q, double t)
{
    if (t < 0.0) {
        t += 1.0;
    }
    if (t > 1.0) {
        t -= 1.0;
    }
    if (t < 1.0 / 6.0) {
        return p + (q - p) * 6.0 * t;
    }
    if (t < 0.5) {
        return q;
    }
    if (t < 2.0 / 3.0) {
        return p + (q - p) * (2.0 / 3.0 - t) * 6.0;
    }
    return p;
}

void rgbToHsl(double r, double g, double b, double &h, double &s, double &l)
{
    const double mx = std::max({r, g, b});
    const double mn = std::min({r, g, b});
    l = 0.5 * (mx + mn);
    const double d = mx - mn;
    if (d < 1e-6) {
        h = 0.0;
        s = 0.0;
        return;
    }
    s = l < 0.5 ? d / (mx + mn) : d / (2.0 - mx - mn);
    if (mx == r) {
        h = (g - b) / d + (g < b ? 6.0 : 0.0);
    } else if (mx == g) {
        h = (b - r) / d + 2.0;
    } else {
        h = (r - g) / d + 4.0;
    }
    h /= 6.0;
}

void hslToRgb(double h, double s, double l, double &r, double &g, double &b)
{
    if (s < 1e-6) {
        r = g = b = l;
        return;
    }
    const double q = l < 0.5 ? l * (1.0 + s) : l + s - l * s;
    const double p = 2.0 * l - q;
    r = hue2rgb(p, q, h + 1.0 / 3.0);
    g = hue2rgb(p, q, h);
    b = hue2rgb(p, q, h - 1.0 / 3.0);
}

QImage scaleAndCrop(const QImage &src, int outW, int outH)
{
    if (src.isNull()) {
        return {};
    }
    const QImage scaled = src.scaled(outW, outH, Qt::KeepAspectRatioByExpanding, Qt::SmoothTransformation);
    const int x = (scaled.width() - outW) / 2;
    const int y = (scaled.height() - outH) / 2;
    return scaled.copy(x, y, outW, outH).convertToFormat(QImage::Format_RGBA8888);
}

// Compute 3 box-blur radii approximating a Gaussian with the given sigma.
std::vector<int> boxBlurRadii(double sigma, int passes)
{
    const double wIdeal = std::sqrt((12.0 * sigma * sigma / passes) + 1.0);
    int wl = static_cast<int>(std::floor(wIdeal));
    if (wl % 2 == 0) {
        --wl;
    }
    const int wu = wl + 2;
    const double mIdeal = (12.0 * sigma * sigma - passes * wl * wl - 4.0 * passes * wl - 3.0 * passes) / (-4.0 * wl - 4.0);
    const int m = static_cast<int>(std::round(mIdeal));
    std::vector<int> radii;
    radii.reserve(passes);
    for (int i = 0; i < passes; ++i) {
        const int w = i < m ? wl : wu;
        radii.push_back(std::max(1, (w - 1) / 2));
    }
    return radii;
}

void boxBlurH(const float *src, float *dst, int w, int h, int r)
{
    const float inv = 1.0f / static_cast<float>(r + r + 1);
    for (int y = 0; y < h; ++y) {
        const float *row = src + y * w * 3;
        float *out = dst + y * w * 3;
        float sumR = row[0] * (r + 1);
        float sumG = row[1] * (r + 1);
        float sumB = row[2] * (r + 1);
        for (int i = 1; i <= r; ++i) {
            const int x = std::min(i, w - 1) * 3;
            sumR += row[x];
            sumG += row[x + 1];
            sumB += row[x + 2];
        }
        for (int x = 0; x < w; ++x) {
            out[x * 3] = sumR * inv;
            out[x * 3 + 1] = sumG * inv;
            out[x * 3 + 2] = sumB * inv;
            const int xAdd = std::min(x + r + 1, w - 1) * 3;
            const int xSub = std::max(x - r, 0) * 3;
            sumR += row[xAdd] - row[xSub];
            sumG += row[xAdd + 1] - row[xSub + 1];
            sumB += row[xAdd + 2] - row[xSub + 2];
        }
    }
}

void boxBlurV(const float *src, float *dst, int w, int h, int r)
{
    const float inv = 1.0f / static_cast<float>(r + r + 1);
    const int stride = w * 3;
    for (int x = 0; x < w; ++x) {
        const int x3 = x * 3;
        float sumR = src[x3] * (r + 1);
        float sumG = src[x3 + 1] * (r + 1);
        float sumB = src[x3 + 2] * (r + 1);
        for (int i = 1; i <= r; ++i) {
            const int idx = std::min(i, h - 1) * stride + x3;
            sumR += src[idx];
            sumG += src[idx + 1];
            sumB += src[idx + 2];
        }
        for (int y = 0; y < h; ++y) {
            const int outIdx = y * stride + x3;
            dst[outIdx] = sumR * inv;
            dst[outIdx + 1] = sumG * inv;
            dst[outIdx + 2] = sumB * inv;
            const int yAdd = std::min(y + r + 1, h - 1) * stride + x3;
            const int ySub = std::max(y - r, 0) * stride + x3;
            sumR += src[yAdd] - src[ySub];
            sumG += src[yAdd + 1] - src[ySub + 1];
            sumB += src[yAdd + 2] - src[ySub + 2];
        }
    }
}

void gaussianBlur(std::vector<float> &buf, int w, int h, double sigma)
{
    if (sigma <= 0.0) {
        return;
    }
    std::vector<float> tmp(buf.size());
    for (int r : boxBlurRadii(sigma, 3)) {
        boxBlurH(buf.data(), tmp.data(), w, h, r);
        boxBlurV(tmp.data(), buf.data(), w, h, r);
    }
}

QString pickFromImageDir(const QDir &dir, const QSize &targetSize)
{
    if (!dir.exists()) {
        return {};
    }
    const QFileInfoList entries = dir.entryInfoList(QDir::Files | QDir::Readable);
    if (entries.isEmpty()) {
        return {};
    }

    static const QRegularExpression sizeRe(QStringLiteral(R"(^(\d+)x(\d+)\.[^.]+$)"));
    const qint64 targetArea = static_cast<qint64>(targetSize.width()) * targetSize.height();

    QString bestGe;
    qint64 bestGeArea = -1;
    QString bestLt;
    qint64 bestLtArea = -1;
    QString largestFile;
    qint64 largestBytes = -1;

    for (const QFileInfo &fi : entries) {
        const QString ext = fi.suffix().toLower();
        if (ext != QLatin1String("jpg") && ext != QLatin1String("jpeg") && ext != QLatin1String("png")
            && ext != QLatin1String("webp") && ext != QLatin1String("jxl") && ext != QLatin1String("avif")) {
            continue;
        }
        if (fi.size() > largestBytes) {
            largestBytes = fi.size();
            largestFile = fi.absoluteFilePath();
        }
        const QRegularExpressionMatch m = sizeRe.match(fi.fileName());
        if (!m.hasMatch()) {
            continue;
        }
        const int w = m.captured(1).toInt();
        const int h = m.captured(2).toInt();
        const qint64 area = static_cast<qint64>(w) * h;
        if (w >= targetSize.width() && h >= targetSize.height()) {
            if (bestGeArea < 0 || area < bestGeArea) {
                bestGeArea = area;
                bestGe = fi.absoluteFilePath();
            }
        } else if (area >= targetArea) {
            if (bestGeArea < 0 || area < bestGeArea) {
                bestGeArea = area;
                bestGe = fi.absoluteFilePath();
            }
        } else if (area > bestLtArea) {
            bestLtArea = area;
            bestLt = fi.absoluteFilePath();
        }
    }

    if (!bestGe.isEmpty()) {
        return bestGe;
    }
    if (!bestLt.isEmpty()) {
        return bestLt;
    }
    return largestFile;
}

} // namespace

QString resolveWallpaperFile(const QString &source, const QSize &targetSize)
{
    if (source.isEmpty()) {
        return {};
    }
    QString path = source;
    if (path.startsWith(QLatin1String("file://"))) {
        path = QUrl(path).toLocalFile();
    }
    const QFileInfo info(path);
    if (!info.exists()) {
        return {};
    }
    if (info.isFile()) {
        return info.absoluteFilePath();
    }
    if (info.isDir()) {
        const QDir base(info.absoluteFilePath());
        const QString darkPick = pickFromImageDir(QDir(base.filePath(QStringLiteral("contents/images_dark"))), targetSize);
        if (!darkPick.isEmpty()) {
            return darkPick;
        }
        return pickFromImageDir(QDir(base.filePath(QStringLiteral("contents/images"))), targetSize);
    }
    return {};
}

double relativeLuminance(const QColor &color)
{
    const double r = srgbToLinear(color.redF());
    const double g = srgbToLinear(color.greenF());
    const double b = srgbToLinear(color.blueF());
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double contrastRatio(const QColor &a, const QColor &b)
{
    const double l1 = relativeLuminance(a);
    const double l2 = relativeLuminance(b);
    const double hi = std::max(l1, l2);
    const double lo = std::min(l1, l2);
    return (hi + 0.05) / (lo + 0.05);
}

QColor ensureContrast(const QColor &foreground, const QColor &background, double minRatio)
{
    if (!foreground.isValid()) {
        return foreground;
    }
    if (contrastRatio(foreground, background) >= minRatio) {
        return foreground;
    }
    double h = 0.0;
    double s = 0.0;
    double l = 0.0;
    rgbToHsl(foreground.redF(), foreground.greenF(), foreground.blueF(), h, s, l);

    double lo = l;
    double hi = 1.0;
    QColor best = foreground;
    for (int i = 0; i < 20; ++i) {
        const double mid = 0.5 * (lo + hi);
        double r = 0.0, g = 0.0, b = 0.0;
        hslToRgb(h, s, mid, r, g, b);
        const QColor candidate(static_cast<int>(std::lround(clamp01(r) * 255.0)),
                               static_cast<int>(std::lround(clamp01(g) * 255.0)),
                               static_cast<int>(std::lround(clamp01(b) * 255.0)));
        if (contrastRatio(candidate, background) >= minRatio) {
            best = candidate;
            hi = mid;
        } else {
            lo = mid;
        }
    }
    return best;
}

BackgroundResult makeBackground(const QImage &source, const TintOptions &tint)
{
    BackgroundResult result;
    const QImage cropped = scaleAndCrop(source, kBgWidth, kBgHeight);
    if (cropped.isNull()) {
        return result;
    }

    const int nPix = kBgWidth * kBgHeight;
    std::vector<float> buf(nPix * 3);
    for (int y = 0; y < kBgHeight; ++y) {
        const uchar *row = cropped.constScanLine(y);
        float *dst = buf.data() + y * kBgWidth * 3;
        for (int x = 0; x < kBgWidth; ++x) {
            dst[x * 3] = row[x * 4] / 255.0f;
            dst[x * 3 + 1] = row[x * 4 + 1] / 255.0f;
            dst[x * 3 + 2] = row[x * 4 + 2] / 255.0f;
        }
    }

    gaussianBlur(buf, kBgWidth, kBgHeight, kBlurSigma);

    // Apply dark-theme wallpaper tint matching RoAccentTint.qml + tint.frag.
    const bool applyTint = tint.enabled && tint.color.isValid() && tint.strength > 0.0;
    const double strength = clamp01(tint.strength);
    const double balance = std::clamp(tint.balance, -1.0, 1.0);
    const double expFactor = std::exp2(-balance * 1.6);
    double accentH = 0.0;
    double accentS = 0.0;
    double accentL = 0.0;
    double warm = 1.0;
    if (applyTint) {
        rgbToHsl(tint.color.redF(), tint.color.greenF(), tint.color.blueF(), accentH, accentS, accentL);
        const double wTerm = (accentH * 360.0 - 50.0) / 25.0;
        warm = 1.0 - 0.45 * std::exp(-(wTerm * wTerm));
    }

    if (applyTint) {
        for (int y = 0; y < kBgHeight; ++y) {
            float *row = buf.data() + y * kBgWidth * 3;
            for (int x = 0; x < kBgWidth; ++x) {
                const double r0 = row[x * 3];
                const double g0 = row[x * 3 + 1];
                const double b0 = row[x * 3 + 2];

                double t = 0.2126 * r0 + 0.7152 * g0 + 0.0722 * b0;
                t = clamp01((t - 0.04) / (0.96 - 0.04));
                t = std::pow(t, expFactor);

                const double L = clamp01(0.07 + 0.46 * std::pow(t, 1.1));
                const double S = clamp01(accentS * (0.08 + 0.30 * std::pow(t, 1.4)) * (warm + (1.0 - warm) * t));

                double tr = 0.0, tg = 0.0, tb = 0.0;
                hslToRgb(accentH, S, L, tr, tg, tb);

                const double dither = hashDither((static_cast<double>(x) / kBgWidth) * 1000.0,
                                                 (static_cast<double>(y) / kBgHeight) * 1000.0);
                tr += dither;
                tg += dither;
                tb += dither;

                row[x * 3] = static_cast<float>(clamp01(r0 + (tr - r0) * strength));
                row[x * 3 + 1] = static_cast<float>(clamp01(g0 + (tg - g0) * strength));
                row[x * 3 + 2] = static_cast<float>(clamp01(b0 + (tb - b0) * strength));
            }
        }
    }

    // Measure 90th percentile brightness of the centre square before darkening.
    // Uses Rec. 601 luma to match Pillow convert('L') in the reference script.
    std::vector<float> lumas;
    lumas.reserve(kCenterSize * kCenterSize);
    for (int y = kCenterY; y < kCenterY + kCenterSize; ++y) {
        const float *row = buf.data() + y * kBgWidth * 3;
        for (int x = kCenterX; x < kCenterX + kCenterSize; ++x) {
            const float l = 0.299f * row[x * 3] + 0.587f * row[x * 3 + 1] + 0.114f * row[x * 3 + 2];
            lumas.push_back(l);
        }
    }
    const size_t p90Idx = static_cast<size_t>(lumas.size() * 0.9);
    std::nth_element(lumas.begin(), lumas.begin() + p90Idx, lumas.end());
    const double hi = clamp01(lumas[p90Idx]);
    const double dim = std::clamp(1.0 - 0.24 / std::max(hi, 0.01), 0.22, 0.72);
    const double keep = 1.0 - dim;

    result.brightness = hi;
    result.dim = dim;

    QImage out(kBgWidth, kBgHeight, QImage::Format_RGB888);
    double sumR = 0.0;
    double sumG = 0.0;
    double sumB = 0.0;
    int centerCount = 0;

    for (int y = 0; y < kBgHeight; ++y) {
        const float *src = buf.data() + y * kBgWidth * 3;
        uchar *dst = out.scanLine(y);
        const bool inCenterY = (y >= kCenterY && y < kCenterY + kCenterSize);
        for (int x = 0; x < kBgWidth; ++x) {
            const double dither = hashDither(x + 0.5, y + 0.5);
            const double r = clamp01(src[x * 3] * keep + dither);
            const double g = clamp01(src[x * 3 + 1] * keep + dither);
            const double b = clamp01(src[x * 3 + 2] * keep + dither);
            dst[x * 3] = static_cast<uchar>(std::lround(r * 255.0));
            dst[x * 3 + 1] = static_cast<uchar>(std::lround(g * 255.0));
            dst[x * 3 + 2] = static_cast<uchar>(std::lround(b * 255.0));
            if (inCenterY && x >= kCenterX && x < kCenterX + kCenterSize) {
                sumR += r;
                sumG += g;
                sumB += b;
                ++centerCount;
            }
        }
    }

    if (centerCount > 0) {
        result.centerColor = QColor::fromRgbF(static_cast<float>(sumR / centerCount),
                                              static_cast<float>(sumG / centerCount),
                                              static_cast<float>(sumB / centerCount));
    } else {
        result.centerColor = QColor(7, 16, 24);
    }
    result.image = out;
    return result;
}

LogoResult makeLogo(const QImage &sheet, const QColor &accent, const QColor &backgroundCenter)
{
    LogoResult result;
    if (sheet.isNull()) {
        return result;
    }

    const QColor bg = backgroundCenter.isValid() ? backgroundCenter : QColor(7, 16, 24);
    const QColor target = ensureContrast(accent.isValid() ? accent : QColor(233, 100, 58), bg, 3.0);
    result.ringColor = target;

    const int tr = target.red();
    const int tg = target.green();
    const int tb = target.blue();

    QImage out = sheet.convertToFormat(QImage::Format_RGBA8888);
    const int w = out.width();
    const int h = out.height();

    for (int y = 0; y < h; ++y) {
        uchar *row = out.scanLine(y);
        for (int x = 0; x < w; ++x) {
            const int a = row[x * 4 + 3];
            if (a == 0) {
                continue;
            }
            const int r = row[x * 4];
            const int g = row[x * 4 + 1];
            const int b = row[x * 4 + 2];
            const int mx = std::max({r, g, b});
            const int mn = std::min({r, g, b});
            const double sat = mx > 0 ? static_cast<double>(mx - mn) / static_cast<double>(mx) : 0.0;

            // Only blue-dominant saturated pixels belong to the rotating rings.
            // Smooth ramp prevents blue fringe on anti-aliased edges while
            // leaving the neutral grey text untouched.
            if (b > r + 2 && sat > 0.04) {
                double t = (sat - 0.04) / (0.14 - 0.04);
                t = std::clamp(t, 0.0, 1.0);
                t = t * t * (3.0 - 2.0 * t); // smoothstep
                row[x * 4] = static_cast<uchar>(std::lround(r + (tr - r) * t));
                row[x * 4 + 1] = static_cast<uchar>(std::lround(g + (tg - g) * t));
                row[x * 4 + 2] = static_cast<uchar>(std::lround(b + (tb - b) * t));
            }
        }
    }

    result.image = out;
    return result;
}

} // namespace SplashImages
