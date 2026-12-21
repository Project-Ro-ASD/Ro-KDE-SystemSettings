# SPDX-FileCopyrightText: 2026 Project Ro-ASD
# SPDX-License-Identifier: GPL-3.0-or-later

# KDED module: prepares the blurred wallpaper and accent-coloured logo for the
# Ro login splash screen.

find_package(ECM REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH} ${CMAKE_MODULE_PATH})
include(KDEInstallDirs)
include(KDECMakeSettings)
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")

find_package(Qt6 REQUIRED COMPONENTS Core Gui DBus)
find_package(KF6 REQUIRED COMPONENTS Config CoreAddons DBusAddons)

set(CMAKE_AUTOMOC ON)

kcoreaddons_add_plugin(ro_splash_background
    SOURCES rosplashbackground.cpp splashimages.cpp
    INSTALL_NAMESPACE "kf6/kded")
target_link_libraries(ro_splash_background
    Qt6::Core Qt6::Gui Qt6::DBus KF6::ConfigCore KF6::DBusAddons KF6::CoreAddons)
