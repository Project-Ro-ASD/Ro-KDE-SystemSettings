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

// Ro lock screen options (~/.config/ro-plasma-loginrc [General], GitHub #50) with an
// optional live preview of the unsaved values (GitHub #49).
KCM.SimpleKCM {
    id: root

    readonly property var lock: kcm.roLockSettings
    readonly property bool opacityFollowsMenu: String(root.lock.quickSettingsOpacity).trim().toLowerCase() === "menu"
    readonly property int opacityValue: {
        const value = parseInt(root.lock.quickSettingsOpacity, 10);
        return isNaN(value) ? 30 : Math.max(20, Math.min(100, value));
    }

    // The same keys as the file; the preview feeds them to RoOptions.overrides.
    readonly property var previewOptions: ({
        "Card": root.lock.card,
        "StatusPosition": root.lock.statusPosition,
        "BatteryStyle": root.lock.batteryStyle,
        "ShowQuickSettings": root.lock.showQuickSettings,
        "QuickSettingsSliders": root.lock.quickSettingsSliders,
        "QuickSettingsOpacity": root.lock.quickSettingsOpacity,
        "ShowNotifications": root.lock.showNotifications,
        "NotificationPosition": root.lock.notificationPosition,
        "NotificationContent": root.lock.notificationContent
    })

    header: ColumnLayout {
        spacing: 0

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.smallSpacing
            position: Kirigami.InlineMessage.Position.Header
            visible: kcm.lockPreviewSource.toString() === ""
            type: Kirigami.MessageType.Information
            text: i18nc("@info", "The Ro lock screen is not installed; these settings take effect once it is.")
        }
    }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        // The preview sits above the form: Kirigami's form places a field that
        // starts hidden at a stale position when it is shown later.
        QQC2.Button {
            id: previewButton
            Layout.alignment: Qt.AlignHCenter
            visible: kcm.lockPreviewSource.toString() !== ""
            checkable: true
            icon.name: "view-preview"
            text: checked ? i18nc("@action:button", "Hide Preview") : i18nc("@action:button", "Show Preview")
        }

        PreviewFrame {
            Layout.alignment: Qt.AlignHCenter
            visible: previewButton.checked && previewButton.visible
            source: kcm.lockPreviewSource
            properties: ({
                "options": root.previewOptions,
                "wallpaper": kcm.lockWallpaper,
                "accent": Kirigami.Theme.highlightColor
            })
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true


            SettingCheckBox {
                Kirigami.FormData.label: i18nc("@label", "Sign-in area:")
                text: i18nc("@option:check", "Glass card behind the avatar and password field")
                settingName: "card"
            }

            SettingComboBox {
                Kirigami.FormData.label: i18nc("@label:listbox", "Status icons:")
                settingName: "statusPosition"
                model: [
                    { value: "bottom-right", text: i18nc("@item:inlistbox status icons position", "Bottom right") },
                    { value: "bottom-left", text: i18nc("@item:inlistbox status icons position", "Bottom left") },
                    { value: "top-right", text: i18nc("@item:inlistbox status icons position", "Top right") },
                    { value: "top-left", text: i18nc("@item:inlistbox status icons position", "Top left") },
                    { value: "clock", text: i18nc("@item:inlistbox status icons position", "Under the clock") }
                ]
            }

            SettingComboBox {
                Kirigami.FormData.label: i18nc("@label:listbox", "Battery icon:")
                settingName: "batteryStyle"
                model: [
                    { value: "vertical", text: i18nc("@item:inlistbox battery icon", "Vertical") },
                    { value: "horizontal", text: i18nc("@item:inlistbox battery icon", "Horizontal") }
                ]
            }

            Kirigami.Separator {
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: i18nc("@title:group", "Quick Settings")
            }

            SettingCheckBox {
                text: i18nc("@option:check", "Show the quick settings panel")
                settingName: "showQuickSettings"
            }

            SettingComboBox {
                Kirigami.FormData.label: i18nc("@label:listbox", "Sliders:")
                enabled: root.lock.showQuickSettings
                settingName: "quickSettingsSliders"
                model: [
                    { value: "bottom", text: i18nc("@item:inlistbox quick settings sliders", "Below the tiles") },
                    { value: "top", text: i18nc("@item:inlistbox quick settings sliders", "Above the tiles") }
                ]
            }

            RowLayout {
                Kirigami.FormData.label: i18nc("@label:slider", "Glass opacity:")
                enabled: root.lock.showQuickSettings
                spacing: Kirigami.Units.smallSpacing

                KCM.SettingStateBinding {
                    configObject: root.lock
                    settingName: "quickSettingsOpacity"
                }

                QQC2.Slider {
                    id: opacitySlider
                    Accessible.name: i18nc("@label:slider", "Glass opacity:")
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                    enabled: !root.opacityFollowsMenu
                    from: 20
                    to: 100
                    stepSize: 5
                    value: root.opacityValue
                    onMoved: root.lock.quickSettingsOpacity = String(Math.round(value))
                }
                QQC2.Label {
                    Layout.minimumWidth: Kirigami.Units.gridUnit * 2
                    enabled: !root.opacityFollowsMenu
                    text: i18nc("@label percentage", "%1%", Math.round(opacitySlider.value))
                }
            }

            QQC2.CheckBox {
                enabled: root.lock.showQuickSettings
                text: i18nc("@option:check", "Follow the menu opacity")
                checked: root.opacityFollowsMenu
                onToggled: root.lock.quickSettingsOpacity = checked ? "menu" : String(Math.round(opacitySlider.value))

                KCM.SettingStateBinding {
                    configObject: root.lock
                    settingName: "quickSettingsOpacity"
                }
            }

            Kirigami.Separator {
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: i18nc("@title:group", "Notifications")
            }

            SettingCheckBox {
                text: i18nc("@option:check", "Show notifications that arrive while locked")
                settingName: "showNotifications"
            }

            SettingComboBox {
                Kirigami.FormData.label: i18nc("@label:listbox", "Position:")
                enabled: root.lock.showNotifications
                settingName: "notificationPosition"
                model: [
                    { value: "right", text: i18nc("@item:inlistbox notification side", "Right") },
                    { value: "left", text: i18nc("@item:inlistbox notification side", "Left") }
                ]
            }

            SettingComboBox {
                Kirigami.FormData.label: i18nc("@label:listbox", "Content:")
                enabled: root.lock.showNotifications
                settingName: "notificationContent"
                model: [
                    { value: "hidden", text: i18nc("@item:inlistbox notification content", "Application only") },
                    { value: "summary", text: i18nc("@item:inlistbox notification content", "Title") },
                    { value: "full", text: i18nc("@item:inlistbox notification content", "Title and text") }
                ]
            }
        }

    }
    // A scaled live preview loaded from Ro-KDE-Plasma-Login (ui/preview).
    component PreviewFrame: Rectangle {
        id: frame

        property url source
        property var properties: ({})

        Layout.preferredWidth: Math.min(Kirigami.Units.gridUnit * 28, root.width - Kirigami.Units.gridUnit * 4)
        Layout.preferredHeight: Layout.preferredWidth * 10 / 16
        radius: Kirigami.Units.cornerRadius
        color: "black"
        clip: true

        Loader {
            id: previewLoader
            active: frame.visible
            source: frame.source
            onLoaded: {
                for (const key in frame.properties) {
                    item[key] = Qt.binding(() => frame.properties[key]);
                }
            }
            // The preview draws at its design size; scale it into the frame.
            transformOrigin: Item.TopLeft
            scale: item && item.implicitWidth > 0 ? frame.width / item.implicitWidth : 1
            enabled: false
        }

        QQC2.BusyIndicator {
            anchors.centerIn: parent
            running: previewLoader.status === Loader.Loading
            visible: running
        }
    }

    component SettingComboBox: QQC2.ComboBox {
        id: settingCombo

        required property string settingName
        readonly property var settingValue: root.lock[settingName]

        textRole: "text"
        valueRole: "value"
        Layout.minimumWidth: Kirigami.Units.gridUnit * 10
        currentIndex: count > 0 ? Math.max(0, indexOfValue(settingValue)) : -1
        onActivated: root.lock[settingName] = currentValue

        KCM.SettingStateBinding {
            configObject: root.lock
            settingName: settingCombo.settingName
        }
    }

    component SettingCheckBox: QQC2.CheckBox {
        id: settingCheck

        required property string settingName

        checked: root.lock[settingName]
        onToggled: root.lock[settingName] = checked

        KCM.SettingStateBinding {
            configObject: root.lock
            settingName: settingCheck.settingName
        }
    }
}
