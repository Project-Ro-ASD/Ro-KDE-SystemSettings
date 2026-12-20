/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

#include "robootscreen.h"

#include <QBuffer>
#include <QFile>
#include <QImageWriter>
#include <QPainter>
#include <QRegularExpression>
#include <QtMath>

using namespace Qt::StringLiterals;

namespace RoBootScreen
{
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

static float hue2rgb(float p, float q, float t)
{
    if (t < 0.0f) {
        t += 1.0f;
    }
    if (t > 1.0f) {
        t -= 1.0f;
    }
    if (t < 1.0f / 6.0f) {
        return p + (q - p) * 6.0f * t;
    }
    if (t < 0.5f) {
        return q;
    }
    if (t < 2.0f / 3.0f) {
        return p + (q - p) * (2.0f / 3.0f - t) * 6.0f;
    }
    return p;
}

QImage tinted(const QImage &source, const QColor &accent)
{
    QImage image = source.convertToFormat(QImage::Format_RGB32);
    const float h = qMax(0.0f, accent.hslHueF());
    const float s = accent.hslSaturationF();
    const float hueDeg = h * 360.0f;
    const float warm = 1.0f - 0.45f * std::exp(-std::pow((hueDeg - 50.0f) / 25.0f, 2.0f));

    // One entry per grey level: the ramp only depends on luminance.
    QRgb ramp[256];
    for (int i = 0; i < 256; ++i) {
        const float t = qBound(0.0f, (i / 255.0f - 0.04f) / (0.96f - 0.04f), 1.0f);
        const float L = qBound(0.0f, 0.07f + 0.46f * std::pow(t, 1.1f), 1.0f);
        const float S = qBound(0.0f, s * (0.08f + 0.30f * std::pow(t, 1.4f)) * (warm + (1.0f - warm) * t), 1.0f);
        float r = L;
        float g = L;
        float b = L;
        if (S > 1e-6f) {
            const float q = L < 0.5f ? L * (1.0f + S) : L + S - L * S;
            const float p = 2.0f * L - q;
            r = hue2rgb(p, q, h + 1.0f / 3.0f);
            g = hue2rgb(p, q, h);
            b = hue2rgb(p, q, h - 1.0f / 3.0f);
        }
        ramp[i] = qRgb(qRound(r * 255.0f), qRound(g * 255.0f), qRound(b * 255.0f));
    }

    for (int y = 0; y < image.height(); ++y) {
        auto *line = reinterpret_cast<QRgb *>(image.scanLine(y));
        for (int x = 0; x < image.width(); ++x) {
            line[x] = ramp[qGray(line[x])];
        }
    }
    return image;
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
}
