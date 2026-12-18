/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: root

    Kirigami.FormLayout {
        QQC2.TextField {
            Kirigami.FormData.label: i18nc("@label:textbox", "Button label:")
            placeholderText: i18nc("@info:placeholder", "No label")
            text: kcm.rorcSettings.menuLabel
            onTextEdited: kcm.rorcSettings.menuLabel = text

            KCM.SettingStateBinding {
                configObject: kcm.rorcSettings
                settingName: "menuLabel"
            }
        }

        SettingComboBox {
            Kirigami.FormData.label: i18nc("@label:listbox", "Application name format:")
            settingName: "appNameFormat"
            model: [
                { value: 0, text: i18nc("@option:inlistbox application name format", "Name only") },
                { value: 1, text: i18nc("@option:inlistbox application name format", "Generic name only") },
                { value: 2, text: i18nc("@option:inlistbox application name format", "Name (generic)") },
                { value: 3, text: i18nc("@option:inlistbox application name format", "Generic (name)") }
            ]
        }

        SettingComboBox {
            Kirigami.FormData.label: i18nc("@label:listbox", "Favorites display:")
            settingName: "favoritesDisplay"
            model: [
                { value: 0, text: i18nc("@option:inlistbox display mode", "Grid") },
                { value: 1, text: i18nc("@option:inlistbox display mode", "List") }
            ]
        }

        SettingComboBox {
            Kirigami.FormData.label: i18nc("@label:listbox", "Applications display:")
            settingName: "applicationsDisplay"
            model: [
                { value: 0, text: i18nc("@option:inlistbox display mode", "Grid") },
                { value: 1, text: i18nc("@option:inlistbox display mode", "List") }
            ]
        }

        SettingComboBox {
            Kirigami.FormData.label: i18nc("@label:listbox", "Footer actions:")
            settingName: "primaryActions"
            model: [
                { value: 0, text: i18nc("@option:inlistbox footer actions", "Power") },
                { value: 1, text: i18nc("@option:inlistbox footer actions", "Session") },
                { value: 2, text: i18nc("@option:inlistbox footer actions", "Custom") },
                { value: 3, text: i18nc("@option:inlistbox footer actions", "Power and session") }
            ]
        }

        Item {
            Kirigami.FormData.isSection: true
        }

        SettingCheckBox {
            Kirigami.FormData.label: i18nc("@label", "Behavior:")
            text: i18nc("@option:check", "Sort alphabetically")
            settingName: "alphaSort"
        }
        SettingCheckBox {
            text: i18nc("@option:check", "Compact mode")
            settingName: "compactMode"
        }
        SettingCheckBox {
            text: i18nc("@option:check", "Switch category on hover")
            settingName: "switchCategoryOnHover"
        }
        SettingCheckBox {
            text: i18nc("@option:check", "Show recent files")
            settingName: "showRecentFiles"
        }
        SettingCheckBox {
            text: i18nc("@option:check", "Highlight newly installed applications")
            settingName: "highlightNewlyInstalledApps"
        }
        SettingCheckBox {
            text: i18nc("@option:check", "Swap panes")
            settingName: "paneSwap"
        }
        SettingCheckBox {
            text: i18nc("@option:check", "Show action button captions")
            settingName: "showActionButtonCaptions"
        }
    }

    // A combo box for one rorc key: follows the setting (also after Defaults
    // and Reset) and shows the KCM default indicator.
    component SettingComboBox: QQC2.ComboBox {
        id: settingCombo

        required property string settingName
        readonly property var settingValue: kcm.rorcSettings[settingName]

        textRole: "text"
        valueRole: "value"
        currentIndex: count > 0 ? Math.max(0, indexOfValue(settingValue)) : -1
        onActivated: kcm.rorcSettings[settingName] = currentValue

        KCM.SettingStateBinding {
            configObject: kcm.rorcSettings
            settingName: settingCombo.settingName
        }
    }

    component SettingCheckBox: QQC2.CheckBox {
        id: settingCheck

        required property string settingName

        checked: kcm.rorcSettings[settingName]
        onToggled: kcm.rorcSettings[settingName] = checked

        KCM.SettingStateBinding {
            configObject: kcm.rorcSettings
            settingName: settingCheck.settingName
        }
    }
}
