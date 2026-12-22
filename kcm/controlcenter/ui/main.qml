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
        SettingComboBox {
            Kirigami.FormData.label: i18nc("@label:listbox", "Layout:")
            settingName: "layout"
            model: [
                { value: "tray", text: i18nc("@option:inlistbox control center layout", "Tray (no side tabs)") },
                { value: "ro", text: i18nc("@option:inlistbox control center layout", "Classic") },
                { value: "kartlar", text: i18nc("@option:inlistbox control center layout", "Tiles") },
                { value: "halka", text: i18nc("@option:inlistbox control center layout", "Ring") },
                { value: "sekmeler", text: i18nc("@option:inlistbox control center layout", "Panel") }
            ]
        }

        SettingComboBox {
            Kirigami.FormData.label: i18nc("@label:listbox", "Clicking the keyboard layout in the panel:")
            settingName: "keyboardClick"
            model: [
                { value: "switch", text: i18nc("@option:inlistbox keyboard layout click action", "Switches to the next layout") },
                { value: "page", text: i18nc("@option:inlistbox keyboard layout click action", "Opens the layout list") }
            ]
        }

        SettingComboBox {
            Kirigami.FormData.label: i18nc("@label:listbox", "Show desktop button in the panel:")
            settingName: "showDesktopIcon"
            model: [
                { value: "filled", text: i18nc("@option:inlistbox show desktop button icon", "Filled icon") },
                { value: "outline", text: i18nc("@option:inlistbox show desktop button icon", "Outline icon") }
            ]
        }

        QQC2.Button {
            Kirigami.FormData.label: i18nc("@label", "Tiles:")
            text: i18nc("@action:button", "Reset tile order")
            icon.name: "edit-reset"
            onClicked: kcm.resetTileOrder()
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
