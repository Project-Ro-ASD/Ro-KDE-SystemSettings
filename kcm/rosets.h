/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

#pragma once

#include <KQuickManagedConfigModule>

#include "rorcsettings.h"
#include "rolock.h"
#include "rosecondary.h"

#include <QUrl>

class RoSettingsData;

class RoSettings : public KQuickManagedConfigModule
{
    Q_OBJECT

    Q_PROPERTY(RorcSettings *rorcSettings READ rorcSettings CONSTANT)
    Q_PROPERTY(RoSecondarySettings *roSecondarySettings READ roSecondarySettings CONSTANT)
    Q_PROPERTY(RoLockSettings *roLockSettings READ roLockSettings CONSTANT)
    // Lock screen preview (Ro-KDE-Plasma-Login ui/preview); empty when not installed.
    Q_PROPERTY(QUrl lockPreviewSource READ lockPreviewSource CONSTANT)
    Q_PROPERTY(QUrl lockWallpaper READ lockWallpaper CONSTANT)

public:
    RoSettings(QObject *parent, const KPluginMetaData &data);
    ~RoSettings() override;

    RorcSettings *rorcSettings() const;
    RoSecondarySettings *roSecondarySettings() const;
    RoLockSettings *roLockSettings() const;
    QUrl lockPreviewSource() const;
    QUrl lockWallpaper() const;

    Q_INVOKABLE void resetTileOrder();

public Q_SLOTS:
    void load() override;
    void save() override;

private:
    void runPlasmaScript(const QString &script);
    QString widgetConfigScript() const;
    QString resetTileOrderScript() const;

    RoSettingsData *const m_data;
    QString m_lastSavedSecondaryColor;
};
