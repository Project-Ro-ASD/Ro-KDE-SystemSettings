/*
   SPDX-FileCopyrightText: 2017 Marco Martin <mart@kde.org>
   SPDX-License-Identifier: LGPL-2.0-only
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.systemsettings
import org.kde.systemsettings.nav 1.0
import "." as RoSidebar

Kirigami.ScrollablePage {
    id: subCategoryColumn
    title: SettingsNav.level1Title !== "" ? SettingsNav.level1Title : (systemsettings.subCategoryModel.title !== "" ? systemsettings.subCategoryModel.title : i18n("Settings"))

    Kirigami.Theme.colorSet: Kirigami.Theme.View
    Kirigami.Theme.inherit: false

    SystemPalette {
        id: sidebarPalette
        colorGroup: SystemPalette.Active
    }

    background: Rectangle {
        color: sidebarPalette.window
    }

    header: Kirigami.AbstractApplicationHeader {
        id: pageHeader

        background: Rectangle {
            color: sidebarPalette.window
        }

        contentItem: RowLayout {
            id: rowLayout
            anchors.fill: parent
            spacing: Kirigami.Units.smallSpacing

            Keys.onDownPressed: event => {
                subCategoryView.currentIndex = 0;
                event.accepted = false;
            }

            // Modern < and > navigation buttons
            NavButton {
                id: backNavBtn
                symbol: "<"
                enabled: true
                tooltip: i18nc("@action:button go back", "Back")
                onClicked: {
                    SettingsNav.goBack();
                }
            }

            NavButton {
                id: forwardNavBtn
                symbol: ">"
                enabled: SettingsNav.maxReachedLevel > 1
                tooltip: i18nc("keyboard label", "Forward")
                onClicked: {
                    SettingsNav.goForward();
                }
            }

            QQC2.Label {
                id: headerTitle
                color: sidebarPalette.windowText
                Layout.fillWidth: true
                Layout.fillHeight: true
                text: subCategoryColumn.title
                font.bold: true
                font.pixelSize: 14
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }

            RoSidebar.HamburgerMenuButton {
                id: hamburgerMenuButton
                palette.buttonText: sidebarPalette.buttonText

                KeyNavigation.left: forwardNavBtn
                KeyNavigation.down: subCategoryView
                KeyNavigation.tab: KeyNavigation.down

                Keys.onDownPressed: event => {
                    rowLayout.Keys.downPressed(event);
                }
            }
        }
    }

    // Ro: show the clicked row as selected first, then load (see CategoriesPage).
    Timer {
        id: pendingLoad
        property int row: -1
        property string title: ""
        property bool isAccess: false
        property bool drills: false
        property bool firstChild: false
        interval: 32
        onTriggered: {
            const modelIndex = subCategoryView.model.index(row, 0);
            if (drills) {
                SettingsNav.level2Title = title;
                SettingsNav.level2IsAccess = isAccess;
                // Ro: another category in between emptied the list, but the new
                // index can equal the old one and then nothing would refill it.
                SettingsNav.level2Index = null;
                SettingsNav.level2Index = isAccess ? null : modelIndex;
                SettingsNav.activeSubCategoryIndex = row;
                SettingsNav.maxReachedLevel = 2;
                SettingsNav.goToLevel(2);
            } else {
                SettingsNav.maxReachedLevel = 1;
                SettingsNav.goToLevel(1);
            }
            // A subcategory without its own page opens its first module.
            systemsettings.loadModule(firstChild ? subCategoryView.model.index(0, 0, modelIndex) : modelIndex);
            row = -1;
        }
    }

    ListView {
        id: subCategoryView

        anchors.fill: parent
        model: systemsettings.subCategoryModel
        currentIndex: systemsettings.activeSubCategoryRow
        activeFocusOnTab: true
        keyNavigationWraps: true
        Accessible.role: Accessible.List

        KeyNavigation.up: backNavBtn
        KeyNavigation.backtab: hamburgerMenuButton

        Keys.onUpPressed: event => {
            if (subCategoryView.currentIndex === 0) {
                subCategoryView.currentIndex = -1;
            }
            event.accepted = false;
        }
        Keys.onTabPressed: event => {
            systemsettings.focusNext();
        }

        onCountChanged: {
            if (count > 1) {
                if (root.pageStack.depth < 2) {
                    root.pageStack.push(subCategoryColumn);
                }
            }
        }

        Connections {
            target: systemsettings
            function onActiveSubCategoryRowChanged() {
                subCategoryView.currentIndex = systemsettings.activeSubCategoryRow;
                if (systemsettings.activeSubCategoryRow >= 0 && subCategoryView.count > 1) {
                    subCategoryView.forceActiveFocus();
                    if (systemsettings.subCategoryModel.title !== "") {
                        SettingsNav.level1Title = systemsettings.subCategoryModel.title;
                    }
                    if (!mainColumn.searchMode && SettingsNav.navLevel === 0) {
                        SettingsNav.goToLevel(1);
                    }
                }
            }
        }

        delegate: RoSidebar.CategoryItem {
            foregroundColor: sidebarPalette.text
            selectionForegroundColor: sidebarPalette.highlightedText
            id: delegate

            required property int index
            required property var model
            required property int depth
            required property string iconName
            required property bool isCategory

            readonly property bool isAccess: model.isKCM === true && model.iconName === "preferences-desktop-accessibility"
            readonly property bool hasChildren: isCategory && subCategoryView.model.rowCount(subCategoryView.model.index(index, 0)) > 0

            text: model.display
            icon.name: model.iconName

            leadingPadding: depth > 2 ? (( depth - 2 ) * Kirigami.Units.iconSizes.smallMedium) + Kirigami.Units.largeSpacing : 0

            // The Accessibility KCM has its own drill-down page. Match it by its
            // (untranslated) module icon from kcm_access.json instead of the
            // localized display name; the model exposes no module id role.
            // Subcategories (e.g. Colors & Themes, Window Management) open their
            // own list, like the stock sidebar does.
            showArrow: isAccess || hasChildren

            highlighted: pendingLoad.row >= 0 ? pendingLoad.row === index : ListView.isCurrentItem

            onClicked: {
                pendingLoad.title = model.display;
                pendingLoad.isAccess = isAccess;
                pendingLoad.drills = showArrow;
                pendingLoad.firstChild = hasChildren && !model.isKCM;
                pendingLoad.row = index;
                pendingLoad.restart();
            }
            onFocusChanged: {
                if (focus) {
                    subCategoryView.positionViewAtIndex(index, ListView.Contain);
                }
            }
            Keys.onEnterPressed: clicked();
            Keys.onReturnPressed: clicked();

            Keys.onEscapePressed: SettingsNav.goBack();

            Keys.onLeftPressed: {
                if (!LayoutMirroring.enabled) {
                    SettingsNav.goBack();
                }
            }
            Keys.onRightPressed: {
                if (LayoutMirroring.enabled) {
                    SettingsNav.goBack();
                }
            }
        }
    }
}
