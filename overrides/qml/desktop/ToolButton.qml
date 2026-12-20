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

    contentItem: QQC2Impl.IconLabel {
        spacing: controlRoot.spacing
        mirrored: controlRoot.mirrored
        display: controlRoot.display

        // Ro: field by field, so that only symbolic icons follow the text colour.
        // Full-colour icons (Papirus) are never tinted, or they turn into a solid
        // square; a symbolic icon kept its dark ink on dark buttons before
        // ("Görünüşü Yapılandır…"). Writing the control's icon.color would loop
        // with buttons that take their icon from an action.
        icon.name: controlRoot.icon.name
        icon.source: controlRoot.icon.source
        icon.width: controlRoot.icon.width
        icon.height: controlRoot.icon.height
        icon.cache: controlRoot.icon.cache
        icon.color: Qt.colorEqual(controlRoot.icon.color, "transparent")
            ? (String(controlRoot.icon.name).endsWith("-symbolic") ? controlRoot.__contentColor : "transparent")
            : controlRoot.icon.color
        // IconLabel's MnemonicLabel parses "&" itself: underlines the letter, "&&" is "&".
        text: controlRoot.text
        font: controlRoot.font
        color: controlRoot.__contentColor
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
