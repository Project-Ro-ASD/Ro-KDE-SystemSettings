/*
    SPDX-License-Identifier: LGPL-3.0-only OR GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl as QQC2Impl
import org.kde.kirigami as Kirigami

T.Button {
    id: controlRoot

    Kirigami.Theme.colorSet: Kirigami.Theme.Button
    Kirigami.Theme.inherit: false

    implicitWidth: Math.max((text && display !== T.AbstractButton.IconOnly ?
        implicitBackgroundWidth : implicitHeight) + leftInset + rightInset,
        naturalContentWidth + leftPadding + rightPadding)

    // Ro: IconLabel draws no text next to an icon when the label carries a mnemonic "&"
    // (Qt 6.11); show the plain text, "&&" stays a literal ampersand.
    readonly property string __plainText: String(text ?? "").replace(/&&/g, "\u0001").replace(/&/g, "").replace(/\u0001/g, "&")

    // Ro: the natural content width comes from an identical label that is never
    // resized. The visible IconLabel's implicit width follows its elided text,
    // which made DialogButtonBox (it narrows its buttons) loop on "width".
    readonly property real naturalContentWidth: contentMeasure.implicitWidth

    QQC2Impl.IconLabel {
        id: contentMeasure
        visible: false
        spacing: controlRoot.spacing
        display: controlRoot.display
        icon: controlRoot.icon
        text: controlRoot.__plainText
        font: controlRoot.font
    }

    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding)

    baselineOffset: contentItem ? contentItem.y + contentItem.baselineOffset : 0

    padding: 6
    leftPadding: (controlRoot.display === T.AbstractButton.IconOnly) ? 8 : 16
    rightPadding: (controlRoot.display === T.AbstractButton.IconOnly) ? 8 : 16
    topPadding: 6
    bottomPadding: 6
    spacing: 6

    hoverEnabled: Qt.styleHints.useHoverEffects

    Kirigami.MnemonicData.enabled: enabled && visible
    Kirigami.MnemonicData.controlType: Kirigami.MnemonicData.ActionElement
    Kirigami.MnemonicData.label: display !== T.AbstractButton.IconOnly ? text : ""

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
        text: controlRoot.__plainText
        font: controlRoot.font
        color: {
            if (!controlRoot.enabled) return Kirigami.Theme.disabledTextColor;
            if (controlRoot.highlighted || controlRoot.Accessible.defaultButton) {
                return Kirigami.Theme.highlightedTextColor;
            }
            return Kirigami.Theme.textColor;
        }
        // Ro: no defaultIconColor; tinting paints full-colour icons (e.g. Papirus preferences-desktop) as a solid square.
        // Monochrome Ro icons already follow the colour scheme through the icon engine.
    }

    background: Rectangle {
        implicitWidth: 32
        implicitHeight: 32
        radius: height / 2

        color: {
            if (!controlRoot.enabled) return Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.04);
            if (controlRoot.highlighted || controlRoot.Accessible.defaultButton) {
                if (controlRoot.down) return Qt.darker(Kirigami.Theme.highlightColor, 1.15);
                if (controlRoot.hovered) return Qt.lighter(Kirigami.Theme.highlightColor, 1.08);
                return Kirigami.Theme.highlightColor;
            }
            if (controlRoot.flat) {
                if (controlRoot.down) return Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12);
                if (controlRoot.hovered) return Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06);
                return "transparent";
            }
            if (controlRoot.down) return Kirigami.Theme.alternateBackgroundColor;
            if (controlRoot.hovered) return Kirigami.Theme.alternateBackgroundColor;
            return Kirigami.Theme.backgroundColor;
        }

        border.color: {
            if (!controlRoot.enabled) return Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08);
            if (controlRoot.highlighted || controlRoot.Accessible.defaultButton) {
                return Qt.darker(Kirigami.Theme.highlightColor, 1.15);
            }
            if (controlRoot.flat && !controlRoot.hovered && !controlRoot.down) {
                return "transparent";
            }
            if (controlRoot.visualFocus || controlRoot.activeFocus) {
                return Kirigami.Theme.highlightColor;
            }
            if (controlRoot.hovered) {
                return Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.28);
            }
            return Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.16);
        }
        border.width: (controlRoot.visualFocus || controlRoot.activeFocus) ? 2 : 1

        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
        Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }
}
