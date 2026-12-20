# SPDX-FileCopyrightText: 2026 Project Ro-ASD
# SPDX-License-Identifier: GPL-3.0-or-later

# GRUB boot screen background (GitHub #54): shared code and the KAuth helper.

find_package(ECM REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH} ${CMAKE_MODULE_PATH})
include(KDEInstallDirs)
include(KDECMakeSettings)
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")

find_package(Qt6 REQUIRED COMPONENTS Core Gui)
find_package(KF6 REQUIRED COMPONENTS Auth Config)

set(CMAKE_AUTOMOC ON)

add_library(ro_bootscreen_common STATIC robootscreen.cpp)
set_target_properties(ro_bootscreen_common PROPERTIES POSITION_INDEPENDENT_CODE ON)
target_include_directories(ro_bootscreen_common PUBLIC ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(ro_bootscreen_common PUBLIC Qt6::Core Qt6::Gui)

# KAuth helper: org.projectro.bootscreen.apply (administrator)
add_executable(ro_bootscreen_helper helper.cpp)
target_link_libraries(ro_bootscreen_helper ro_bootscreen_common KF6::AuthCore KF6::ConfigCore)
kauth_install_helper_files(ro_bootscreen_helper org.projectro.bootscreen root)
kauth_install_actions(org.projectro.bootscreen org.projectro.bootscreen.actions)
install(TARGETS ro_bootscreen_helper DESTINATION ${KAUTH_HELPER_INSTALL_DIR})
