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
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.digitalclock as DigitalClock

KCM.SimpleKCM {
    id: root

    readonly property bool darkTheme: Kirigami.Theme.backgroundColor.hslLightness < 0.5
    readonly property color roBlue: root.darkTheme ? "#7da2e8" : "#3059a6"
    readonly property color neutralSwatch: root.darkTheme ? "#4a4d52" : "#c6c8cc"
    readonly property real colorCircleSize: Kirigami.Units.iconSizes.medium

    // Ro blue first, then the KDE accent colors without gray.
    readonly property var accentChoices: [
        { color: "", name: i18nc("@option:radio accent color", "Default") },
        { color: "#e93a9a", name: i18nc("@option:radio accent color", "Pink") },
        { color: "#e93d58", name: i18nc("@option:radio accent color", "Red") },
        { color: "#e9643a", name: i18nc("@option:radio accent color", "Orange") },
        { color: "#e8cb2d", name: i18nc("@option:radio accent color", "Yellow") },
        { color: "#3dd425", name: i18nc("@option:radio accent color", "Green") },
        { color: "#00d3b8", name: i18nc("@option:radio accent color", "Teal") },
        { color: "#3daee9", name: i18nc("@option:radio accent color", "Blue") },
        { color: "#b875dc", name: i18nc("@option:radio accent color", "Lilac") },
        { color: "#926ee4", name: i18nc("@option:radio accent color", "Purple") },
        { color: "#686b6f", name: i18nc("@option:radio accent color", "Gray") }
    ]

    function harmonious(color) {
        const c = Qt.lighter(color, 1.0);
        const n = root.neutralSwatch;
        return Qt.rgba(n.r + (c.r - n.r) * 0.45, n.g + (c.g - n.g) * 0.45, n.b + (c.b - n.b) * 0.45, 1);
    }

    // ---- Weather search -------------------------------------------------

    property var results: []
    property string pendingSource: ""
    property bool searched: false

    function currentPlaceName() {
        const parts = String(kcm.rorcSettings.source || "").split("|");
        return parts.length >= 3 ? parts[2] : "";
    }

    function parsePlaces(validate) {
        const parts = String(validate || "").split("|");
        const places = [];
        if (parts.length < 2 || parts[1] !== "valid") {
            return places;
        }
        for (let i = 0; i < parts.length; ++i) {
            if (parts[i] !== "place" || i + 1 >= parts.length) {
                continue;
            }
            const name = parts[i + 1];
            let id = "";
            if (parts[i + 2] === "extra" && i + 3 < parts.length) {
                id = parts[i + 3];
            }
            if (name.length > 0 && id.length > 0) {
                places.push({
                    name: name,
                    source: "bbcukmet|weather|" + name + "|" + id
                });
            }
        }
        return places;
    }

    function search() {
        const text = weatherSearchField.text.trim();
        root.searched = false;
        if (text.length === 0) {
            root.results = [];
            return;
        }
        if (root.pendingSource.length > 0) {
            weather.disconnectSource(root.pendingSource);
        }
        root.pendingSource = "bbcukmet|validate|" + text;
        weather.connectSource(root.pendingSource);
    }

    function selectPlace(place) {
        kcm.rorcSettings.source = place.source;
        weatherSearchField.text = place.name;
        weatherSearchDelay.stop();
        root.results = [];
        root.searched = false;
    }

    Timer {
        id: weatherSearchDelay

        interval: 350
        repeat: false
        onTriggered: root.search()
    }

    P5Support.DataSource {
        id: weather

        engine: "weather"
        interval: 0

        onNewData: (source, data) => {
            if (source !== root.pendingSource) {
                return;
            }
            root.results = root.parsePlaces(String(data.validate || ""));
            root.searched = true;
            weather.disconnectSource(source);
            root.pendingSource = "";
        }
    }

    // ---- Clock world clocks --------------------------------------------

    function addWorldClockZone(zoneId) {
        if (!zoneId) {
            return;
        }
        const current = Array.from(kcm.rorcSettings.worldClockZones || []);
        if (current.indexOf(zoneId) === -1) {
            current.push(zoneId);
            kcm.rorcSettings.worldClockZones = current;
        }
    }

    function removeWorldClockZone(index) {
        const current = Array.from(kcm.rorcSettings.worldClockZones || []);
        if (index >= 0 && index < current.length) {
            current.splice(index, 1);
            kcm.rorcSettings.worldClockZones = current;
        }
    }

    DigitalClock.TimeZoneModel {
        id: timeZoneModel
    }

    DigitalClock.TimeZoneFilterProxy {
        id: timeZoneProxy
        sourceModel: timeZoneModel
        filterString: zoneSearchField.text
    }

    // ---- UI -------------------------------------------------------------

    Kirigami.FormLayout {
        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18nc("@title:section", "Colours")
        }

        RowLayout {
            Kirigami.FormData.label: i18nc("@label", "Secondary color:")

            spacing: Kirigami.Units.smallSpacing

            SecondaryButton {
                value: "accent"
                swatch: root.harmonious(Kirigami.Theme.highlightColor)
                Accessible.name: i18nc("@option:radio secondary color", "Follow the accent color")
                QQC2.ToolTip.text: Accessible.name
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
            }
            SecondaryButton {
                value: "off"
                swatch: root.neutralSwatch
                Accessible.name: i18nc("@option:radio secondary color", "Off")
                QQC2.ToolTip.text: Accessible.name
                QQC2.ToolTip.visible: hovered
                QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
            }
            Repeater {
                model: root.accentChoices.filter(choice => choice.color !== "#686b6f")
                delegate: SecondaryButton {
                    required property var modelData
                    readonly property color target: modelData.color === "" ? root.roBlue : modelData.color
                    value: Math.round(target.r * 255) + "," + Math.round(target.g * 255) + "," + Math.round(target.b * 255)
                    swatch: root.harmonious(target)
                    Accessible.name: modelData.name
                    QQC2.ToolTip.text: modelData.name
                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
                }
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18nc("@title:section", "Launcher")
        }

        QQC2.TextField {
            Kirigami.FormData.label: i18nc("@label:textbox", "Button label:")
            placeholderText: i18nc("@info:placeholder", "No label")
            text: kcm.rorcSettings.menuLabel
            onTextEdited: kcm.rorcSettings.menuLabel = text
        }

        QQC2.ComboBox {
            id: appNameFormatCombo
            Kirigami.FormData.label: i18nc("@label:listbox", "Application name format:")
            textRole: "text"
            valueRole: "value"
            model: [
                { value: 0, text: i18nc("@option:inlistbox application name format", "Name only") },
                { value: 1, text: i18nc("@option:inlistbox application name format", "Generic name only") },
                { value: 2, text: i18nc("@option:inlistbox application name format", "Name (generic)") },
                { value: 3, text: i18nc("@option:inlistbox application name format", "Generic (name)") }
            ]
            Component.onCompleted: currentIndex = Math.max(0, indexOfValue(kcm.rorcSettings.appNameFormat))
            onActivated: kcm.rorcSettings.appNameFormat = currentValue
        }

        QQC2.ComboBox {
            id: favoritesDisplayCombo
            Kirigami.FormData.label: i18nc("@label:listbox", "Favorites display:")
            textRole: "text"
            valueRole: "value"
            model: [
                { value: 0, text: i18nc("@option:inlistbox display mode", "Grid") },
                { value: 1, text: i18nc("@option:inlistbox display mode", "List") }
            ]
            Component.onCompleted: currentIndex = Math.max(0, indexOfValue(kcm.rorcSettings.favoritesDisplay))
            onActivated: kcm.rorcSettings.favoritesDisplay = currentValue
        }

        QQC2.ComboBox {
            id: applicationsDisplayCombo
            Kirigami.FormData.label: i18nc("@label:listbox", "Applications display:")
            textRole: "text"
            valueRole: "value"
            model: [
                { value: 0, text: i18nc("@option:inlistbox display mode", "Grid") },
                { value: 1, text: i18nc("@option:inlistbox display mode", "List") }
            ]
            Component.onCompleted: currentIndex = Math.max(0, indexOfValue(kcm.rorcSettings.applicationsDisplay))
            onActivated: kcm.rorcSettings.applicationsDisplay = currentValue
        }

        QQC2.ComboBox {
            id: primaryActionsCombo
            Kirigami.FormData.label: i18nc("@label:listbox", "Footer actions:")
            textRole: "text"
            valueRole: "value"
            model: [
                { value: 0, text: i18nc("@option:inlistbox footer actions", "Power") },
                { value: 1, text: i18nc("@option:inlistbox footer actions", "Session") },
                { value: 2, text: i18nc("@option:inlistbox footer actions", "Custom") },
                { value: 3, text: i18nc("@option:inlistbox footer actions", "Power and session") }
            ]
            Component.onCompleted: currentIndex = Math.max(0, indexOfValue(kcm.rorcSettings.primaryActions))
            onActivated: kcm.rorcSettings.primaryActions = currentValue
        }

        QQC2.CheckBox {
            text: i18nc("@option:check", "Sort alphabetically")
            checked: kcm.rorcSettings.alphaSort
            onToggled: kcm.rorcSettings.alphaSort = checked
        }

        QQC2.CheckBox {
            text: i18nc("@option:check", "Compact mode")
            checked: kcm.rorcSettings.compactMode
            onToggled: kcm.rorcSettings.compactMode = checked
        }

        QQC2.CheckBox {
            text: i18nc("@option:check", "Switch category on hover")
            checked: kcm.rorcSettings.switchCategoryOnHover
            onToggled: kcm.rorcSettings.switchCategoryOnHover = checked
        }

        QQC2.CheckBox {
            text: i18nc("@option:check", "Show recent files")
            checked: kcm.rorcSettings.showRecentFiles
            onToggled: kcm.rorcSettings.showRecentFiles = checked
        }

        QQC2.CheckBox {
            text: i18nc("@option:check", "Highlight newly installed applications")
            checked: kcm.rorcSettings.highlightNewlyInstalledApps
            onToggled: kcm.rorcSettings.highlightNewlyInstalledApps = checked
        }

        QQC2.CheckBox {
            text: i18nc("@option:check", "Swap panes")
            checked: kcm.rorcSettings.paneSwap
            onToggled: kcm.rorcSettings.paneSwap = checked
        }

        QQC2.CheckBox {
            text: i18nc("@option:check", "Show action button captions")
            checked: kcm.rorcSettings.showActionButtonCaptions
            onToggled: kcm.rorcSettings.showActionButtonCaptions = checked
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18nc("@title:section", "Weather")
        }

        QQC2.TextField {
            id: weatherSearchField
            Kirigami.FormData.label: i18nc("@label:textbox", "Location:")
            placeholderText: i18nc("@info:placeholder", "Search for a city")
            Component.onCompleted: {
                text = root.currentPlaceName();
                weatherSearchDelay.stop();
            }
            onTextChanged: weatherSearchDelay.restart()
            onAccepted: {
                weatherSearchDelay.stop();
                root.search();
            }
        }

        ListView {
            id: weatherResultsList
            implicitWidth: Kirigami.Units.gridUnit * 18
            implicitHeight: Kirigami.Units.gridUnit * 7
            visible: root.results.length > 0
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.results

            QQC2.ScrollBar.vertical: QQC2.ScrollBar {
                parent: weatherResultsList
                z: 2
                height: weatherResultsList.height
                anchors.right: parent.right
            }

            delegate: QQC2.ItemDelegate {
                required property var modelData

                width: weatherResultsList.width
                text: modelData.name
                onClicked: root.selectPlace(modelData)
            }
        }

        QQC2.Label {
            visible: root.searched && root.results.length === 0
            text: i18nc("@info", "No places found")
            opacity: 0.7
        }

        QQC2.ComboBox {
            id: temperatureUnitCombo
            Kirigami.FormData.label: i18nc("@label:listbox", "Temperature unit:")
            textRole: "text"
            valueRole: "value"
            model: [
                { value: 0, text: i18nc("@option:inlistbox temperature unit", "Celsius (°C)") },
                { value: 1, text: i18nc("@option:inlistbox temperature unit", "Fahrenheit (°F)") }
            ]
            Component.onCompleted: currentIndex = Math.max(0, indexOfValue(kcm.rorcSettings.temperatureUnit))
            onActivated: kcm.rorcSettings.temperatureUnit = currentValue
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18nc("@title:section", "Control Center")
        }

        QQC2.ComboBox {
            id: layoutCombo
            Kirigami.FormData.label: i18nc("@label:listbox", "Layout:")
            textRole: "text"
            valueRole: "value"
            model: [
                { value: "tray", text: i18nc("@option:inlistbox control center layout", "Tray (no side tabs)") },
                { value: "ro", text: i18nc("@option:inlistbox control center layout", "Classic") },
                { value: "kartlar", text: i18nc("@option:inlistbox control center layout", "Tiles") },
                { value: "halka", text: i18nc("@option:inlistbox control center layout", "Ring") },
                { value: "sekmeler", text: i18nc("@option:inlistbox control center layout", "Panel") }
            ]
            Component.onCompleted: currentIndex = Math.max(0, indexOfValue(kcm.rorcSettings.layout))
            onActivated: kcm.rorcSettings.layout = currentValue
        }

        QQC2.Button {
            text: i18nc("@action:button", "Reset tile order")
            icon.name: "edit-reset"
            onClicked: kcm.resetTileOrder()
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18nc("@title:section", "Clock")
        }

        QQC2.ComboBox {
            id: timeFormatCombo
            Kirigami.FormData.label: i18nc("@label:listbox", "Time format:")
            textRole: "text"
            valueRole: "value"
            model: [
                { value: 0, text: i18nc("@option:inlistbox time format", "12-hour") },
                { value: 1, text: i18nc("@option:inlistbox time format", "Use locale format") },
                { value: 2, text: i18nc("@option:inlistbox time format", "24-hour") }
            ]
            Component.onCompleted: currentIndex = Math.max(0, indexOfValue(kcm.rorcSettings.use24hFormat))
            onActivated: kcm.rorcSettings.use24hFormat = currentValue
        }

        QQC2.CheckBox {
            text: i18nc("@option:check", "Show seconds")
            checked: kcm.rorcSettings.showSeconds
            onToggled: kcm.rorcSettings.showSeconds = checked
        }

        QQC2.CheckBox {
            text: i18nc("@option:check", "Show date in panel")
            checked: kcm.rorcSettings.showDate
            onToggled: kcm.rorcSettings.showDate = checked
        }

        QQC2.ComboBox {
            id: firstDayCombo
            Kirigami.FormData.label: i18nc("@label:listbox", "First day of week:")
            textRole: "text"
            valueRole: "value"
            model: [
                { value: -1, text: i18nc("@option:inlistbox first day of week", "Use locale setting") },
                { value: 1, text: i18nc("@option:inlistbox first day of week", "Monday") },
                { value: 2, text: i18nc("@option:inlistbox first day of week", "Tuesday") },
                { value: 3, text: i18nc("@option:inlistbox first day of week", "Wednesday") },
                { value: 4, text: i18nc("@option:inlistbox first day of week", "Thursday") },
                { value: 5, text: i18nc("@option:inlistbox first day of week", "Friday") },
                { value: 6, text: i18nc("@option:inlistbox first day of week", "Saturday") },
                { value: 7, text: i18nc("@option:inlistbox first day of week", "Sunday") }
            ]
            Component.onCompleted: currentIndex = Math.max(0, indexOfValue(kcm.rorcSettings.firstDayOfWeek))
            onActivated: kcm.rorcSettings.firstDayOfWeek = currentValue
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18nc("@title:section", "World clocks")
        }

        ColumnLayout {
            Kirigami.FormData.label: i18nc("@label", "Cities:")
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            Repeater {
                model: kcm.rorcSettings.worldClockZones || []

                delegate: RowLayout {
                    required property int index
                    required property string modelData

                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    QQC2.Label {
                        Layout.fillWidth: true
                        readonly property string cityName: DigitalClock.TimeZonesI18n.i18nCity(modelData) || modelData
                        text: cityName !== modelData ? (cityName + " (" + modelData + ")") : modelData
                        elide: Text.ElideRight
                    }

                    QQC2.ToolButton {
                        icon.name: "list-remove"
                        QQC2.ToolTip.text: i18nc("@action:button", "Remove")
                        QQC2.ToolTip.visible: hovered
                        onClicked: root.removeWorldClockZone(index)
                    }
                }
            }

            QQC2.Button {
                icon.name: "list-add"
                text: i18nc("@action:button", "Add…")
                onClicked: {
                    zoneSearchField.text = "";
                    addZoneDialog.open();
                    zoneSearchField.forceActiveFocus();
                }
            }
        }
    }

    QQC2.Dialog {
        id: addZoneDialog
        title: i18nc("@title:dialog", "Add city")
        modal: true
        standardButtons: QQC2.Dialog.Cancel
        anchors.centerIn: QQC2.Overlay.overlay
        width: Math.min(root.width - Kirigami.Units.gridUnit * 2, Kirigami.Units.gridUnit * 24)
        height: Math.min(root.height - Kirigami.Units.gridUnit * 2, Kirigami.Units.gridUnit * 22)

        contentItem: ColumnLayout {
            spacing: Kirigami.Units.smallSpacing

            Kirigami.SearchField {
                id: zoneSearchField
                Layout.fillWidth: true
                placeholderText: i18nc("@info:placeholder", "Search city or time zone…")
            }

            QQC2.ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: zoneListView
                    clip: true
                    model: timeZoneProxy

                    delegate: QQC2.ItemDelegate {
                        required property string timeZoneId
                        required property string city
                        required property string region

                        width: zoneListView.width
                        text: city + (region ? (" — " + region) : "")
                        enabled: (kcm.rorcSettings.worldClockZones || []).indexOf(timeZoneId) === -1
                        onClicked: {
                            root.addWorldClockZone(timeZoneId);
                            addZoneDialog.close();
                        }
                    }
                }
            }
        }
    }

    component SecondaryButton: QQC2.AbstractButton {
        id: secondaryButton

        required property string value
        required property color swatch
        readonly property bool selected: kcm.roSecondarySettings.secondaryColor === value

        implicitWidth: root.colorCircleSize
        implicitHeight: root.colorCircleSize
        Accessible.role: Accessible.RadioButton
        Accessible.checked: selected
        onClicked: kcm.roSecondarySettings.secondaryColor = value

        background: Rectangle {
            radius: width / 2
            color: secondaryButton.swatch
            border.width: secondaryButton.selected || secondaryButton.visualFocus ? 2 : 0
            border.color: Kirigami.Theme.textColor

            Rectangle {
                visible: secondaryButton.value === "off"
                anchors.centerIn: parent
                width: parent.width * 0.7
                height: 2
                rotation: -45
                color: Kirigami.Theme.textColor
                opacity: 0.6
            }
        }

        contentItem: Kirigami.Icon {
            source: secondaryButton.selected ? "checkmark-symbolic" : "link"
            color: "white"
            visible: secondaryButton.selected || secondaryButton.value === "accent"
            implicitWidth: Kirigami.Units.iconSizes.small
            implicitHeight: Kirigami.Units.iconSizes.small
        }
    }
}
