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

KCM.SimpleKCM {
    id: root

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

    Connections {
        target: kcm.rorcSettings
        function onSourceChanged() {
            // Defaults and Reset change the place without the search field.
            if (!weatherSearchField.activeFocus) {
                weatherSearchField.text = root.currentPlaceName();
                weatherSearchDelay.stop();
                root.results = [];
                root.searched = false;
            }
        }
    }

    Kirigami.FormLayout {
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

            KCM.SettingStateBinding {
                configObject: kcm.rorcSettings
                settingName: "source"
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

        SettingComboBox {
            Kirigami.FormData.label: i18nc("@label:listbox", "Temperature unit:")
            settingName: "temperatureUnit"
            model: [
                { value: 0, text: i18nc("@option:inlistbox temperature unit", "Celsius (°C)") },
                { value: 1, text: i18nc("@option:inlistbox temperature unit", "Fahrenheit (°F)") }
            ]
        }
    }

    // A combo box for one rorc key: follows the setting (also after Defaults
    // and Reset) and shows the KCM default indicator.
    component SettingComboBox: QQC2.ComboBox {
        id: settingCombo

        required property string settingName
        readonly property var settingValue: kcm.rorcSettings[settingName]

        textRole: "text"
        valueRole: "value"
        currentIndex: count > 0 ? Math.max(0, indexOfValue(settingValue)) : -1
        onActivated: kcm.rorcSettings[settingName] = currentValue

        KCM.SettingStateBinding {
            configObject: kcm.rorcSettings
            settingName: settingCombo.settingName
        }
    }

    component SettingCheckBox: QQC2.CheckBox {
        id: settingCheck

        required property string settingName

        checked: kcm.rorcSettings[settingName]
        onToggled: kcm.rorcSettings[settingName] = checked

        KCM.SettingStateBinding {
            configObject: kcm.rorcSettings
            settingName: settingCheck.settingName
        }
    }
}
