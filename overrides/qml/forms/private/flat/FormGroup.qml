/*
    SPDX-FileCopyrightText: 2026 Project Ro ASD
    SPDX-License-Identifier: LGPL-2.0-or-later
*/

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami.controls as KC
import org.kde.kirigami.platform as Platform
import org.kde.kirigami.layouts as KirigamiLayouts
import org.kde.kirigami.forms.private.templates as FT

FT.FormGroup {
    id: root

    Layout.fillWidth: true
    default property alias entries: innerLayout.data
    // As in Kirigami: short entries still get a card of a readable width.
    implicitWidth: Math.max(Platform.Units.gridUnit * 30, layout.implicitWidth)
    implicitHeight: layout.implicitHeight

    readonly property real __maxTextLabelWidth: 0
    property real __assignedWidthForLabels: 0

    ColumnLayout {
        id: layout
        anchors.fill: parent
        spacing: Platform.Units.smallSpacing

        // Başlık (Grup üst başlığı)
        KC.Heading {
            level: 4
            font.weight: Font.DemiBold
            visible: text.length > 0
            text: root.title
            leftPadding: 6
            bottomPadding: 2
        }

        // Kart gövdesi: arka plan `background` ile dışarı açıktır (KF 6.33, f7c8b8d7).
        ColumnLayout {
            id: innerLayout
            Layout.fillWidth: true
            Layout.margins: Platform.Units.smallSpacing
            spacing: 0
        }
    }

    // Modern Kart Arka Planı (Deepin 23 Stili). Küçük diyaloglar gibi yerlerde
    // `background: null` ile kaldırılabilir.
    background: Rectangle {
        radius: 12
        color: Qt.rgba(Platform.Theme.backgroundColor.r, Platform.Theme.backgroundColor.g, Platform.Theme.backgroundColor.b, 0.75)
        border.color: Qt.rgba(Platform.Theme.textColor.r, Platform.Theme.textColor.g, Platform.Theme.textColor.b, 0.08)
        border.width: 1
    }

    Binding {
        when: root.background !== null
        root.background {
            parent: root
            z: -1
            anchors.fill: root.background.parent
            anchors.topMargin: innerLayout.y - innerLayout.Layout.topMargin
        }
    }
}
