/*
    SPDX-License-Identifier: LGPL-3.0-only OR GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl as QQC2Impl
import org.kde.kirigami as Kirigami

T.ToolButton {
    id: controlRoot

    Kirigami.Theme.colorSet: flat ? Kirigami.Theme.Window : Kirigami.Theme.Button
    Kirigami.Theme.inherit: flat

    implicitWidth: Math.max((text && display !== T.AbstractButton.IconOnly ?
        implicitBackgroundWidth : implicitHeight) + leftInset + rightInset,
        implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding)

    baselineOffset: contentItem ? contentItem.y + contentItem.baselineOffset : 0

    padding: 6
    // Menu button (Accessible.role: Accessible.ButtonMenu): reserve room for the arrow
    readonly property bool __hasMenuArrow: controlRoot.Accessible.role === Accessible.ButtonMenu
    readonly property real __menuArrowSpace: __hasMenuArrow ? 14 : 0
    leftPadding: ((controlRoot.display === T.AbstractButton.IconOnly) ? 8 : 14) + (mirrored ? __menuArrowSpace : 0)
    rightPadding: ((controlRoot.display === T.AbstractButton.IconOnly) ? 8 : 14) + (mirrored ? 0 : __menuArrowSpace)
    topPadding: 6
    bottomPadding: 6
    spacing: 6

    hoverEnabled: Qt.styleHints.useHoverEffects

    flat: true
    Kirigami.MnemonicData.enabled: enabled && visible
    Kirigami.MnemonicData.controlType: Kirigami.MnemonicData.SecondaryControl
    Kirigami.MnemonicData.label: text

    Shortcut {
        enabled: !(RegExp(/\&[^\&]/).test(controlRoot.text))
        sequence: controlRoot.Kirigami.MnemonicData.sequence
        onActivated: {
            if (typeof controlRoot.animateClick === "function") {
                controlRoot.animateClick();
            } else {
                controlRoot.clicked();
            }
        }
    }

    contentItem: QQC2Impl.IconLabel {
        spacing: controlRoot.spacing
        mirrored: controlRoot.mirrored
        display: controlRoot.display

        icon: controlRoot.icon
        // Ro: IconLabel draws no text next to an icon when the label carries a mnemonic "&"
        // (Qt 6.11); show the plain text, "&&" stays a literal ampersand.
        text: String(controlRoot.text ?? "").replace(/&&/g, "\u0001").replace(/&/g, "").replace(/\u0001/g, "&")
        font: controlRoot.font
        color: {
            if (!controlRoot.enabled) return Kirigami.Theme.disabledTextColor;
            if (controlRoot.highlighted) return Kirigami.Theme.highlightedTextColor;
            return Kirigami.Theme.textColor;
        }
        // Ro: no defaultIconColor; tinting paints full-colour icons (e.g. Papirus preferences-desktop) as a solid square.
        // Monochrome Ro icons already follow the colour scheme through the icon engine.
    }

    indicator: Kirigami.Icon {
        visible: controlRoot.__hasMenuArrow
        x: controlRoot.mirrored ? 6 : controlRoot.width - width - 6
        y: Math.round((controlRoot.height - height) / 2)
        width: 12
        height: 12
        source: "go-down-symbolic"
        color: controlRoot.enabled ? Kirigami.Theme.textColor : Kirigami.Theme.disabledTextColor
    }

    background: Rectangle {
        implicitWidth: 30
        implicitHeight: 30
        radius: height / 2

        color: {
            if (!controlRoot.enabled) return "transparent";
            if (controlRoot.down || controlRoot.checked) return Kirigami.Theme.alternateBackgroundColor;
            if (controlRoot.hovered) return Kirigami.Theme.alternateBackgroundColor;
            return Kirigami.Theme.backgroundColor;
        }

        border.color: {
            if (!controlRoot.enabled) return "transparent";
            if (controlRoot.visualFocus || controlRoot.activeFocus) {
                return Kirigami.Theme.highlightColor;
            }
            if (controlRoot.down || controlRoot.checked || controlRoot.hovered) {
                return Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.28);
            }
            return Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.16);
        }
        border.width: (controlRoot.visualFocus || controlRoot.activeFocus) ? 2 : 1

        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
        Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }
}
