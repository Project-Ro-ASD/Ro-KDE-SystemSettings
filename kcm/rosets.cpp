/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

#include "rosets.h"

#include "rorcsettings.h"
#include "rosdata.h"
#include "rolock.h"
#include "rosecondary.h"
#include "rowallpaper.h"

#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCall>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>

#include <KConfigGroup>
#include <KSharedConfig>

#include <qqml.h>

using namespace Qt::StringLiterals;

RoSettings::RoSettings(QObject *parent, const KPluginMetaData &data)
    : KQuickManagedConfigModule(parent, data)
    , m_data(new RoSettingsData(this))
    , m_lastSavedSecondaryColor(roSecondarySettings()->secondaryColor())
{
    const auto uri = "org.kde.private.kcm_ro_settings";
    qmlRegisterAnonymousType<RorcSettings>(uri, 1);
    qmlRegisterAnonymousType<RoSecondarySettings>(uri, 1);
    qmlRegisterAnonymousType<RoLockSettings>(uri, 1);
}

RoSettings::~RoSettings() = default;

RorcSettings *RoSettings::rorcSettings() const
{
    return m_data->rorcSettings();
}

RoSecondarySettings *RoSettings::roSecondarySettings() const
{
    return m_data->roSecondarySettings();
}

RoLockSettings *RoSettings::roLockSettings() const
{
    return m_data->roLockSettings();
}

QUrl RoSettings::lockPreviewSource() const
{
    const QString path = u"/usr/share/ro-plasma-login/preview/LockScreenPreview.qml"_s;
    return QFile::exists(path) ? QUrl::fromLocalFile(path) : QUrl();
}

QUrl RoSettings::lockWallpaper() const
{
    return RoWallpaper::lockScreenWallpaper();
}

void RoSettings::load()
{
    KQuickManagedConfigModule::load();
    m_lastSavedSecondaryColor = roSecondarySettings()->secondaryColor();
}

void RoSettings::save()
{
    const QString secondaryColor = roSecondarySettings()->secondaryColor();

    KQuickManagedConfigModule::save();

    if (secondaryColor != m_lastSavedSecondaryColor) {
        const KSharedConfigPtr globals = KSharedConfig::openConfig(u"kdeglobals"_s);
        globals->reparseConfiguration();
        KConfigGroup ro(globals, u"Ro"_s);
        if (secondaryColor == u"accent"_s) {
            ro.deleteEntry("SecondaryColor", KConfig::Notify);
        } else {
            ro.writeEntry("SecondaryColor", secondaryColor, KConfig::Notify);
        }
        globals->sync();

        auto message = QDBusMessage::createSignal(u"/KGlobalSettings"_s, u"org.kde.KGlobalSettings"_s, u"notifyChange"_s);
        message << 0 << 0;
        QDBusConnection::sessionBus().send(message);

        m_lastSavedSecondaryColor = secondaryColor;
    }

    runPlasmaScript(widgetConfigScript());
}

void RoSettings::resetTileOrder()
{
    runPlasmaScript(resetTileOrderScript());
}

void RoSettings::runPlasmaScript(const QString &script)
{
    auto message = QDBusMessage::createMethodCall(u"org.kde.plasmashell"_s,
                                                  u"/PlasmaShell"_s,
                                                  u"org.kde.PlasmaShell"_s,
                                                  u"evaluateScript"_s);
    message << script;
    // plasmashell may not be running; the call is deliberately not blocking.
    QDBusConnection::sessionBus().asyncCall(message);
}

QString RoSettings::widgetConfigScript() const
{
    QJsonObject launcher;
    launcher.insert(u"layout"_s, rorcSettings()->launcherLayout());
    launcher.insert(u"menuLabel"_s, rorcSettings()->menuLabel());
    launcher.insert(u"appNameFormat"_s, rorcSettings()->appNameFormat());
    launcher.insert(u"favoritesDisplay"_s, rorcSettings()->favoritesDisplay());
    launcher.insert(u"applicationsDisplay"_s, rorcSettings()->applicationsDisplay());
    launcher.insert(u"alphaSort"_s, rorcSettings()->alphaSort());
    launcher.insert(u"compactMode"_s, rorcSettings()->compactMode());
    launcher.insert(u"switchCategoryOnHover"_s, rorcSettings()->switchCategoryOnHover());
    launcher.insert(u"showRecentFiles"_s, rorcSettings()->showRecentFiles());
    launcher.insert(u"highlightNewlyInstalledApps"_s, rorcSettings()->highlightNewlyInstalledApps());
    launcher.insert(u"paneSwap"_s, rorcSettings()->paneSwap());
    launcher.insert(u"primaryActions"_s, rorcSettings()->primaryActions());
    launcher.insert(u"showActionButtonCaptions"_s, rorcSettings()->showActionButtonCaptions());

    QJsonObject weather;
    weather.insert(u"source"_s, rorcSettings()->source());
    weather.insert(u"temperatureUnit"_s, rorcSettings()->temperatureUnit());

    QJsonObject controlCenter;
    controlCenter.insert(u"layout"_s, rorcSettings()->layout());

    QJsonObject clock;
    clock.insert(u"use24hFormat"_s, rorcSettings()->use24hFormat());
    clock.insert(u"showSeconds"_s, rorcSettings()->showSeconds());
    clock.insert(u"showDate"_s, rorcSettings()->showDate());
    clock.insert(u"firstDayOfWeek"_s, rorcSettings()->firstDayOfWeek());
    clock.insert(u"worldClockZones"_s, QJsonArray::fromStringList(rorcSettings()->worldClockZones()));

    QJsonObject configs;
    configs.insert(u"org.ro.launcher"_s, launcher);
    configs.insert(u"org.ro.weather"_s, weather);
    configs.insert(u"org.ro.controlcenter"_s, controlCenter);
    configs.insert(u"org.ro.clock"_s, clock);

    // Plasma's own Show Desktop widget has no icon chooser; the outline icon comes from ro-theme.
    const QString showDesktopIcon = rorcSettings()->showDesktopIcon() == u"outline"_s ? u"show-desktop-symbolic"_s : u"show-desktop"_s;

    const QString json = QString::fromUtf8(QJsonDocument(configs).toJson(QJsonDocument::Compact));

    return QStringLiteral(
               "const configs = %1;\n"
               "const showDesktopIcon = \"%2\";\n"
               "const showDesktopIcons = [\"\", \"user-desktop\", \"user-desktop-symbolic\", \"show-desktop\", \"show-desktop-symbolic\"];\n"
               "function applyToWidget(widget) {\n"
               "    if (widget.type === \"org.kde.plasma.showdesktop\") {\n"
               "        widget.currentConfigGroup = [\"General\"];\n"
               "        // An icon that someone set by hand stays.\n"
               "        if (showDesktopIcons.includes(widget.readConfig(\"icon\", \"\"))) {\n"
               "            widget.writeConfig(\"icon\", showDesktopIcon);\n"
               "        }\n"
               "        return;\n"
               "    }\n"
               "    const values = configs[widget.type];\n"
               "    if (!values) {\n"
               "        return;\n"
               "    }\n"
               "    widget.currentConfigGroup = [\"General\"];\n"
               "    for (const key in values) {\n"
               "        widget.writeConfig(key, values[key]);\n"
               "    }\n"
               "}\n"
               "for (const panel of panels()) {\n"
               "    for (const widget of panel.widgets()) {\n"
               "        applyToWidget(widget);\n"
               "    }\n"
               "}\n"
               "for (const desktop of desktops()) {\n"
               "    for (const widget of desktop.widgets()) {\n"
               "        applyToWidget(widget);\n"
               "    }\n"
               "}\n")
        .arg(json, showDesktopIcon);
}

QString RoSettings::resetTileOrderScript() const
{
    const QJsonArray tileOrder = QJsonArray::fromStringList(
        {u"wifi"_s, u"bluetooth"_s, u"dnd"_s, u"gece"_s, u"tema"_s, u"klavye"_s, u"ucak"_s});
    const QJsonArray tileHidden;

    const QString order = QString::fromUtf8(QJsonDocument(tileOrder).toJson(QJsonDocument::Compact));
    const QString hidden = QString::fromUtf8(QJsonDocument(tileHidden).toJson(QJsonDocument::Compact));

    return QStringLiteral(
               "const tileOrder = %1;\n"
               "const tileHidden = %2;\n"
               "for (const panel of panels()) {\n"
               "    for (const widget of panel.widgets()) {\n"
               "        if (widget.type !== \"org.ro.controlcenter\") {\n"
               "            continue;\n"
               "        }\n"
               "        widget.currentConfigGroup = [\"General\"];\n"
               "        widget.writeConfig(\"tileOrder\", tileOrder);\n"
               "        widget.writeConfig(\"tileHidden\", tileHidden);\n"
               "    }\n"
               "}\n"
               "for (const desktop of desktops()) {\n"
               "    for (const widget of desktop.widgets()) {\n"
               "        if (widget.type !== \"org.ro.controlcenter\") {\n"
               "            continue;\n"
               "        }\n"
               "        widget.currentConfigGroup = [\"General\"];\n"
               "        widget.writeConfig(\"tileOrder\", tileOrder);\n"
               "        widget.writeConfig(\"tileHidden\", tileHidden);\n"
               "    }\n"
               "}\n")
        .arg(order, hidden);
}

