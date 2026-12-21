/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs as QtDialogs
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

// GRUB boot screen background (GitHub #54). Apply asks for the administrator password.
KCM.SimpleKCM {
    id: root

    header: ColumnLayout {
        spacing: 0

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.smallSpacing
            position: Kirigami.InlineMessage.Position.Header
            visible: kcm.errorText !== ""
            type: Kirigami.MessageType.Error
            text: kcm.errorText
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.smallSpacing
            position: Kirigami.InlineMessage.Position.Header
            visible: kcm.notAuthorized
            type: Kirigami.MessageType.Information
            text: i18nc("@info", "Not applied: the password dialog was closed or authorization was refused. Press Apply to try again.")
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.smallSpacing
            position: Kirigami.InlineMessage.Position.Header
            visible: !kcm.themeEnabled
            type: Kirigami.MessageType.Information
            text: i18nc("@info", "The Ro boot screen theme is off. Turn it on with “sudo ro-grub-theme enable” to use these settings.")
        }

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.smallSpacing
            position: Kirigami.InlineMessage.Position.Header
            visible: kcm.accentOutdated
            type: Kirigami.MessageType.Information
            text: i18nc("@info", "The accent color changed since the boot screen was colored.")
            actions: Kirigami.Action {
                icon.name: "view-refresh"
                text: i18nc("@action:button", "Apply Again")
                onTriggered: kcm.reapply()
            }
        }
    }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        // Preview: the chosen background and the real Ro boot menu geometry.
        Rectangle {
            id: previewFrame
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Math.min(Kirigami.Units.gridUnit * 28, root.width - Kirigami.Units.gridUnit * 4)
            Layout.preferredHeight: Layout.preferredWidth * kcm.screenSize.height / Math.max(1, kcm.screenSize.width)
            radius: Kirigami.Units.cornerRadius
            color: "black"
            clip: true

            readonly property real unit: width / 1920
            readonly property color selectBase: kcm.mode === "accent" ? kcm.accentColor : Qt.rgba(122 / 255, 163 / 255, 232 / 255, 1)
            readonly property color selectBorderBase: kcm.mode === "accent" ? kcm.accentColor : Qt.rgba(126 / 255, 162 / 255, 231 / 255, 1)

            Image {
                anchors.fill: parent
                source: kcm.preview
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }

            // Ro GRUB theme: menu left 5 %, top 28 %, width 740, row height 32,
            // spacing 20, icon 32 with 14 space.
            Column {
                x: previewFrame.width * 0.05
                y: previewFrame.height * 0.28
                spacing: 20 * previewFrame.unit

                Repeater {
                    model: [
                        { label: i18nc("@item boot menu sketch", "Ro-ASD"), icon: kcm.roIcon },
                        { label: i18nc("@item boot menu sketch", "Ro-ASD (rescue)"), icon: kcm.recoveryIcon },
                        { label: i18nc("@item boot menu sketch", "UEFI Firmware Settings"), icon: kcm.uefiIcon }
                    ]
                    delegate: Item {
                        required property var modelData
                        required property int index
                        width: 740 * previewFrame.unit
                        height: 32 * previewFrame.unit

                        // select_*.png draws an 8 px border around the 32 px row.
                        Rectangle {
                            visible: index === 0
                            x: -8 * previewFrame.unit
                            y: -8 * previewFrame.unit
                            width: parent.width + 16 * previewFrame.unit
                            height: parent.height + 16 * previewFrame.unit
                            radius: 6 * previewFrame.unit
                            color: Qt.rgba(previewFrame.selectBase.r, previewFrame.selectBase.g, previewFrame.selectBase.b, 56 / 255)
                            border.width: Math.max(1, previewFrame.unit)
                            border.color: Qt.rgba(previewFrame.selectBorderBase.r, previewFrame.selectBorderBase.g, previewFrame.selectBorderBase.b, 143 / 255)
                        }

                        Image {
                            width: 32 * previewFrame.unit
                            height: 32 * previewFrame.unit
                            source: parent.modelData.icon
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            cache: false
                        }

                        QQC2.Label {
                            anchors.verticalCenter: parent.verticalCenter
                            x: (32 + 14) * previewFrame.unit
                            text: parent.modelData.label
                            color: index === 0 ? "#EDEEF0" : "#B4B5B9"
                            font.pixelSize: Math.max(5, 16 * previewFrame.unit)
                        }
                    }
                }
            }

            // Bottom help line: left 5 %, top 100%-60.
            QQC2.Label {
                x: previewFrame.width * 0.05
                y: previewFrame.height - 60 * previewFrame.unit
                text: i18nc("@info boot menu help", "Enter: boot     E: edit     C: command line")
                color: "#B4B5B9"
                font.pixelSize: Math.max(5, 16 * previewFrame.unit)
            }
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true
            enabled: kcm.themeEnabled

            QQC2.RadioButton {
                Kirigami.FormData.label: i18nc("@label", "Background:")
                text: i18nc("@option:radio boot background", "Ro default")
                checked: kcm.mode === "ro"
                onToggled: kcm.mode = "ro"
            }

            QQC2.RadioButton {
                text: i18nc("@option:radio boot background", "Use the accent color")
                checked: kcm.mode === "accent"
                onToggled: kcm.mode = "accent"
            }

            RowLayout {
                spacing: Kirigami.Units.smallSpacing

                QQC2.RadioButton {
                    text: i18nc("@option:radio boot background", "My own picture")
                    checked: kcm.mode === "custom"
                    onToggled: {
                        if (kcm.hasCustomImage) {
                            kcm.mode = "custom";
                        } else {
                            // Stays unchecked until a picture is chosen.
                            checked = Qt.binding(() => kcm.mode === "custom");
                            imageDialog.open();
                        }
                    }
                }

                QQC2.Button {
                    icon.name: "document-open"
                    text: i18nc("@action:button", "Choose Picture…")
                    onClicked: imageDialog.open()
                }
            }

            QQC2.Label {
                Layout.maximumWidth: Kirigami.Units.gridUnit * 24
                wrapMode: Text.Wrap
                color: Kirigami.Theme.disabledTextColor
                text: i18nc("@info", "The picture is scaled to the boot screen resolution (%1×%2). Applying asks for the administrator password.",
                            String(kcm.screenSize.width), String(kcm.screenSize.height))
            }
        }
    }

    QtDialogs.FileDialog {
        id: imageDialog
        title: i18nc("@title:window", "Choose a Boot Screen Picture")
        nameFilters: [i18nc("@item file filter", "Images (*.png *.jpg *.jpeg *.webp)")]
        onAccepted: kcm.customImage = selectedFile
    }
}
