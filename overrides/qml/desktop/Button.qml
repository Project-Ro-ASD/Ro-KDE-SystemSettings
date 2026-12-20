/*
    SPDX-License-Identifier: LGPL-3.0-only OR GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl as QQC2Impl
import org.kde.kirigami as Kirigami

T.Button {
    id: controlRoot

    // Ro: colours animate only once the theme has its real palette and the user has
    // touched the control. A new page gets its Kirigami colours a few frames after it
    // is created (all #000000 until then); animating that change painted black pills
    // while the page opened (GitHub #48).
    property bool __touched: false
    onHoveredChanged: __touched = true
    onDownChanged: __touched = true
    onVisualFocusChanged: __touched = true
    onEnabledChanged: __touched = true
    readonly property bool __animateColors: __touched
        && !Qt.colorEqual(Kirigami.Theme.backgroundColor, Kirigami.Theme.textColor)

    Kirigami.Theme.colorSet: Kirigami.Theme.Button
    Kirigami.Theme.inherit: false

    implicitWidth: Math.max((text && display !== T.AbstractButton.IconOnly ?
        implicitBackgroundWidth : implicitHeight) + leftInset + rightInset,
        naturalContentWidth + leftPadding + rightPadding)

    // Ro: an explicit "&x" mnemonic is grabbed by T.AbstractButton itself; "&&" is a
    // literal ampersand and does not count. A second Shortcut on the same keys would
    // make both ambiguous, so ours only serves Kirigami's automatic mnemonic.
    readonly property bool __hasExplicitMnemonic: /&[^&]/.test(String(text ?? "").replace(/&&/g, ""))

    // Ro: colours are resolved here, in the control's own Theme, and handed to the
    // children; reading Kirigami.Theme inside contentItem/background can pick up the
    // palette of the context they were created in instead of this control's colorSet.
    readonly property color __contentColor: {
        if (!enabled) return Kirigami.Theme.disabledTextColor;
        if (highlighted || Accessible.defaultButton) return Kirigami.Theme.highlightedTextColor;
        return Kirigami.Theme.textColor;
    }
    readonly property color __backgroundColor: {
        const t = Kirigami.Theme.textColor;
        if (!enabled) return Qt.rgba(t.r, t.g, t.b, 0.04);
        if (highlighted || Accessible.defaultButton) {
            if (down) return Qt.darker(Kirigami.Theme.highlightColor, 1.15);
            if (hovered) return Qt.lighter(Kirigami.Theme.highlightColor, 1.08);
            return Kirigami.Theme.highlightColor;
        }
        if (flat) {
            if (down) return Qt.rgba(t.r, t.g, t.b, 0.12);
            if (hovered) return Qt.rgba(t.r, t.g, t.b, 0.06);
            return "transparent";
        }
        if (down || hovered) return Kirigami.Theme.alternateBackgroundColor;
        return Kirigami.Theme.backgroundColor;
    }
    readonly property color __borderColor: {
        const t = Kirigami.Theme.textColor;
        if (!enabled) return Qt.rgba(t.r, t.g, t.b, 0.08);
        if (highlighted || Accessible.defaultButton) return Qt.darker(Kirigami.Theme.highlightColor, 1.15);
        if (flat && !hovered && !down) return "transparent";
        if (visualFocus || activeFocus) return Kirigami.Theme.highlightColor;
        if (hovered) return Qt.rgba(t.r, t.g, t.b, 0.28);
        return Qt.rgba(t.r, t.g, t.b, 0.16);
    }

    // Ro: the natural content width comes from an identical label that is never
    // resized. The visible IconLabel's implicit width follows its elided text,
    // which made DialogButtonBox (it narrows its buttons) loop on "width".
    // The hidden label sizes a theme icon a little smaller (22.4 instead of 24 px
    // at 1.4x), which elided "Önizle" to "Öni…"; take the larger of the two.
    readonly property real naturalContentWidth: Math.max(contentMeasure.implicitWidth, contentItem ? contentItem.implicitWidth : 0)

    QQC2Impl.IconLabel {
        id: contentMeasure
        visible: false
        spacing: controlRoot.spacing
        display: controlRoot.display
        icon: controlRoot.icon
        text: controlRoot.text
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
        enabled: controlRoot.Kirigami.MnemonicData.enabled && !controlRoot.__hasExplicitMnemonic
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
        text: controlRoot.text
        font: controlRoot.font
        color: controlRoot.__contentColor
        // Ro: no defaultIconColor; tinting paints full-colour icons (e.g. Papirus preferences-desktop) as a solid square.
        // Monochrome Ro icons already follow the colour scheme through the icon engine.
    }

    background: Rectangle {
        implicitWidth: 32
        implicitHeight: 32
        radius: height / 2

        color: controlRoot.__backgroundColor
        border.color: controlRoot.__borderColor
        border.width: (controlRoot.visualFocus || controlRoot.activeFocus) ? 2 : 1

        Behavior on color { enabled: controlRoot.__animateColors; ColorAnimation { duration: Kirigami.Units.shortDuration } }
        Behavior on border.color { enabled: controlRoot.__animateColors; ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }
}
