/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD
    SPDX-License-Identifier: GPL-2.0-or-later

    Ro skin hook for KDE System Settings.

    Compiled into Ro-ASD's rebuild of plasma-systemsettings (see
    patches/systemsettings/). It is inert unless the ro-kde-systemsettings
    package installs a skin manifest. Only public Qt/KDE API is used: a
    QQmlAbstractUrlInterceptor on System Settings' own QML engine, KI18n domain
    locale directories, an application style sheet and an extra category
    search directory. Every override group carries the upstream versions it was
    validated against; a group whose versions do not match the running system
    stays inactive and the stock KDE screen is shown instead.
*/

#pragma once

#include <KPluginMetaData>
#include <QList>
#include <QString>
#include <QStringList>

class KCModule;
class QQmlEngine;

namespace RoSkin
{
// Bumped when the manifest contract changes; the RPM provides
// ro-systemsettings-skin-hook(N) so the skin package can require it.
// 2: placement entries may set "icon" and may leave "parent" out.
inline constexpr int HookVersion = 2;

// Default manifest location; RO_SYSTEMSETTINGS_SKIN_MANIFEST overrides it
// (used by tests). RO_SYSTEMSETTINGS_SKIN=0 disables the skin entirely.
inline constexpr const char *DefaultManifest = "/usr/share/ro-kde-systemsettings/skin/manifest.json";

// Call once in main(), before any i18n() call, with the version System
// Settings was built from (PROJECT_VERSION). Reads the manifest, decides which
// groups match the running versions and binds the Ro translation catalogs.
void init(const QString &plasmaVersion);

// Call right after System Settings creates its QML engine: installs the URL
// interceptor for active groups and the Ro style sheet.
void install(QQmlEngine *engine);

// Call after a page is loaded: removes the file selector it added to the
// engine. The interceptor from install() does the same work and remembers it.
void dropPageSelectors(QQmlEngine *engine);

// Lifts the application style sheet while a page is built and puts it back when
// it goes out of scope. With an application style sheet Qt restyles the whole
// subtree each time a widget gets a new parent; pages that move many widgets
// around while loading (kcm_networkmanagement) spend most of their time on it.
// Only for the modules in the manifest's "stylesheet.holdFor"; others do not change.
class StyleHold
{
public:
    explicit StyleHold(const QString &pluginId);
    ~StyleHold();
    Q_DISABLE_COPY_MOVE(StyleHold)

private:
    QString m_sheet;
};

// How many left pages stay built, or 0 if this one must be closed: the skin
// has no "pages" part, names the module in "pages.except", the module is not a
// QML page on System Settings' own engine, or the user left it inside a
// subpage (a new visit starts at the first page).
int keptPages(KCModule *module);

// Reads the settings of a kept page again. Not with KCModule::load(): for QML
// pages that marks the page as "not at defaults" until the user changes
// something.
void returnToPage(KCModule *module);

// Extra category directories, searched before the stock ones.
QStringList categoryDirs();

// Ro placement of modules: returns the list with the parent category, weight
// and icon of the modules named in the manifest's "placement" part replaced.
// Unchanged when the skin or that part is inactive.
QList<KPluginMetaData> placeModules(QList<KPluginMetaData> modules);
}
