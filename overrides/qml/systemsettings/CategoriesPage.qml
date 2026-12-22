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
    id: mainColumn
    readonly property bool searchMode: searchField.text.length > 0
    property int categoryActivationSerial: 0

    Connections {
        target: systemsettings
        function onActiveCategoryRowChanged() {
            mainColumn.categoryActivationSerial += 1;
            // Ro: Forward must not lead to the menus of the previous category
            // (a search result can switch the category).
            SettingsNav.maxReachedLevel = SettingsNav.navLevel;
        }
    }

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

        height: Math.round((sizeHelper.implicitHeight + Kirigami.Units.smallSpacing * 2) * systemsettings.devicePixelRatio) / systemsettings.devicePixelRatio

        QQC2.ToolButton {
            id: sizeHelper
            visible: false
            icon.name: "go-previous"
        }

        contentItem: RowLayout {
            id: rowLayout
            anchors.fill: parent
            spacing: Kirigami.Units.smallSpacing

            Keys.onDownPressed: event => {
                categoryView.currentIndex = 0;
                event.accepted = false;
            }

            // Modern < and > navigation buttons
            NavButton {
                symbol: "<"
                enabled: false
                tooltip: i18nc("@action:button go back", "Back")
            }

            NavButton {
                symbol: ">"
                enabled: SettingsNav.maxReachedLevel > 0
                tooltip: i18nc("keyboard label", "Forward")
                onClicked: {
                    SettingsNav.goForward();
                }
            }

            Kirigami.SearchField {
                id: searchField

                focus: !Kirigami.InputMethod.willShowOnActive
                Layout.fillWidth: true
                // Ro: filter once typing pauses, not on every key; each filter run
                // rebuilds the whole list. The first letter and clearing apply at
                // once because they also switch the list's model.
                property string appliedFilter: ""
                function applyFilter() {
                    searchDelay.stop();
                    appliedFilter = text;
                    systemsettings.searchModel.filterRegExp = text;
                }
                onTextChanged: {
                    if (text.length === 0 || appliedFilter.length === 0) {
                        applyFilter();
                    } else {
                        searchDelay.restart();
                    }
                }
                onAccepted: applyFilter()
                Timer {
                    id: searchDelay
                    interval: 120
                    onTriggered: searchField.applyFilter()
                }

                KeyNavigation.right: hamburgerMenuButton
                KeyNavigation.down: categoryView
                KeyNavigation.backtab: KeyNavigation.left
                KeyNavigation.tab: KeyNavigation.right

                Keys.onDownPressed: event => {
                    applyFilter();
                    rowLayout.Keys.downPressed(event);
                }
                onActiveFocusChanged: {
                    if (activeFocus) {
                        systemsettings.giveFocus();
                    }
                }
            }

            RoSidebar.HamburgerMenuButton {
                id: hamburgerMenuButton
                palette.buttonText: sidebarPalette.buttonText

                KeyNavigation.left: searchField
                KeyNavigation.down: categoryView
                KeyNavigation.backtab: KeyNavigation.left
                KeyNavigation.tab: KeyNavigation.down

                Keys.onDownPressed: event => rowLayout.Keys.downPressed(event)
            }
        }
    }

    property Item __placeholder: Loader {
        parent: mainColumn
        anchors.centerIn: parent
        width: parent.width - (Kirigami.Units.gridUnit * 4)
        opacity: categoryView.count === 0 ? 1 : 0
        active: opacity > 0
        visible: active
        Behavior on opacity {
            NumberAnimation {
                duration: Kirigami.Units.longDuration
                easing.type: Easing.InOutQuad
            }
        }
        sourceComponent: Kirigami.PlaceholderMessage {
            width: parent.width
            icon.name: "edit-none"
            text: i18nc("A search yielded no results", "No items matching your search")
        }
    }

    Binding {
        target: categoryView
        property: "currentIndex"
        value: mainColumn.searchMode
            ? systemsettings.activeSearchRow
            : systemsettings.activeCategoryRow
    }

    // Ro: a page loads on the main thread and freezes the window until it is
    // done. Show the clicked row as selected first, then load the page.
    Timer {
        id: pendingLoad
        property int row: -1
        property string title: ""
        property bool drills: false
        interval: 32
        onTriggered: {
            mainColumn.openRow(row, title, drills);
            row = -1;
        }
    }

    function openRow(row: int, title: string, drills: bool): void {
        const activationBefore = mainColumn.categoryActivationSerial;
        // Clicking the category that is already active again (after
        // Back) does not change activeCategoryRow; open it anyway.
        const alreadyActive = systemsettings.activeCategoryRow === row;
        systemsettings.loadModule(categoryView.model.index(row, 0));
        // loadModule() may return after native unsaved-changes Cancel.
        // A startup subcategory row can equal another top-level row;
        // only a new native activation confirms this selection.
        if (!mainColumn.searchMode && drills
            && (alreadyActive || mainColumn.categoryActivationSerial !== activationBefore)
            && systemsettings.activeCategoryRow === row) {
            SettingsNav.level1Title = title;
            SettingsNav.activeCategoryIndex = row;
            SettingsNav.maxReachedLevel = 1;
            SettingsNav.goToLevel(1);
        }
    }

    ListView {
        id: categoryView

        // The clicked row belongs to the old model.
        onModelChanged: {
            pendingLoad.stop();
            pendingLoad.row = -1;
        }

        model: mainColumn.searchMode ? systemsettings.searchModel : systemsettings.categoryModel

        activeFocusOnTab: true
        keyNavigationWraps: true
        Accessible.role: Accessible.List

        KeyNavigation.up: searchField
        KeyNavigation.backtab: hamburgerMenuButton
        Keys.onUpPressed: event => {
            if (categoryView.currentIndex === 0) {
                categoryView.currentIndex = -1;
            }
            event.accepted = false;
        }
        Keys.onTabPressed: {
            systemsettings.focusNext();
        }

        section {
            property: "categoryDisplayRole"
            delegate: Kirigami.ListSectionHeader {
                required property string section

                width: ListView.view.width
                label: section
            }
        }

        delegate: RoSidebar.CategoryItem {
            foregroundColor: sidebarPalette.text
            selectionForegroundColor: sidebarPalette.highlightedText
            id: delegate

            required property int index
            required property var model
            required property bool isCategory
            required property int depth
            required property bool isKCM
            required property string iconName

            text: model.display
            icon.name: iconName

            // Every category opens its list, also one with a single page
            // (Accessibility drills into the kcm_access pages from there).
            showArrow: isCategory && !mainColumn.searchMode

            leadingPadding: (depth > 1 && searchField.text.length > 0) ? (( depth - 1 ) * Kirigami.Units.iconSizes.smallMedium) + Kirigami.Units.largeSpacing : 0

            hoverEnabled: !isCategory || !mainColumn.searchMode
            enabled: !isCategory || !mainColumn.searchMode

            highlighted: pendingLoad.row >= 0 ? pendingLoad.row === index : ListView.isCurrentItem

            onClicked: {
                if (!enabled) { return; }
                pendingLoad.title = model.display;
                pendingLoad.drills = showArrow || isCategory;
                pendingLoad.row = index;
                pendingLoad.restart();
            }
            onFocusChanged: {
                if (isCategory && mainColumn.searchMode) {
                    return;
                }
                if (focus) {
                    categoryView.positionViewAtIndex(index, ListView.Contain);
                }
            }
            Keys.onEnterPressed: clicked();
            Keys.onReturnPressed: clicked();

            Keys.onLeftPressed: {
                if (LayoutMirroring.enabled) {
                    clicked();
                }
            }
            Keys.onRightPressed: {
                if (!LayoutMirroring.enabled) {
                    clicked();
                }
            }
        }
    }
}
