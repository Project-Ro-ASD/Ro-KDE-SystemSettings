/*
    SPDX-License-Identifier: LGPL-3.0-only OR GPL-2.0-or-later
*/

import QtQuick
import QtQuick.Window
import QtQuick.Templates as T
import QtQuick.Controls.impl as QQC2Impl
import org.kde.kirigami as Kirigami
import org.kde.desktop as Desktop

T.ComboBox {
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

    Kirigami.Theme.colorSet: editable ? Kirigami.Theme.View : Kirigami.Theme.Button
    Kirigami.Theme.inherit: false

    readonly property real fullTextWidth: fullTextMetrics.width

    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            fullTextWidth + leftPadding + rightPadding,
                            140)

    TextMetrics {
        id: fullTextMetrics
        font: controlRoot.font
        text: controlRoot.editable ? controlRoot.editText : controlRoot.displayText
    }

    TextMetrics {
        id: elidedTextMetrics
        font: controlRoot.font
        text: controlRoot.displayText
        elide: Text.ElideRight
        elideWidth: Math.max(0, controlRoot.availableWidth)
    }
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding,
                             32)

    baselineOffset: contentItem ? contentItem.y + contentItem.baselineOffset : 0

    hoverEnabled: true
    wheelEnabled: true

    padding: 5
    leftPadding: mirrored ? 32 : 14
    rightPadding: mirrored ? 14 : 32
    topPadding: 5
    bottomPadding: 5

    delegate: Desktop.MenuItem {
        required property var model
        required property int index
        // KF 6.33: the popup is a ListView; KCM delegates rely on ListView.view.
        width: ListView.view ? ListView.view.width : implicitWidth
        text: model[controlRoot.textRole]
        highlighted: controlRoot.highlightedIndex === index
    }

    indicator: Kirigami.Icon {
        x: controlRoot.mirrored ? 10 : controlRoot.width - width - 10
        y: controlRoot.topPadding + (controlRoot.availableHeight - height) / 2
        width: 14
        height: 14
        source: "go-down-symbolic"
        color: controlRoot.enabled ? Kirigami.Theme.textColor : Kirigami.Theme.disabledTextColor
    }

    contentItem: T.TextField {
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0

        text: controlRoot.editable ? controlRoot.editText : elidedTextMetrics.elidedText
        font: controlRoot.font
        // The field itself is disabled unless editable, so its own Kirigami.Theme is always the
        // disabled palette; take the colours from the combo box.
        color: controlRoot.enabled ? controlRoot.Kirigami.Theme.textColor : controlRoot.Kirigami.Theme.disabledTextColor
        verticalAlignment: Text.AlignVCenter

        enabled: controlRoot.editable
        autoScroll: controlRoot.editable
        readOnly: !controlRoot.editable || controlRoot.down
        inputMethodHints: controlRoot.inputMethodHints
        validator: controlRoot.validator
        selectByMouse: controlRoot.editable

        background: null
    }

    background: Rectangle {
        implicitWidth: 0
        implicitHeight: 32
        radius: height / 2

        color: {
            if (!controlRoot.enabled) return Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.04);
            if (controlRoot.down || controlRoot.popup.visible) return Kirigami.Theme.alternateBackgroundColor;
            if (controlRoot.hovered) return Kirigami.Theme.alternateBackgroundColor;
            return Kirigami.Theme.backgroundColor;
        }

        border.color: {
            if (!controlRoot.enabled) return Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08);
            if (controlRoot.visualFocus || controlRoot.activeFocus || controlRoot.popup.visible) {
                return Kirigami.Theme.highlightColor;
            }
            if (controlRoot.hovered) {
                return Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.28);
            }
            return Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.16);
        }
        border.width: (controlRoot.visualFocus || controlRoot.activeFocus || controlRoot.popup.visible) ? 2 : 1

        Behavior on color { enabled: controlRoot.__animateColors; ColorAnimation { duration: Kirigami.Units.shortDuration } }
        Behavior on border.color { enabled: controlRoot.__animateColors; ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }

    popup: Desktop.Menu {
        id: popupMenu

        // Ported to the KF 6.33 popup (ListView content, qqc2-desktop-style 146051a,
        // db47c03); Ro geometry kept.
        focus: false // ComboBox handles keyboard navigation itself
        y: controlRoot.height + 4
        // Never narrower than the combo box, but wide enough for the widest entry
        // (qqc2-desktop-style b01e832/d43f5b5 intent, using the KF 6.33 Menu content width).
        implicitWidth: Math.max(controlRoot.width, 160,
                                popupMenu.contentItem.implicitWidth + popupMenu.leftPadding + popupMenu.rightPadding)
        height: Math.min(implicitHeight, controlRoot.Window.height - topMargin - bottomMargin)

        Binding {
            target: popupMenu.contentItem
            property: "model"
            value: popupMenu.visible ? controlRoot.delegateModel : null
        }

        Binding {
            target: popupMenu.contentItem
            property: "currentIndex"
            value: controlRoot.highlightedIndex
        }

        Connections {
            target: controlRoot
            function onHighlightedIndexChanged(): void {
                if (popupMenu.visible) {
                    popupMenu.contentItem.positionViewAtIndex(controlRoot.highlightedIndex, ListView.Contain);
                }
            }
        }
    }
}
