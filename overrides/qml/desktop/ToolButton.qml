/*
    SPDX-License-Identifier: LGPL-3.0-only OR GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Templates as T
import QtQuick.Controls.impl as QQC2Impl
import org.kde.kirigami as Kirigami

T.ToolButton {
    id: controlRoot

    // Ro: colours animate only once the theme has its real palette and the user has
    // touched the control. A new page gets its Kirigami colours a few frames after it
    // is created (all #000000 until then); animating that change painted black pills
    // while the page opened (GitHub #48).
    property bool __touched: false
    onHoveredChanged: __touched = true
    onDownChanged: __touched = true
    onCheckedChanged: __touched = true
    onVisualFocusChanged: __touched = true
    onEnabledChanged: __touched = true
    readonly property bool __animateColors: __touched
        && !Qt.colorEqual(Kirigami.Theme.backgroundColor, Kirigami.Theme.textColor)

    Kirigami.Theme.colorSet: flat ? Kirigami.Theme.Window : Kirigami.Theme.Button
    Kirigami.Theme.inherit: flat

    // Ro: rounded up; layouts give whole pixels and a width a fraction short of
    // the text elided the label ("İptal" -> "İp…", "Önizle" -> "Öni…").
    implicitWidth: Math.ceil(Math.max((text && display !== T.AbstractButton.IconOnly ?
        implicitBackgroundWidth : implicitHeight) + leftInset + rightInset,
        implicitContentWidth + leftPadding + rightPadding))
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             Math.max(implicitContentHeight, __hasIcon ? icon.height : 0) + topPadding + bottomPadding)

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

    // Ro: a fixed icon size like the other KDE styles. With none, a theme icon took
    // its own size once loaded, after the label was laid out, and the icon covered
    // the first letter ("Plasma Ayarlarını Uygula…").
    icon.width: Kirigami.Units.iconSizes.sizeForLabels
    icon.height: Kirigami.Units.iconSizes.sizeForLabels

    flat: true

    // Ro: see Button.qml; "&&" is a literal ampersand, not a mnemonic.
    readonly property bool __hasExplicitMnemonic: /&[^&]/.test(String(text ?? "").replace(/&&/g, ""))

    // Ro: colours resolved in the control's own Theme (see Button.qml).
    readonly property color __contentColor: {
        if (!enabled) return Kirigami.Theme.disabledTextColor;
        if (highlighted) return Kirigami.Theme.highlightedTextColor;
        return Kirigami.Theme.textColor;
    }
    readonly property color __backgroundColor: {
        if (!enabled) return "transparent";
        if (down || checked || hovered) return Kirigami.Theme.alternateBackgroundColor;
        return Kirigami.Theme.backgroundColor;
    }
    readonly property color __borderColor: {
        const t = Kirigami.Theme.textColor;
        if (!enabled) return "transparent";
        if (visualFocus || activeFocus) return Kirigami.Theme.highlightColor;
        if (down || checked || hovered) return Qt.rgba(t.r, t.g, t.b, 0.28);
        return Qt.rgba(t.r, t.g, t.b, 0.16);
    }
    readonly property color __indicatorColor: enabled ? Kirigami.Theme.textColor : Kirigami.Theme.disabledTextColor
    Kirigami.MnemonicData.enabled: enabled && visible
    Kirigami.MnemonicData.controlType: Kirigami.MnemonicData.SecondaryControl
    Kirigami.MnemonicData.label: text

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

    // Ro: IconLabel reads the theme's SVG as it is, so a monochrome icon without "-symbolic"
    // in its name (edit-copy, list-add) kept its dark ink on dark buttons. Those names are
    // drawn by Kirigami.Icon, which applies the colour scheme and leaves full-colour icons
    // (Papirus) alone; IconLabel only keeps the room for them.
    readonly property bool __hasIcon: display !== T.AbstractButton.TextOnly && icon.name !== ""
        && !String(icon.name).endsWith("-symbolic") && Qt.colorEqual(icon.color, "transparent")
    readonly property bool __iconAbove: display === T.AbstractButton.TextUnderIcon && text !== ""
    readonly property real __iconRoom: !__hasIcon || __iconAbove ? 0
        : icon.width + (display === T.AbstractButton.IconOnly || text === "" ? 0 : spacing)
    readonly property real __iconRoomAbove: __hasIcon && __iconAbove ? icon.height + spacing : 0

    contentItem: QQC2Impl.IconLabel {
        spacing: controlRoot.spacing
        mirrored: controlRoot.mirrored
        display: controlRoot.display
        // IconLabel's MnemonicLabel parses "&" itself: underlines the letter, "&&" is "&".

        // Ro: field by field; writing the control's icon.color would loop with buttons that
        // take their icon from an action. Symbolic icons follow the text colour.
        icon.name: controlRoot.__hasIcon ? "" : controlRoot.icon.name
        icon.source: controlRoot.__hasIcon ? "" : controlRoot.icon.source
        icon.width: controlRoot.icon.width
        icon.height: controlRoot.icon.height
        icon.cache: controlRoot.icon.cache
        icon.color: Qt.colorEqual(controlRoot.icon.color, "transparent")
            ? (String(controlRoot.icon.name).endsWith("-symbolic") ? controlRoot.__contentColor : "transparent")
            : controlRoot.icon.color

        leftPadding: controlRoot.mirrored ? 0 : controlRoot.__iconRoom
        rightPadding: controlRoot.mirrored ? controlRoot.__iconRoom : 0
        topPadding: controlRoot.__iconRoomAbove
        text: controlRoot.text
        font: controlRoot.font
        color: controlRoot.__contentColor

        Kirigami.Icon {
            // IconLabel centres its content; the icon goes in the room left before the text.
            readonly property real start: Math.max(0, (parent.width - parent.implicitWidth) / 2)
            visible: controlRoot.__hasIcon
            width: controlRoot.icon.width
            height: controlRoot.icon.height
            x: Math.round(controlRoot.__iconAbove ? (parent.width - width) / 2
                : controlRoot.mirrored ? parent.width - width - start : start)
            y: Math.round(controlRoot.__iconAbove ? Math.max(0, (parent.height - parent.implicitHeight) / 2)
                : (parent.height - height) / 2)
            source: controlRoot.__hasIcon ? controlRoot.icon.name : ""
            fallback: ""
            color: controlRoot.__contentColor
        }
    }

    indicator: Kirigami.Icon {
        visible: controlRoot.__hasMenuArrow
        x: controlRoot.mirrored ? 6 : controlRoot.width - width - 6
        y: Math.round((controlRoot.height - height) / 2)
        width: 12
        height: 12
        source: "go-down-symbolic"
        color: controlRoot.__indicatorColor
    }

    background: Rectangle {
        implicitWidth: 30
        implicitHeight: 30
        radius: height / 2

        color: controlRoot.__backgroundColor
        border.color: controlRoot.__borderColor
        border.width: (controlRoot.visualFocus || controlRoot.activeFocus) ? 2 : 1

        Behavior on color { enabled: controlRoot.__animateColors; ColorAnimation { duration: Kirigami.Units.shortDuration } }
        Behavior on border.color { enabled: controlRoot.__animateColors; ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }
}
