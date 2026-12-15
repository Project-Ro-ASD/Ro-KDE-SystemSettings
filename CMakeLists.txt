# SPDX-FileCopyrightText: 2026 Project Ro-ASD
# SPDX-License-Identifier: GPL-3.0-or-later

cmake_minimum_required(VERSION 3.20)
project(ro-kde-systemsettings VERSION 0.2.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Ro-ASD extends KDE System Settings only through public KDE extension points:
# a KCM plugin and a category desktop file. System Settings itself is not
# patched, wrapped or preloaded.
# Qt must be found before ECM's KDEInstallDirs so that the KCM is installed
# into Qt's plugin directory (lib64/qt6/plugins).
find_package(Qt6 REQUIRED COMPONENTS Core)

add_subdirectory(kcm)
