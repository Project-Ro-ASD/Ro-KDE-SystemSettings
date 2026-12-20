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

        // Preview: the chosen background and a sketch of the Ro boot menu.
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Math.min(Kirigami.Units.gridUnit * 28, root.width - Kirigami.Units.gridUnit * 4)
            Layout.preferredHeight: Layout.preferredWidth * kcm.screenSize.height / Math.max(1, kcm.screenSize.width)
            radius: Kirigami.Units.cornerRadius
            color: "black"
            clip: true

            Image {
                anchors.fill: parent
                source: kcm.preview
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }

            // Ro GRUB theme: menu at 5 % / 28 %, 740 px wide on a 1920 px screen, 52 px rows.
            Column {
                readonly property real unit: parent.width / 1920
                x: parent.width * 0.05
                y: parent.height * 0.28
                spacing: 6 * unit

                Repeater {
                    model: [
                        i18nc("@item boot menu sketch", "Ro-ASD"),
                        i18nc("@item boot menu sketch", "Ro-ASD (rescue)"),
                        i18nc("@item boot menu sketch", "UEFI Firmware Settings")
                    ]
                    delegate: Rectangle {
                        required property string modelData
                        required property int index
                        width: 740 * parent.unit
                        height: 46 * parent.unit
                        radius: height * 0.15
                        color: index === 0 ? Qt.rgba(0.36, 0.47, 0.66, 0.45) : "transparent"
                        border.width: index === 0 ? Math.max(1, 2 * parent.unit) : 0
                        border.color: Qt.rgba(0.55, 0.66, 0.85, 0.7)

                        QQC2.Label {
                            anchors.verticalCenter: parent.verticalCenter
                            x: parent.height * 0.6
                            text: parent.modelData
                            color: "white"
                            font.pixelSize: Math.max(6, parent.height * 0.42)
                        }
                    }
                }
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
