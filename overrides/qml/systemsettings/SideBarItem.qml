/*
   SPDX-FileCopyrightText: 2017 Marco Martin <mart@kde.org>
   SPDX-FileCopyrightText: 2023 ivan tkachenko <me@ratijas.tk>
   SPDX-License-Identifier: LGPL-2.0-only
*/

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kirigami.layouts as KirigamiLayouts
import org.kde.systemsettings.nav 1.0

Kirigami.ApplicationItem {
    id: root

    // Strictly single-column sidebar layout - absolutely no side-by-side multiple panels
    implicitWidth: Math.round(Kirigami.Units.gridUnit * 17)
    wideScreen: false

    pageStack.initialPage: mainColumn
    pageStack.defaultColumnWidth: root.width
    // Fix each page to defaultColumnWidth (= this sidebar's width). This keeps
    // one column at large fonts without SingleColumn restoring the old page
    // when clicking the search header after Back on the tested KDE stack.
    pageStack.columnView.columnResizeMode: KirigamiLayouts.ColumnView.FixedColumns

    property alias searchMode: mainColumn.searchMode
    readonly property real headerHeight: mainColumn.header ? mainColumn.header.height : 48

    CategoriesPage {
        id: mainColumn
        focus: true
    }

    SubCategoryPage {
        id: subCategoryColumn
        enabled: pageStack.visibleItems.includes(subCategoryColumn)
    }

    readonly property Item subSubCategoryColumn: accessibilityLoader.item

    // Level-2 list: Accessibility pages or a subcategory's modules. Keep it after first use;
    // do not unload KCMs or discard settings when navigating back.
    Loader {
        id: accessibilityLoader
        active: false
        visible: false
        source: "SubSubCategoryPage.qml"
    }
    Binding {
        target: root.subSubCategoryColumn
        property: "enabled"
        when: root.subSubCategoryColumn !== null
        value: root.pageStack.visibleItems.includes(root.subSubCategoryColumn)
    }

    Component.onCompleted: {
        // A directly opened KCM can already have pushed its category page.
        SettingsNav.navLevel = Math.max(0, pageStack.currentIndex);
        SettingsNav.maxReachedLevel = SettingsNav.navLevel;
    }

    Connections {
        target: SettingsNav

        function onRequestGoToLevel(lvl) {
            // Transfer keyboard focus to the destination page as well.
            if (lvl === 0) {
                mainColumn.forceActiveFocus();
                pageStack.currentIndex = 0;
            } else if (lvl === 1) {
                if (pageStack.depth < 2) {
                    pageStack.push(subCategoryColumn);
                }
                subCategoryColumn.forceActiveFocus();
                pageStack.currentIndex = 1;
            } else if (lvl === 2) {
                if (pageStack.depth < 2) {
                    pageStack.push(subCategoryColumn);
                }
                if (pageStack.depth < 3) {
                    accessibilityLoader.active = true;
                    if (!subSubCategoryColumn) {
                        console.warn("Ro level-2 navigation page failed to load");
                        SettingsNav.navLevel = Math.max(0, pageStack.currentIndex);
                        return;
                    }
                    pageStack.push(subSubCategoryColumn);
                }
                subSubCategoryColumn.forceActiveFocus();
                pageStack.currentIndex = 2;
            }
        }
    }
}
