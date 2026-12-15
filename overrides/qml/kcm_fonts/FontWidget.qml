/*
    SPDX-FileCopyrightText: 2015 Antonis Tsiapaliokas <antonis.tsiapaliokas@kde.org>
    SPDX-FileCopyrightText: 2017 Marco Martin <mart@kde.org>
    SPDX-FileCopyrightText: 2026 Ro-KDE Team
    SPDX-License-Identifier: LGPL-2.0-only
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QtControls
import org.kde.kirigami as Kirigami
import org.kde.kcmutils

Item {
    id: root
    property string label
    property string tooltipText
    property string category
    property font font
    required property color foregroundColor

    Layout.fillWidth: true
    implicitHeight: fontRow.implicitHeight + Kirigami.Units.smallSpacing * 2

    RowLayout {
        id: fontRow
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
        }
        spacing: Kirigami.Units.largeSpacing

        QtControls.Label {
            text: root.label.replace(/:\s*$/, "")
            font.weight: Font.DemiBold
            color: root.foregroundColor
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        QtControls.Button {
            id: fontButton

            Layout.preferredWidth: root.width * 0.45
            text: i18nc("%1 is the name of a font type, %2 is the size in points", "%1 %2 pt", root.font.family, root.font.pointSize)
            Accessible.name: i18nc("TransactioName - TransactionStatus: speed", "%1: %2", root.label, text)
            icon.name: "document-edit"
            padding: Kirigami.Units.smallSpacing * 2

            background: Rectangle {
                radius: Kirigami.Units.smallSpacing * 2
                color: fontButton.down || fontButton.hovered ? fontButton.palette.base : fontButton.palette.button
                border.width: fontButton.visualFocus ? 2 : 1
                border.color: fontButton.visualFocus ? fontButton.palette.highlight : fontButton.palette.mid
            }

            onClicked: kcm.adjustFont(root.font, root.category)
            QtControls.ToolTip.visible: hovered && root.tooltipText !== ""
            QtControls.ToolTip.text: root.tooltipText
        }
    }
}
