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

// Ro login screen appearance (GitHub #42) with an optional preview (GitHub #49).
// System-wide; Apply asks for the administrator password.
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
            visible: !kcm.greeterInstalled
            type: Kirigami.MessageType.Information
            text: i18nc("@info", "The Ro login screen is not installed; these settings take effect once it is.")
        }
    }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        // The preview sits above the form (see the lock screen page).
        QQC2.Button {
            id: previewButton
            Layout.alignment: Qt.AlignHCenter
            visible: kcm.previewSource.toString() !== ""
            checkable: true
            icon.name: "view-preview"
            text: checked ? i18nc("@action:button", "Hide Preview") : i18nc("@action:button", "Show Preview")
        }

        Rectangle {
            id: frame
            visible: previewButton.checked && previewButton.visible
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Math.min(Kirigami.Units.gridUnit * 28, root.width - Kirigami.Units.gridUnit * 4)
            Layout.preferredHeight: Layout.preferredWidth * 10 / 16
            radius: Kirigami.Units.cornerRadius
            color: "black"
            clip: true

            Loader {
                id: previewLoader
                active: frame.visible
                source: kcm.previewSource
                onLoaded: {
                    item.card = Qt.binding(() => kcm.card);
                    item.followAccent = Qt.binding(() => kcm.followAccent);
                    item.tintWallpaper = Qt.binding(() => kcm.tintWallpaper);
                    item.accent = Qt.binding(() => root.Kirigami.Theme.highlightColor);
                    item.wallpaper = kcm.wallpaper;
                }
                transformOrigin: Item.TopLeft
                scale: item && item.implicitWidth > 0 ? frame.width / item.implicitWidth : 1
                enabled: false
            }
        }


        Kirigami.FormLayout {
            Layout.fillWidth: true


            QQC2.CheckBox {
                Kirigami.FormData.label: i18nc("@label", "Accent color:")
                text: i18nc("@option:check", "Follow the accent color")
                checked: kcm.followAccent
                onToggled: kcm.followAccent = checked
            }

            QQC2.Label {
                Layout.maximumWidth: Kirigami.Units.gridUnit * 24
                wrapMode: Text.Wrap
                color: Kirigami.Theme.disabledTextColor
                text: kcm.followAccent
                    ? i18nc("@info", "The avatar, the sign-in button and the password field use the accent color of the user who changed it last.")
                    : i18nc("@info", "The login screen uses the Ro blue.")
            }

            QQC2.CheckBox {
                Kirigami.FormData.label: i18nc("@label", "Wallpaper:")
                text: i18nc("@option:check", "Tint the wallpaper with the accent color")
                checked: kcm.tintWallpaper
                onToggled: kcm.tintWallpaper = checked
            }

            QQC2.CheckBox {
                Kirigami.FormData.label: i18nc("@label", "Sign-in area:")
                text: i18nc("@option:check", "Glass card behind the avatar and password field")
                checked: kcm.card
                onToggled: kcm.card = checked
            }
        }
    }
}
