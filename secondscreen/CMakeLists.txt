# SPDX-FileCopyrightText: 2026 Project Ro-ASD
# SPDX-License-Identifier: GPL-3.0-or-later

# KDED module: gives a newly connected screen the Ro panel and the main screen's wallpaper.

find_package(ECM REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH} ${CMAKE_MODULE_PATH})
include(KDEInstallDirs)
include(KDECMakeSettings)
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")

find_package(Qt6 REQUIRED COMPONENTS Core DBus Gui)
find_package(KF6 REQUIRED COMPONENTS Config CoreAddons DBusAddons)

set(CMAKE_AUTOMOC ON)

kcoreaddons_add_plugin(ro_second_screen SOURCES rosecondscreen.cpp INSTALL_NAMESPACE "kf6/kded")
target_link_libraries(ro_second_screen Qt6::DBus Qt6::Gui KF6::ConfigCore KF6::DBusAddons KF6::CoreAddons)
