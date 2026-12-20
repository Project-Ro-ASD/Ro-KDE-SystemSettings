/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

#pragma once

#include <QString>
#include <QVariantMap>

class KConfig;

// The accent part of a colour scheme: the only kdeglobals keys the login screen
// helper may write into the greeter's kdeglobals (GitHub #42).
namespace RoAccentKeys
{
// Map keys are "<group>/<key>", e.g. "Colors:View/DecorationFocus"; values "r,g,b".
using ColorMap = QVariantMap;

// True when <group>/<key> is an accent-derived colour key.
bool isAllowed(const QString &group, const QString &key);

// True for "r,g,b" or "r,g,b,a" with every part 0..255.
bool isColorValue(const QString &value);

// Splits "group/key" (groups may contain "][" for nested groups, never "/").
bool splitKey(const QString &mapKey, QString *group, QString *key);

// The accent-derived colours of a kdeglobals file, only allowed keys.
ColorMap readColors(const KConfig &config);

// Same as readColors for the current user's kdeglobals.
ColorMap currentUserColors();

// Stable digest of a colour map, used to skip repeated synchronisation.
QString digest(const ColorMap &colors);

// Paths and keys shared by the KCM, the helper and the KDED module.
// Ro login screen choices made in System Settings (read by the KCM and the KDED module).
inline constexpr const char *SystemOptionsFile = "/etc/xdg/ro-login-screenrc";
inline constexpr const char *GreeterGroup = "Greeter";
inline constexpr const char *HelperId = "org.projectro.loginscreen";
inline constexpr const char *SaveAction = "org.projectro.loginscreen.save";
inline constexpr const char *SyncAction = "org.projectro.loginscreen.syncaccent";

// Whether the greeter follows the accent colour (system-wide, default on).
bool followAccentEnabled();
}
