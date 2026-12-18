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
import org.kde.plasma.private.digitalclock as DigitalClock

KCM.SimpleKCM {
    id: root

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

    Kirigami.FormLayout {
        SettingComboBox {
            Kirigami.FormData.label: i18nc("@label:listbox", "Time format:")
            settingName: "use24hFormat"
            model: [
                { value: 0, text: i18nc("@option:inlistbox time format", "12-hour") },
                { value: 1, text: i18nc("@option:inlistbox time format", "Use locale format") },
                { value: 2, text: i18nc("@option:inlistbox time format", "24-hour") }
            ]
        }

        SettingCheckBox {
            text: i18nc("@option:check", "Show seconds")
            settingName: "showSeconds"
        }

        SettingCheckBox {
            text: i18nc("@option:check", "Show date in panel")
            settingName: "showDate"
        }

        SettingComboBox {
            Kirigami.FormData.label: i18nc("@label:listbox", "First day of week:")
            settingName: "firstDayOfWeek"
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
