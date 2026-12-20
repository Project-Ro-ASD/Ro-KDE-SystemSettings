/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

#pragma once

#include <KQuickConfigModule>

// "Login Screen Appearance": accent colour, wallpaper tint and glass card of the
// Ro login greeter (GitHub #42). The values are system-wide and saved by the
// org.projectro.loginscreen KAuth helper.
class RoLoginScreen : public KQuickConfigModule
{
    Q_OBJECT

    Q_PROPERTY(bool followAccent READ followAccent WRITE setFollowAccent NOTIFY changed)
    Q_PROPERTY(bool tintWallpaper READ tintWallpaper WRITE setTintWallpaper NOTIFY changed)
    Q_PROPERTY(bool card READ card WRITE setCard NOTIFY changed)
    Q_PROPERTY(bool greeterInstalled READ greeterInstalled CONSTANT)
    Q_PROPERTY(QUrl previewSource READ previewSource CONSTANT)
    Q_PROPERTY(QUrl wallpaper READ wallpaper CONSTANT)
    Q_PROPERTY(QString errorText READ errorText NOTIFY errorTextChanged)
    // The password dialog was closed or authorization refused (polkit reports both alike).
    Q_PROPERTY(bool notAuthorized READ notAuthorized NOTIFY errorTextChanged)

public:
    RoLoginScreen(QObject *parent, const KPluginMetaData &data);

    bool followAccent() const;
    void setFollowAccent(bool value);
    bool tintWallpaper() const;
    void setTintWallpaper(bool value);
    bool card() const;
    void setCard(bool value);
    bool greeterInstalled() const;
    QUrl previewSource() const;
    QUrl wallpaper() const;
    QString errorText() const;
    bool notAuthorized() const;

public Q_SLOTS:
    void load() override;
    void save() override;
    void defaults() override;

Q_SIGNALS:
    void changed();
    void errorTextChanged();

private:
    struct Values {
        bool followAccent = true;
        bool tintWallpaper = false;
        bool card = false;
        bool operator==(const Values &other) const
        {
            return followAccent == other.followAccent && tintWallpaper == other.tintWallpaper && card == other.card;
        }
    };
    void setValues(const Values &values);
    void updateState();
    void setErrorText(const QString &text);

    Values m_saved;
    Values m_current;
    QString m_errorText;
    bool m_notAuthorized = false;
};
