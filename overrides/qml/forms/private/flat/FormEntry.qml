/*
    SPDX-FileCopyrightText: 2026 Project Ro ASD
    SPDX-License-Identifier: LGPL-2.0-or-later
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import QtQuick.Templates as T
import org.kde.kirigami.platform as Platform
import org.kde.kirigami.primitives as Primitives
import org.kde.kirigami.layouts as KirigamiLayouts
import org.kde.kirigami.forms.private.templates as FT

FT.FormEntry {
    id: root

    // The natural width of the row. It must not depend on the width the row was given:
    // the control used to be capped at half of root.width and that cap was counted in
    // implicitWidth, so a card of untitled entries shrank until no text was left (Proxy).
    readonly property bool __hasTitle: titleText.text.length > 0
    readonly property real __contentWidth: contentItem
        ? Math.ceil(Math.max(contentItem.Layout.minimumWidth, contentItem.Layout.preferredWidth > 0 ? contentItem.Layout.preferredWidth : contentItem.implicitWidth))
        : 0
    readonly property real __sideItemsWidth: (leadingItemsRow.visible ? leadingItemsRow.implicitWidth + mainRow.columnSpacing : 0)
        + (trailingItemsRow.visible ? trailingItemsRow.implicitWidth + mainRow.columnSpacing : 0)
    readonly property real __naturalWidth: Platform.Units.largeSpacing * 2 + __sideItemsWidth
        + (fullWidth ? Math.max(textColumn.implicitWidth, __contentWidth)
                     : (__hasTitle ? textColumn.implicitWidth + mainRow.columnSpacing : 0) + __contentWidth)

    implicitWidth: Math.max(__naturalWidth, Platform.Units.gridUnit * 20 + Platform.Units.largeSpacing * 2)
    implicitHeight: Math.max(Platform.Units.gridUnit * 2.8, mainRow.implicitHeight + Platform.Units.largeSpacing)

    Layout.fillWidth: true

    hovered: mouseArea.containsMouse

    readonly property real __textLabelWidth: 0
    readonly property bool isLastItem: {
        if (!root.parent) return true;
        let visibleCount = 0;
        let myIndex = -1;
        for (let i = 0; i < root.parent.children.length; ++i) {
            let child = root.parent.children[i];
            if (child.visible) {
                if (child === root) myIndex = visibleCount;
                visibleCount++;
            }
        }
        return myIndex === visibleCount - 1;
    }

    // Tıklama ve fare alanı
    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        onClicked: {
            if (!root.clickEnabled) return;
            const buddy = root.contentItem?.KirigamiLayouts.FormData.buddyFor;
            buddy?.forceActiveFocus(Qt.ShortcutFocusReason);
            if (buddy instanceof T.AbstractButton) {
                buddy.animateClick();
            } else if (buddy instanceof T.ComboBox) {
                buddy.popup.open();
            }
            root.clicked();
        }
    }

    // Hover Arka Planı
    Rectangle {
        anchors.fill: parent
        color: Platform.Theme.textColor
        opacity: root.clickEnabled && mouseArea.containsMouse ? (mouseArea.pressed ? 0.08 : 0.04) : 0
        radius: 8
        Behavior on opacity {
            NumberAnimation { duration: Platform.Units.shortDuration }
        }
    }

    // Ana İçerik Satırı (Deepin 23 Satır Düzeni)
    // fullWidth (KF 6.33, c56114ea): başlık üstte, kontrol altta tam genişlikte.
    GridLayout {
        id: mainRow
        anchors {
            fill: parent
            leftMargin: Platform.Units.largeSpacing
            rightMargin: Platform.Units.largeSpacing
        }
        columnSpacing: Platform.Units.largeSpacing
        rowSpacing: Platform.Units.smallSpacing
        columns: root.fullWidth ? 3 : 4

        // Öncü Öğeler (Simge vb.)
        RowLayout {
            id: leadingItemsRow
            Layout.row: 0
            Layout.column: 0
            visible: children.length > 0
            spacing: Platform.Units.smallSpacing
            children: root.leadingItems
        }

        // Sol Kolon: Başlık ve Açıklama Metni
        // Başlık yoksa kontrol sola geçer: açıklama varsa altına iner, yoksa bu kolon
        // kalan boşluğu doldurur.
        ColumnLayout {
            id: textColumn
            readonly property bool below: !root.__hasTitle && !root.fullWidth && subtitleText.text.length > 0
            Layout.row: below ? 1 : 0
            Layout.column: root.__hasTitle || root.fullWidth || below ? 1 : 2
            Layout.columnSpan: below ? 2 : 1
            Layout.fillWidth: root.__hasTitle || root.fullWidth || below || !contentItemWrapper.Layout.fillWidth
            spacing: 2

            QQC.Label {
                id: titleText
                Layout.fillWidth: true
                font.weight: Font.DemiBold
                text: {
                    if (root.title && root.title.length > 0) return root.title;
                    if (root.contentItem && root.contentItem.KirigamiLayouts && root.contentItem.KirigamiLayouts.FormData.label) {
                        return root.contentItem.KirigamiLayouts.FormData.label;
                    }
                    // A check box draws its own text; copying it here showed it twice.
                    return "";
                }
                visible: text.length > 0
                wrapMode: Text.WordWrap
                Accessible.name: text
                Accessible.labelFor: root.contentItem
            }

            QQC.Label {
                id: subtitleText
                Layout.fillWidth: true
                visible: text.length > 0
                color: Platform.Theme.disabledTextColor
                font.pointSize: Platform.Theme.defaultFont.pointSize * 0.9
                text: root.subtitle
                wrapMode: Text.WordWrap
            }
        }

        // Sağ Kolon: Kontrol Bileşeni (Açılır kutu, kaydırıcı, anahtar/switch)
        QQC.Control {
            id: contentItemWrapper
            // The style pads a Control by default, which would cut the text of the contentItem.
            // It sets the four sides one by one, so "padding: 0" has no effect.
            leftPadding: 0
            rightPadding: 0
            topPadding: 0
            bottomPadding: 0
            Layout.row: root.fullWidth ? 1 : 0
            Layout.column: root.fullWidth ? 0 : (root.__hasTitle ? 2 : 1)
            Layout.columnSpan: root.fullWidth ? 3 : 1
            Layout.fillWidth: root.fullWidth || (!root.__hasTitle && (root.contentItem?.Layout.fillWidth ?? false))
            Layout.alignment: root.fullWidth || !root.__hasTitle ? (Qt.AlignLeft | Qt.AlignVCenter) : (Qt.AlignRight | Qt.AlignVCenter)
            Layout.preferredWidth: {
                if (root.fullWidth) {
                    return -1;
                }
                const available = root.width - Platform.Units.largeSpacing * 2 - root.__sideItemsWidth;
                // Next to a title: whatever the title leaves free, but never less than half.
                const room = root.__hasTitle
                    ? Math.max(root.width * 0.5, available - textColumn.implicitWidth - mainRow.columnSpacing)
                    : available;
                return Math.max(0, Math.min(root.__contentWidth, room));
            }
            contentItem: root.contentItem
            visible: contentItem !== null
        }

        // Ardıl Öğeler (Bilgi butonu, yardım oku vb.)
        RowLayout {
            id: trailingItemsRow
            Layout.row: 0
            Layout.column: root.fullWidth ? 2 : 3
            visible: children.length > 0
            spacing: Platform.Units.smallSpacing
            children: root.trailingItems
        }
    }

    // Satırlar Arası İnce Ayrım Çizgisi
    Rectangle {
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            leftMargin: Platform.Units.largeSpacing
            rightMargin: Platform.Units.largeSpacing
        }
        height: 1
        color: Platform.Theme.textColor
        opacity: 0.06
        // GridFormGroup (KF 6.33, 2b5d1f52) with several columns shows each entry as its own card
        visible: !root.isLastItem && !((root.parent?.maximumColumns ?? 0) > 0 && root.parent.columns > 1)
    }
}
