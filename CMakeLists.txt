# SPDX-FileCopyrightText: 2026 Project Ro-ASD
# SPDX-License-Identifier: GPL-3.0-or-later

cmake_minimum_required(VERSION 3.20)
project(ro-kde-systemsettings VERSION 0.5.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Ro page: a KCM plugin and the Ro category (public KDE extension points).
# Ro skin: data for the Ro skin hook in Ro-ASD's plasma-systemsettings rebuild.
# Nothing here wraps, preloads or interposes System Settings.
# Qt must be found before ECM's KDEInstallDirs so that the KCM is installed
# into Qt's plugin directory (lib64/qt6/plugins).
find_package(Qt6 REQUIRED COMPONENTS Core)
include(GNUInstallDirs)

add_subdirectory(loginscreen)
add_subdirectory(bootscreen)
add_subdirectory(folderaccent)
add_subdirectory(secondscreen)
add_subdirectory(splashbackground)
add_subdirectory(kcm)

# Ro skin: the developer's System Settings screens, staged from
# overrides/qml/overrides.qrc with a manifest for the skin hook compiled into
# Ro-ASD's plasma-systemsettings rebuild (hook/, patches/systemsettings/).
find_package(Python3 REQUIRED COMPONENTS Interpreter)
file(GLOB_RECURSE RO_SKIN_INPUTS CONFIGURE_DEPENDS
    ${CMAKE_CURRENT_SOURCE_DIR}/overrides/*)
add_custom_command(
    OUTPUT ${CMAKE_CURRENT_BINARY_DIR}/skin/manifest.json
    COMMAND Python3::Interpreter ${CMAKE_CURRENT_SOURCE_DIR}/scripts/generate-skin.py ${CMAKE_CURRENT_BINARY_DIR}/skin
    DEPENDS ${RO_SKIN_INPUTS} ${CMAKE_CURRENT_SOURCE_DIR}/scripts/generate-skin.py
    COMMENT "Staging the Ro System Settings skin"
)
add_custom_target(ro_skin ALL DEPENDS ${CMAKE_CURRENT_BINARY_DIR}/skin/manifest.json)
# Phone Connection entry under Connections (System Settings external module).
# Ro icons for System Settings pages (Papirus style, hicolor so every icon theme finds them)
file(GLOB RO_SETTINGS_ICONS ${CMAKE_CURRENT_SOURCE_DIR}/icons/hicolor/scalable/apps/ro-settings-*.svg)
install(FILES ${RO_SETTINGS_ICONS} DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/scalable/apps)
install(FILES overrides/externalmodules/ro-kdeconnect.desktop
    DESTINATION ${CMAKE_INSTALL_DATADIR}/plasma/systemsettings/externalmodules
)
install(DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/skin/
    DESTINATION ${CMAKE_INSTALL_DATADIR}/ro-kde-systemsettings/skin
)
