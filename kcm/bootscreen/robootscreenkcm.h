/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

#pragma once

#include <QColor>
#include <QImage>
#include <QUrl>

#include <KQuickConfigModule>

// "Boot Screen": background of the Ro GRUB theme (GitHub #54). The page makes the
// picture; the org.projectro.bootscreen KAuth helper writes it to /boot.
class RoBootScreenKcm : public KQuickConfigModule
{
    Q_OBJECT

    // "ro", "accent" or "custom"
    Q_PROPERTY(QString mode READ mode WRITE setMode NOTIFY changed)
    Q_PROPERTY(QUrl customImage READ customImage WRITE setCustomImage NOTIFY changed)
    Q_PROPERTY(QUrl preview READ preview NOTIFY previewChanged)
    Q_PROPERTY(QColor accentColor READ accentColor NOTIFY previewChanged)
    Q_PROPERTY(QUrl roIcon READ roIcon NOTIFY previewChanged)
    Q_PROPERTY(QUrl recoveryIcon READ recoveryIcon CONSTANT)
    Q_PROPERTY(QUrl uefiIcon READ uefiIcon CONSTANT)
    // A picture is chosen now or was applied before.
    Q_PROPERTY(bool hasCustomImage READ hasCustomImage NOTIFY changed)
    Q_PROPERTY(QSize screenSize READ screenSize CONSTANT)
    Q_PROPERTY(bool themeEnabled READ themeEnabled CONSTANT)
    Q_PROPERTY(bool accentOutdated READ accentOutdated NOTIFY changed)
    Q_PROPERTY(QString errorText READ errorText NOTIFY errorTextChanged)
    // The password dialog was closed or authorization refused (polkit reports both alike).
    Q_PROPERTY(bool notAuthorized READ notAuthorized NOTIFY errorTextChanged)

public:
    RoBootScreenKcm(QObject *parent, const KPluginMetaData &data);

    QString mode() const;
    void setMode(const QString &mode);
    QUrl customImage() const;
    void setCustomImage(const QUrl &url);
    QUrl preview() const;
    QColor accentColor() const;
    QUrl roIcon() const;
    QUrl recoveryIcon() const;
    QUrl uefiIcon() const;
    bool hasCustomImage() const;
    QSize screenSize() const;
    bool themeEnabled() const;
    bool accentOutdated() const;
    QString errorText() const;
    bool notAuthorized() const;

    // Applies the accent background again after the accent colour changed.
    Q_INVOKABLE void reapply();

public Q_SLOTS:
    void load() override;
    void save() override;
    void defaults() override;

Q_SIGNALS:
    void changed();
    void previewChanged();
    void errorTextChanged();

private:
    QColor currentAccent() const;
    QImage render() const;
    void updatePreview();
    void updateState();
    void setErrorText(const QString &text);

    QString m_mode = QStringLiteral("ro");
    QString m_savedMode = QStringLiteral("ro");
    QString m_savedAccent;
    QUrl m_customImage;
    bool m_dirty = false;
    QImage m_rendered;
    QColor m_previewAccent;
    QUrl m_preview;
    QUrl m_roIcon;
    int m_previewSerial = 0;
    QString m_errorText;
    bool m_notAuthorized = false;
};
