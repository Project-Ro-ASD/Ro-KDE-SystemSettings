/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

#include "robootscreen.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstring>
#include <vector>

#include <QBuffer>
#include <QFile>
#include <QFileInfo>
#include <QImageWriter>
#include <QPainter>
#include <QRegularExpression>
#include <QtEndian>
#include <QtMath>

using namespace Qt::StringLiterals;

namespace RoBootScreen
{
namespace
{
struct Oklab {
    double L;
    double a;
    double b;
};

struct Rgb {
    double r;
    double g;
    double b;
};

double srgbToLinear(double c)
{
    return c <= 0.04045 ? c / 12.92 : std::pow((c + 0.055) / 1.055, 2.4);
}

double linearToSrgb(double c)
{
    c = std::clamp(c, 0.0, 1.0);
    return c <= 0.0031308 ? c * 12.92 : 1.055 * std::pow(c, 1.0 / 2.4) - 0.055;
}

double relativeLuminance(double r, double g, double b)
{
    return 0.2126 * srgbToLinear(r) + 0.7152 * srgbToLinear(g) + 0.0722 * srgbToLinear(b);
}

double contrastRatio(double l1, double l2)
{
    const double hi = std::max(l1, l2);
    const double lo = std::min(l1, l2);
    return (hi + 0.05) / (lo + 0.05);
}

Oklab srgbToOklab(double r, double g, double b)
{
    const double lr = srgbToLinear(r);
    const double lg = srgbToLinear(g);
    const double lb = srgbToLinear(b);

    const double l = 0.4122214708 * lr + 0.5363325363 * lg + 0.0514459929 * lb;
    const double m = 0.2119034982 * lr + 0.6806995451 * lg + 0.1073969566 * lb;
    const double s = 0.0883024619 * lr + 0.2817188376 * lg + 0.6299787005 * lb;

    const double l_ = std::cbrt(l);
    const double m_ = std::cbrt(m);
    const double s_ = std::cbrt(s);

    return {
        0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_,
        1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_,
        0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_,
    };
}

Rgb oklabToLinearRgb(double L, double a, double b)
{
    const double l_ = L + 0.3963377774 * a + 0.2158037573 * b;
    const double m_ = L - 0.1055613458 * a - 0.0638541728 * b;
    const double s_ = L - 0.0894841775 * a - 1.2914855480 * b;

    const double l = l_ * l_ * l_;
    const double m = m_ * m_ * m_;
    const double s = s_ * s_ * s_;

    return {
        4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
        -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
        -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
    };
}

QColor ringColorForAccent(const QColor &accent)
{
    // Mean sky colour behind the selected row (row 0 in /usr/share/grub/themes/ro/bg.jpg).
    double skyR = 38.0 / 255.0;
    double skyG = 41.0 / 255.0;
    double skyB = 49.0 / 255.0;

    // Composite the selected box (select_c.png alpha = 56/255) over the sky.
    constexpr double boxAlpha = 56.0 / 255.0;
    const double boxR = accent.redF() * boxAlpha + skyR * (1.0 - boxAlpha);
    const double boxG = accent.greenF() * boxAlpha + skyG * (1.0 - boxAlpha);
    const double boxB = accent.blueF() * boxAlpha + skyB * (1.0 - boxAlpha);
    const double boxLum = relativeLuminance(boxR, boxG, boxB);

    const double ringLum = relativeLuminance(accent.redF(), accent.greenF(), accent.blueF());
    if (contrastRatio(ringLum, boxLum) >= 3.0) {
        return accent;
    }

    // Raise OKLab lightness, keeping hue, until contrast >= 3:1 against the box over sky.
    const Oklab lab = srgbToOklab(accent.redF(), accent.greenF(), accent.blueF());
    const double chroma0 = std::hypot(lab.a, lab.b);
    const double denom = std::max(chroma0, 1e-6);
    const double ua = lab.a / denom;
    const double ub = lab.b / denom;

    for (double L = std::min(1.0, lab.L + 0.01); L <= 1.0001; L += 0.01) {
        const double lClamped = std::min(1.0, L);
        double c = chroma0;
        Rgb rgb = oklabToLinearRgb(lClamped, c * ua, c * ub);
        for (int iter = 0; iter < 20; ++iter) {
            if (std::min({rgb.r, rgb.g, rgb.b}) >= -1e-4 && std::max({rgb.r, rgb.g, rgb.b}) <= 1.0001) {
                break;
            }
            c *= 0.9;
            rgb = oklabToLinearRgb(lClamped, c * ua, c * ub);
        }
        const double sr = linearToSrgb(rgb.r);
        const double sg = linearToSrgb(rgb.g);
        const double sb = linearToSrgb(rgb.b);
        if (contrastRatio(relativeLuminance(sr, sg, sb), boxLum) >= 3.0) {
            return QColor(qRound(sr * 255.0), qRound(sg * 255.0), qRound(sb * 255.0));
        }
    }
    return QColor(Qt::white);
}

QByteArray encodePngRgba(const QImage &image)
{
    if (image.isNull()) {
        return QByteArray();
    }
    // Fresh 8-bit RGBA image with no text chunks or metadata.
    const QImage rgba = image.convertToFormat(QImage::Format_RGBA8888);
    QImage clean(rgba.size(), QImage::Format_RGBA8888);
    for (int y = 0; y < rgba.height(); ++y) {
        std::copy_n(rgba.constScanLine(y), rgba.width() * 4, clean.scanLine(y));
    }

    QByteArray data;
    QBuffer buffer(&data);
    buffer.open(QIODevice::WriteOnly);
    QImageWriter writer(&buffer, "png");
    if (!writer.write(clean)) {
        return QByteArray();
    }
    return data;
}
}

const char *findMenuArtFile(const QString &name)
{
    for (const char *allowed : MenuArtFiles) {
        if (name == QLatin1StringView(allowed)) {
            return allowed;
        }
    }
    return nullptr;
}

static QString grubDefaults()
{
    QFile file(QString::fromLatin1(GrubDefaults));
    if (!file.open(QIODevice::ReadOnly)) {
        return QString();
    }
    return QString::fromUtf8(file.readAll());
}

QSize gfxMode()
{
    static const QRegularExpression line(u"^\\s*GRUB_GFXMODE=\"?([^\"\\n]*)\"?"_s, QRegularExpression::MultilineOption);
    static const QRegularExpression size(u"(\\d{3,5})x(\\d{3,5})"_s);
    const auto match = line.match(grubDefaults());
    if (match.hasMatch()) {
        const auto wh = size.match(match.captured(1));
        if (wh.hasMatch()) {
            const QSize result(wh.captured(1).toInt(), wh.captured(2).toInt());
            if (result.width() >= 640 && result.height() >= 480 && result.width() <= 7680 && result.height() <= 4320) {
                return result;
            }
        }
    }
    return QSize(1920, 1080);
}

bool themeEnabled()
{
    static const QRegularExpression theme(u"^\\s*GRUB_THEME=\"?[^\"\\n]*/themes/ro/theme\\.txt"_s, QRegularExpression::MultilineOption);
    return theme.match(grubDefaults()).hasMatch();
}

QImage accentWaves(const QImage &source, const QColor &accent)
{
    if (source.isNull()) {
        return source;
    }

    const QImage src = source.convertToFormat(QImage::Format_RGB32);
    const int W = src.width();
    const int H = src.height();
    constexpr int startY = 600;
    constexpr int win = 8;

    if (W <= 0 || H <= startY + win) {
        return source;
    }

    // Horizon per column: first row (>= 600) where the 8-row average of (B - R) exceeds 24.
    std::vector<double> horizon(W, double(startY));
    int misses = 0;
    for (int x = 0; x < W; ++x) {
        int sum = 0;
        for (int y = startY; y < startY + win; ++y) {
            const QRgb p = src.pixel(x, y);
            sum += qBlue(p) - qRed(p);
        }
        bool found = false;
        if (sum > 24 * win) {
            horizon[x] = double(startY);
            found = true;
        } else {
            for (int y = startY + 1; y <= H - win; ++y) {
                const QRgb oldP = src.pixel(x, y - 1);
                const QRgb newP = src.pixel(x, y + win - 1);
                sum -= (qBlue(oldP) - qRed(oldP));
                sum += (qBlue(newP) - qRed(newP));
                if (sum > 24 * win) {
                    horizon[x] = double(y);
                    found = true;
                    break;
                }
            }
        }
        if (!found) {
            ++misses;
            horizon[x] = double(startY);
        }
    }

    // Reject if more than 5 % of columns had no horizon hit.
    if (double(misses) / double(W) > 0.05) {
        return source;
    }

    // Median filter (window 31, edge padding).
    std::vector<double> med(W);
    std::array<double, 31> windowBuf{};
    for (int x = 0; x < W; ++x) {
        for (int i = -15; i <= 15; ++i) {
            const int idx = std::clamp(x + i, 0, W - 1);
            windowBuf[i + 15] = horizon[idx];
        }
        std::nth_element(windowBuf.begin(), windowBuf.begin() + 15, windowBuf.end());
        med[x] = windowBuf[15];
    }

    // Box smoothing (window 13, edge padding).
    std::vector<double> smooth(W);
    for (int x = 0; x < W; ++x) {
        double acc = 0.0;
        for (int i = -6; i <= 6; ++i) {
            const int idx = std::clamp(x + i, 0, W - 1);
            acc += med[idx];
        }
        smooth[x] = acc / 13.0;
    }

    // Reject if smoothed horizon jumps more than 40 px between neighbours.
    for (int x = 1; x < W; ++x) {
        if (std::abs(smooth[x] - smooth[x - 1]) > 40.0) {
            return source;
        }
    }

    constexpr double k = 1.7;
    const Oklab accLab = srgbToOklab(accent.redF(), accent.greenF(), accent.blueF());
    const double ca = std::hypot(accLab.a, accLab.b);
    const double denom = std::max(ca, 1e-6);
    const double ua = accLab.a / denom;
    const double ub = accLab.b / denom;
    const double sc = std::min(1.0, ca / 0.12);

    QImage out = src.copy();
    for (int y = 0; y < H; ++y) {
        auto *line = reinterpret_cast<QRgb *>(out.scanLine(y));
        const auto *srcLine = reinterpret_cast<const QRgb *>(src.constScanLine(y));
        for (int x = 0; x < W; ++x) {
            const double mask = std::clamp((double(y) - (smooth[x] - 1.0)) / 3.0, 0.0, 1.0);
            if (mask <= 0.0) {
                continue; // Exact source pixel preserved above the horizon band.
            }

            const QRgb orig = srcLine[x];
            const double ar = qRed(orig) / 255.0;
            const double ag = qGreen(orig) / 255.0;
            const double ab = qBlue(orig) / 255.0;

            const Oklab pLab = srgbToOklab(ar, ag, ab);
            const double cool = std::clamp((0.02 - pLab.b) / 0.02, 0.0, 1.0);
            const double w = mask * cool;
            if (w <= 0.0) {
                continue;
            }

            const double C = std::hypot(pLab.a, pLab.b);
            double c = C * k * sc;
            Rgb r = oklabToLinearRgb(pLab.L, c * ua, c * ub);
            for (int iter = 0; iter < 14; ++iter) {
                if (std::min({r.r, r.g, r.b}) >= -1e-4 && std::max({r.r, r.g, r.b}) <= 1.0001) {
                    break;
                }
                c *= 0.9;
                r = oklabToLinearRgb(pLab.L, c * ua, c * ub);
            }

            const double outR = std::clamp(ar * (1.0 - w) + linearToSrgb(r.r) * w, 0.0, 1.0);
            const double outG = std::clamp(ag * (1.0 - w) + linearToSrgb(r.g) * w, 0.0, 1.0);
            const double outB = std::clamp(ab * (1.0 - w) + linearToSrgb(r.b) * w, 0.0, 1.0);
            line[x] = qRgb(static_cast<int>(outR * 255.0 + 0.5),
                           static_cast<int>(outG * 255.0 + 0.5),
                           static_cast<int>(outB * 255.0 + 0.5));
        }
    }
    return out;
}

QMap<QString, QByteArray> menuArt(const QColor &accent)
{
    QMap<QString, QByteArray> result;
    const QString base = QString::fromLatin1(PackagedThemeDir);
    const QColor ringColor = ringColorForAccent(accent);

    for (const char *rel : MenuArtFiles) {
        const QString name = QString::fromLatin1(rel);
        const QString path = base + u'/' + name;
        if (!QFileInfo::exists(path)) {
            continue;
        }
        QImage img(path);
        if (img.isNull()) {
            continue;
        }
        img = img.convertToFormat(QImage::Format_RGBA8888);
        const bool isIcon = name.startsWith(u"icons/"_s);

        const int rTarget = isIcon ? ringColor.red() : accent.red();
        const int gTarget = isIcon ? ringColor.green() : accent.green();
        const int bTarget = isIcon ? ringColor.blue() : accent.blue();

        for (int y = 0; y < img.height(); ++y) {
            uchar *px = img.scanLine(y);
            for (int x = 0; x < img.width(); ++x) {
                uchar *p = px + x * 4;
                if (isIcon) {
                    const int r = p[0];
                    const int g = p[1];
                    const int b = p[2];
                    // Only saturated blue ring pixels (including faint cyan AA edges) take the accent.
                    // Neutral pixels and alpha are preserved without blue fringe.
                    if (b >= g && (b - r) >= 16) {
                        p[0] = static_cast<uchar>(rTarget);
                        p[1] = static_cast<uchar>(gTarget);
                        p[2] = static_cast<uchar>(bTarget);
                    }
                } else {
                    p[0] = static_cast<uchar>(rTarget);
                    p[1] = static_cast<uchar>(gTarget);
                    p[2] = static_cast<uchar>(bTarget);
                }
            }
        }

        const QByteArray png = encodePngRgba(img);
        if (!png.isEmpty()) {
            result.insert(name, png);
        }
    }
    return result;
}

QImage cover(const QImage &source, const QSize &size)
{
    if (source.isNull() || size.isEmpty()) {
        return QImage();
    }
    const QImage scaled = source.scaled(size, Qt::KeepAspectRatioByExpanding, Qt::SmoothTransformation);
    const int x = (scaled.width() - size.width()) / 2;
    const int y = (scaled.height() - size.height()) / 2;
    return scaled.copy(x, y, size.width(), size.height());
}

QByteArray encodeJpeg(const QImage &image)
{
    QByteArray data;
    QBuffer buffer(&data);
    buffer.open(QIODevice::WriteOnly);
    QImageWriter writer(&buffer, "jpeg");
    writer.setQuality(90);
    writer.setProgressiveScanWrite(false); // GRUB reads baseline JPEG only
    writer.setOptimizedWrite(false);
    // A fresh image: no text chunks or comments of the user's file reach /boot.
    QImage clean(image.size(), QImage::Format_RGB888);
    clean.fill(Qt::black);
    {
        QPainter painter(&clean);
        painter.drawImage(0, 0, image);
    }
    if (!writer.write(clean)) {
        return QByteArray();
    }
    return data;
}

bool looksLikeJpeg(const QByteArray &data)
{
    return data.size() > 4 && data.size() <= MaxImageBytes && static_cast<uchar>(data.at(0)) == 0xFF && static_cast<uchar>(data.at(1)) == 0xD8
        && static_cast<uchar>(data.at(2)) == 0xFF && static_cast<uchar>(data.at(data.size() - 2)) == 0xFF
        && static_cast<uchar>(data.at(data.size() - 1)) == 0xD9;
}

bool looksLikeSmallPng(const QByteArray &data)
{
    static constexpr uchar PngSig[8] = {0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A};
    if (data.size() < 8 + 12 || data.size() > MaxMenuArtBytes) {
        return false;
    }
    if (std::memcmp(data.constData(), PngSig, 8) != 0) {
        return false;
    }

    quint64 offset = 8;
    const quint64 total = static_cast<quint64>(data.size());
    bool seenIhdr = false;
    bool seenIdat = false;
    bool seenIend = false;

    while (offset < total) {
        if (total - offset < 12) {
            return false;
        }
        const auto *raw = reinterpret_cast<const uchar *>(data.constData() + offset);
        const quint32 len = qFromBigEndian<quint32>(raw);
        if (static_cast<quint64>(len) > total - offset - 12) {
            return false;
        }
        const char *type = reinterpret_cast<const char *>(raw + 4);
        const uchar *chunkData = raw + 8;

        if (!seenIhdr) {
            if (std::memcmp(type, "IHDR", 4) != 0 || len != 13) {
                return false;
            }
            const quint32 width = qFromBigEndian<quint32>(chunkData);
            const quint32 height = qFromBigEndian<quint32>(chunkData + 4);
            const uchar bitDepth = chunkData[8];
            const uchar colorType = chunkData[9];
            const uchar compression = chunkData[10];
            const uchar filter = chunkData[11];
            const uchar interlace = chunkData[12];
            if (width < 1 || width > MaxMenuArtDimension || height < 1 || height > MaxMenuArtDimension || bitDepth != 8 || colorType != 6
                || compression != 0 || filter != 0 || interlace != 0) {
                return false;
            }
            seenIhdr = true;
        } else if (std::memcmp(type, "IDAT", 4) == 0) {
            seenIdat = true;
        } else if (std::memcmp(type, "IEND", 4) == 0) {
            if (len != 0 || offset + 12 != total) {
                return false;
            }
            seenIend = true;
        } else if (std::memcmp(type, "sRGB", 4) != 0 && std::memcmp(type, "gAMA", 4) != 0 && std::memcmp(type, "pHYs", 4) != 0) {
            return false;
        }

        offset += 12 + static_cast<quint64>(len);
    }

    return seenIhdr && seenIdat && seenIend;
}
}
