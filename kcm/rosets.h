/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

#pragma once

#include <KQuickManagedConfigModule>

#include "rorcsettings.h"
#include "rosecondary.h"

class RoSettingsData;

class RoSettings : public KQuickManagedConfigModule
{
    Q_OBJECT

    Q_PROPERTY(RorcSettings *rorcSettings READ rorcSettings CONSTANT)
    Q_PROPERTY(RoSecondarySettings *roSecondarySettings READ roSecondarySettings CONSTANT)

public:
    RoSettings(QObject *parent, const KPluginMetaData &data);
    ~RoSettings() override;

    RorcSettings *rorcSettings() const;
    RoSecondarySettings *roSecondarySettings() const;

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
