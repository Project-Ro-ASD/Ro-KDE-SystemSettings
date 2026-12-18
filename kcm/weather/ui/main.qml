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

KCM.SimpleKCM {
    id: root

    property var results: []
    property var weatherRequest: null
    property bool searched: false

    function currentPlaceName() {
        const parts = String(kcm.rorcSettings.source || "").split("|");
        if (parts[0] === "openmeteo") {
            return parts.length >= 4 ? parts[3] : "";
        }
        if (parts[0] === "bbcukmet" && parts.length >= 3) {
            return parts[2];
        }
        return parts.length >= 3 ? parts[2] : "";
    }

    function formatCoordinate(value) {
        return Number(value).toFixed(4).replace(/\.?0+$/, "");
    }

    function parsePlaces(results) {
        const places = [];
        const list = Array.isArray(results) ? results : [];
        for (let i = 0; i < list.length; ++i) {
            const item = list[i];
            if (!item || item.name === undefined || item.latitude === undefined || item.longitude === undefined) {
                continue;
            }
            const name = String(item.name);
            const details = [name, item.admin1, item.country]
                .filter(part => part !== undefined && part !== null && String(part).length > 0)
                .join(", ");
            places.push({
                name: name,
                details: details,
                source: "openmeteo|" + root.formatCoordinate(item.latitude) + "|" + root.formatCoordinate(item.longitude) + "|" + name
            });
        }
        return places;
    }

    function search() {
        const text = weatherSearchField.text.trim();
        if (root.weatherRequest) {
            root.weatherRequest.abort();
            root.weatherRequest = null;
        }
        root.searched = false;
        if (text.length === 0) {
            root.results = [];
            return;
        }
        const language = String(Qt.locale().name || "en").slice(0, 2);
        const url = "https://geocoding-api.open-meteo.com/v1/search?name="
            + encodeURIComponent(text)
            + "&count=8&language=" + encodeURIComponent(language)
            + "&format=json";
        const request = new XMLHttpRequest();
        root.weatherRequest = request;
        request.onreadystatechange = function() {
            if (request.readyState !== XMLHttpRequest.DONE || root.weatherRequest !== request) {
                return;
            }
            root.weatherRequest = null;
            if (request.status !== 200) {
                root.results = [];
                root.searched = true;
                return;
            }
            let playlist = [];
            try {
                const payload = JSON.parse(request.responseText || "{}");
                playlist = payload.results || [];
            } catch (error) {
                playlist = [];
            }
            root.results = root.parsePlaces(playlist);
            root.searched = true;
        };
        request.open("GET", url);
        request.send();
    }

    function selectPlace(place) {
        if (root.weatherRequest) {
            root.weatherRequest.abort();
            root.weatherRequest = null;
        }
        kcm.rorcSettings.source = place.source;
        weatherSearchField.text = place.name;
        weatherSearchDelay.stop();
        root.results = [];
        root.searched = false;
    }

    Timer {
        id: weatherSearchDelay

        interval: 400
        repeat: false
        onTriggered: root.search()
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

        QQC2.Label {
            text: i18n("Weather data by Open-Meteo.com")
            font: Kirigami.Theme.smallFont
            opacity: 0.7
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
                text: modelData.details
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
