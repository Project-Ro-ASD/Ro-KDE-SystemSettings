# SPDX-FileCopyrightText: 2026 Project Ro-ASD
# SPDX-License-Identifier: GPL-3.0-or-later

# Login screen accent sync (GitHub #42): shared keys, KAuth helper and KDED module.

find_package(ECM REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH} ${CMAKE_MODULE_PATH})
include(KDEInstallDirs)
include(KDECMakeSettings)
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")

find_package(Qt6 REQUIRED COMPONENTS Core DBus Gui)
find_package(KF6 REQUIRED COMPONENTS Auth Config CoreAddons DBusAddons)

set(CMAKE_AUTOMOC ON)

add_library(ro_loginscreen_common STATIC roaccentkeys.cpp rowallpaper.cpp)
set_target_properties(ro_loginscreen_common PROPERTIES POSITION_INDEPENDENT_CODE ON)
target_include_directories(ro_loginscreen_common PUBLIC ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(ro_loginscreen_common PUBLIC Qt6::Core Qt6::Gui KF6::ConfigCore)

# KAuth helper: org.projectro.loginscreen.{save,syncaccent}
add_executable(ro_loginscreen_helper helper.cpp)
target_link_libraries(ro_loginscreen_helper ro_loginscreen_common KF6::AuthCore KF6::ConfigCore)
kauth_install_helper_files(ro_loginscreen_helper org.projectro.loginscreen root)
kauth_install_actions(org.projectro.loginscreen org.projectro.loginscreen.actions)
install(TARGETS ro_loginscreen_helper DESTINATION ${KAUTH_HELPER_INSTALL_DIR})

# KDED module: copies the accent colour to the login screen when it changes.
kcoreaddons_add_plugin(ro_login_accent SOURCES kded/roaccentsync.cpp INSTALL_NAMESPACE "kf6/kded")
target_link_libraries(ro_login_accent ro_loginscreen_common Qt6::DBus KF6::AuthCore KF6::ConfigCore KF6::DBusAddons KF6::CoreAddons)
