/*
    SPDX-FileCopyrightText: 2026 Project Ro KDE
    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs as Dialogs
import org.kde.kcmutils as KCMUtils
import org.kde.kquickcontrols as KQuickAddons
import org.kde.kirigami as Kirigami

ColumnLayout {
    id: root
    spacing: Kirigami.Units.largeSpacing
    Layout.fillWidth: true

    Dialogs.FileDialog {
        id: fileDialog
        title: i18nc("@title:window dialog", "Please choose a sound file")
        nameFilters: [i18n("Sound files (*.ogg *.oga *.wav)")]
        onAccepted: {
            kcm.bellSettings.customBellFile = fileDialog.selectedFile
        }
    }

    QQC2.ButtonGroup {
        id: visualBellGroup
    }

    // ==========================================
    // 1. Sesli Sistem Zili
    // ==========================================
    Kirigami.Heading {
        level: 4
        text: i18nc("@title:group", "Audible System Bell")
        font.weight: Font.DemiBold
        Layout.leftMargin: Kirigami.Units.smallSpacing
    }

    Rectangle {
        Layout.fillWidth: true
        radius: 12
        Kirigami.Theme.inherit: false
        Kirigami.Theme.colorSet: Kirigami.Theme.View
        color: Kirigami.Theme.backgroundColor
        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)
        border.width: 1
        implicitHeight: audibleCol.implicitHeight + Kirigami.Units.largeSpacing * 2

        ColumnLayout {
            id: audibleCol
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Kirigami.Units.largeSpacing
            }
            spacing: Kirigami.Units.mediumSpacing

            // Row 1: Sesli Zil Aç/Kapat
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@label prefix for checkbox", "Audible bell:")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Play the system sound for alerts and notifications")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.Switch {
                    checked: kcm.bellSettings.systemBell
                    onToggled: kcm.bellSettings.systemBell = checked

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.bellSettings
                        settingName: "SystemBell"
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.bellSettings.systemBell
            }

            // Row 2: Özel Ses Dosyası
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.bellSettings.systemBell

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:check", "Custom Bell Sound")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Use a custom sound file instead of the default beep")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.CheckBox {
                    id: customBellCheck
                    checked: kcm.bellSettings.customBell
                    onToggled: kcm.bellSettings.customBell = checked

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.bellSettings
                        settingName: "CustomBell"
                        extraEnabledConditions: kcm.bellSettings.systemBell
                    }
                }

                QQC2.TextField {
                    id: bellFileText
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                    enabled: customBellCheck.checked
                    text: kcm.bellSettings.customBellFile
                    onEditingFinished: kcm.bellSettings.customBellFile = text

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.bellSettings
                        settingName: "CustomBellFile"
                        extraEnabledConditions: kcm.bellSettings.customBell
                    }
                }

                QQC2.Button {
                    icon.name: "folder"
                    enabled: customBellCheck.checked
                    onClicked: fileDialog.open()
                }
            }
        }
    }

    // ==========================================
    // 2. Görsel Sistem Zili
    // ==========================================
    Kirigami.Heading {
        level: 4
        text: i18nc("@title:group", "Visual System Bell")
        font.weight: Font.DemiBold
        Layout.leftMargin: Kirigami.Units.smallSpacing
    }

    Rectangle {
        Layout.fillWidth: true
        radius: 12
        Kirigami.Theme.inherit: false
        Kirigami.Theme.colorSet: Kirigami.Theme.View
        color: Kirigami.Theme.backgroundColor
        border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)
        border.width: 1
        implicitHeight: visualCol.implicitHeight + Kirigami.Units.largeSpacing * 2

        ColumnLayout {
            id: visualCol
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Kirigami.Units.largeSpacing
            }
            spacing: Kirigami.Units.mediumSpacing

            // Row 1: Görsel Zil Aç/Kapat
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@label prefix for checkbox", "Visual bell:")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Flash the screen when the system bell rings")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.Switch {
                    checked: kcm.bellSettings.visibleBell
                    onToggled: kcm.bellSettings.visibleBell = checked

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.bellSettings
                        settingName: "VisibleBell"
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.bellSettings.visibleBell
            }

            // Row 2: Ekranı Tersine Çevir
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.bellSettings.visibleBell

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:radio Invert screen colors when a system bell is rung", "Invert screen colors")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Briefly inverts the colors of the whole screen when the bell rings")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.RadioButton {
                    id: invertRadio
                    QQC2.ButtonGroup.group: visualBellGroup
                    checked: kcm.bellSettings.invertScreen
                    onToggled: kcm.bellSettings.invertScreen = checked

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.bellSettings
                        settingName: "InvertScreen"
                        extraEnabledConditions: kcm.bellSettings.visibleBell
                    }

                    indicator: Rectangle {
                        implicitWidth: 20
                        implicitHeight: 20
                        radius: 10
                        color: invertRadio.checked ? Kirigami.Theme.highlightColor : Kirigami.Theme.backgroundColor
                        border.color: invertRadio.checked ? Kirigami.Theme.highlightColor : (invertRadio.hovered ? Kirigami.Theme.highlightColor : Kirigami.Theme.disabledTextColor)
                        border.width: invertRadio.checked ? 0 : 1.5

                        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
                        Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 8
                            height: 8
                            radius: 4
                            color: Kirigami.Theme.highlightedTextColor
                            opacity: invertRadio.checked ? 1.0 : 0.0
                            scale: invertRadio.checked ? 1.0 : 0.3

                            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                            Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutBack } }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.bellSettings.visibleBell
            }

            // Row 3: Ekranı Yanıp Söndür
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.bellSettings.visibleBell

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@option:radio Flash screen when a system bell is rung", "Flash screen")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("Flashes the screen with the chosen color when the bell rings")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                KQuickAddons.ColorButton {
                    color: kcm.bellSettings.visibleBellColor
                    onAccepted: col => kcm.bellSettings.visibleBellColor = col

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.bellSettings
                        settingName: "VisibleBellColor"
                    }
                }

                QQC2.RadioButton {
                    id: flashRadio
                    QQC2.ButtonGroup.group: visualBellGroup
                    checked: !kcm.bellSettings.invertScreen
                    onToggled: kcm.bellSettings.invertScreen = !checked

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.bellSettings
                        settingName: "InvertScreen"
                    }

                    indicator: Rectangle {
                        implicitWidth: 20
                        implicitHeight: 20
                        radius: 10
                        color: flashRadio.checked ? Kirigami.Theme.highlightColor : Kirigami.Theme.backgroundColor
                        border.color: flashRadio.checked ? Kirigami.Theme.highlightColor : (flashRadio.hovered ? Kirigami.Theme.highlightColor : Kirigami.Theme.disabledTextColor)
                        border.width: flashRadio.checked ? 0 : 1.5

                        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
                        Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 8
                            height: 8
                            radius: 4
                            color: Kirigami.Theme.highlightedTextColor
                            opacity: flashRadio.checked ? 1.0 : 0.0
                            scale: flashRadio.checked ? 1.0 : 0.3

                            Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                            Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutBack } }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                visible: kcm.bellSettings.visibleBell
            }

            // Row 4: Efekt Süresi
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing
                visible: kcm.bellSettings.visibleBell

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    QQC2.Label {
                        text: i18nc("@label:spinbox", "Visual Bell Duration")
                        font.weight: Font.DemiBold
                    }
                    QQC2.Label {
                        text: i18n("How long the effect stays on screen (ms)")
                        font: Kirigami.Theme.smallFont
                        opacity: 0.75
                    }
                }

                QQC2.SpinBox {
                    from: 100
                    to: 2000
                    stepSize: 50
                    value: kcm.bellSettings.visibleBellPause
                    textFromValue: val => val + " ms"
                    onValueModified: kcm.bellSettings.visibleBellPause = value

                    KCMUtils.SettingStateBinding {
                        configObject: kcm.bellSettings
                        settingName: "VisibleBellPause"
                        extraEnabledConditions: kcm.bellSettings.visibleBell
                    }
                }
            }
        }
    }
}
