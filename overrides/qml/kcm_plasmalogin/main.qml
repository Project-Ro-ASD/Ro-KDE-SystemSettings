/*
    SPDX-FileCopyrightText: 2020 David Redondo <kde@david-redondo.de>
    SPDX-FileCopyrightText: 2024 Kristen McWilliam <kmcwilliampublic@gmail.com>
    SPDX-FileCopyrightText: 2024 Jakob Petsovits <jpetso@petsovits.com>
    SPDX-FileCopyrightText: 2025 Oliver Beard <olib141@outlook.com>
    SPDX-FileCopyrightText: 2026 Kayseri Design Modern Overrides

    SPDX-License-Identifier: GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.kitemmodels as ItemModels

import org.kde.private.kcms.plasmalogin

KCM.SimpleKCM {
    id: root

    // Ro: every kcm.settings and kcm.userModel read makes the KCM parse all
    // plasmalogin configuration files again (plasma-login-manager 6.8.4).
    // Both objects live as long as the KCM, so read them once.
    readonly property var loginSettings: kcm.settings
    readonly property var loginUsers: kcm.userModel

    implicitHeight: Kirigami.Units.gridUnit * 45
    implicitWidth: Kirigami.Units.gridUnit * 42

    component ModernRadio: QQC2.RadioButton {
        id: radioCtrl
        indicator: Rectangle {
            implicitWidth: 20
            implicitHeight: 20
            radius: 10
            color: radioCtrl.checked ? Kirigami.Theme.highlightColor : Kirigami.Theme.backgroundColor
            border.color: radioCtrl.checked ? Kirigami.Theme.highlightColor : (radioCtrl.hovered ? Kirigami.Theme.highlightColor : Kirigami.Theme.disabledTextColor)
            border.width: radioCtrl.checked ? 0 : 1.5

            Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
            Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

            Rectangle {
                anchors.centerIn: parent
                width: 8
                height: 8
                radius: 4
                color: Kirigami.Theme.highlightedTextColor
                opacity: radioCtrl.checked ? 1.0 : 0.0
                scale: radioCtrl.checked ? 1.0 : 0.3

                Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutBack } }
            }
        }
    }

    actions: [
        Kirigami.Action {
            text: i18nc("@action:button", "Apply Plasma Settings…")
            icon.name: "plasma"
            onTriggered: syncSheet.open()
        },
        Kirigami.Action {
            text: i18nc("@action:button", "Configure Appearance…")
            icon.name: "edit-image-symbolic"
            onTriggered: kcm.push("Appearance.qml")
        }
    ]

    header: Kirigami.InlineMessage {
        id: errorMessage
        position: Kirigami.InlineMessage.Position.Header
        type: Kirigami.MessageType.Error
        showCloseButton: true
        Connections {
            target: kcm

            function onErrorOccurred(untranslatedMessage) {
                errorMessage.text = i18n(untranslatedMessage);
                errorMessage.visible = untranslatedMessage.length > 0
            }

            function onSyncAttempted() {
                syncSheet.close()
            }
        }
    }

    Kirigami.PromptDialog {
        id: syncSheet

        padding: Kirigami.Units.largeSpacing
        standardButtons: Kirigami.Dialog.Cancel

        title: i18nc("@title:window", "Apply Plasma Settings")
        subtitle: i18n("This will make the Plasma login screen reflect your customizations to the following Plasma settings:") +
                xi18nc("@info", "<para><list><item>Color scheme</item><item>Cursor theme and size</item><item>Font and font rendering</item><item>NumLock preference</item><item>Plasma theme</item><item>Scaling DPI</item><item>Screen configuration</item><item>Keyboard layouts</item></list></para>") +
                i18n("Please note that theme files must be installed globally to be reflected on the Plasma login screen.")

        customFooterActions: [
            Kirigami.Action {
                text: i18nc("@action:button", "Apply")
                icon.name: "dialog-ok-apply"
                onTriggered: kcm.synchronizeSettings()
            },
            Kirigami.Action {
                text: i18nc("@action:button", "Reset to Default Settings")
                icon.name: "edit-undo"
                onTriggered: kcm.resetSynchronizedSettings()
            }
        ]
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Kirigami.Units.largeSpacing

        // ==========================================
        // SECTION 1: Otomatik Oturum Aç
        // ==========================================
        Kirigami.Heading {
            level: 4
            text: i18nc("@title:group", "Auto-login")
            font.weight: Font.DemiBold
            Layout.leftMargin: Kirigami.Units.smallSpacing
        }

        Rectangle {
            Layout.fillWidth: true
            radius: 12
            Kirigami.Theme.inherit: false
            Kirigami.Theme.colorSet: Kirigami.Theme.View
            color: Kirigami.Theme.backgroundColor
            border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)
            border.width: 1
            implicitHeight: autoCol.implicitHeight + Kirigami.Units.largeSpacing * 2

            ColumnLayout {
                id: autoCol
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: Kirigami.Units.largeSpacing
                }
                spacing: Kirigami.Units.mediumSpacing

                // Row 1: Enable switch
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.mediumSpacing

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        QQC2.Label {
                            text: i18nc("@option:check", "Automatically log in")
                            font.weight: Font.DemiBold
                        }
                        QQC2.Label {
                            text: i18n("Log in to session automatically without prompting for password")
                            color: Kirigami.Theme.disabledTextColor
                            font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                        }
                    }

                    QQC2.Switch {
                        id: autologinBox
                        checked: root.loginSettings.user != ""
                        KCM.SettingHighlighter {
                            highlight: (root.loginSettings.user != "" && root.loginSettings.defaultUser == "") ||
                                        (root.loginSettings.user == "" && root.loginSettings.defaultUser != "")
                        }
                        onToggled: {
                            if (checked) {
                                // Plasma 6.8 (plasma-login-manager 5cbc989): store the user name, prefer the current user
                                root.loginSettings.user = autologinUser.indexOfValue(kcm.currentUser) !== -1 ? kcm.currentUser : autologinUser.valueAt(0)
                                root.loginSettings.session = autologinSession.valueAt(0)
                            } else {
                                root.loginSettings.user = ""
                                root.loginSettings.session = ""
                            }
                            autologinMessage.visible = checked && kcm.KDEWalletAvailable();
                        }
                    }
                }

                // Row 2: User selector
                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                    visible: autologinBox.checked
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.mediumSpacing
                    visible: autologinBox.checked

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        QQC2.Label {
                            text: i18nc("@label:listbox, the following combobox selects the user to log in automatically", "User")
                            font.weight: Font.DemiBold
                        }
                    }

                    QQC2.ComboBox {
                        id: autologinUser
                        implicitWidth: Kirigami.Units.gridUnit * 14
                        model: root.loginUsers
                        textRole: "display"
                        valueRole: "name"
                        onActivated: root.loginSettings.user = currentValue
                        KCM.SettingStateBinding {
                            visible: autologinBox.checked
                            configObject: root.loginSettings
                            settingName: "User"
                            extraEnabledConditions: autologinBox.checked
                        }
                        Component.onCompleted: updateSelectedUser()
                        function updateSelectedUser() {
                            currentIndex = indexOfValue(root.loginSettings.user);
                        }
                        Connections {
                            target: root.loginSettings
                            function onUserChanged() { autologinUser.updateSelectedUser(); }
                        }
                    }
                }

                // Row 3: Session selector
                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                    visible: autologinBox.checked
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.mediumSpacing
                    visible: autologinBox.checked

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        QQC2.Label {
                            text: i18nc("@label:listbox, the following combobox selects the session that is started automatically", "Session")
                            font.weight: Font.DemiBold
                        }
                    }

                    QQC2.ComboBox {
                        id: autologinSession
                        implicitWidth: Kirigami.Units.gridUnit * 14
                        model: kcm.sessionModel
                        textRole: "display"
                        valueRole: "fileName"
                        onActivated: root.loginSettings.session = currentValue
                        KCM.SettingStateBinding {
                            visible: autologinBox.checked
                            configObject: root.loginSettings
                            settingName: "Session"
                            extraEnabledConditions: autologinBox.checked
                        }
                        Component.onCompleted: updateCurrentIndex()
                        function updateCurrentIndex() {
                            currentIndex = indexOfValue(root.loginSettings.session);
                        }
                        Connections {
                            target: root.loginSettings
                            function onSessionChanged() { autologinSession.updateCurrentIndex(); }
                        }
                    }
                }

                // Row 4: Relogin immediately
                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                    visible: autologinBox.checked
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.mediumSpacing
                    visible: autologinBox.checked

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        QQC2.Label {
                            text: i18nc("@option:check", "Log in again immediately after logging off")
                            font.weight: Font.DemiBold
                        }
                    }

                    QQC2.Switch {
                        checked: root.loginSettings.relogin
                        onToggled: root.loginSettings.relogin = checked
                        KCM.SettingStateBinding {
                            configObject: root.loginSettings
                            settingName: "Relogin"
                            extraEnabledConditions: autologinBox.checked
                        }
                    }
                }

                Kirigami.InlineMessage {
                    id: autologinMessage
                    Layout.fillWidth: true
                    visible: false
                    type: Kirigami.MessageType.Warning
                    text: xi18nc("@info", "Auto-login does not support unlocking your KDE Wallet automatically, so it will ask you to unlock it every time you log in.\n\nTo avoid this, you can change the wallet to have a blank password.")
                    actions: Kirigami.Action {
                        text: i18n("Open KDE Wallet Settings")
                        icon.name: "kwalletmanager"
                        onTriggered: kcm.openKDEWallet();
                    }
                }
            }
        }

        // ==========================================
        // SECTION 2: Varsayılanlar
        // ==========================================
        Kirigami.Heading {
            level: 4
            text: i18nc("@title:group", "Defaults")
            font.weight: Font.DemiBold
            Layout.leftMargin: Kirigami.Units.smallSpacing
            Layout.topMargin: Kirigami.Units.smallSpacing
        }

        Rectangle {
            Layout.fillWidth: true
            radius: 12
            Kirigami.Theme.inherit: false
            Kirigami.Theme.colorSet: Kirigami.Theme.View
            color: Kirigami.Theme.backgroundColor
            border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.08)
            border.width: 1
            implicitHeight: defCol.implicitHeight + Kirigami.Units.largeSpacing * 2

            ColumnLayout {
                id: defCol
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: Kirigami.Units.largeSpacing
                }
                spacing: Kirigami.Units.mediumSpacing

                // Group 1: Default User
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.mediumSpacing

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        QQC2.Label {
                            text: i18nc("@label", "Default user")
                            font.weight: Font.DemiBold
                        }
                        QQC2.Label {
                            text: i18n("User selected by default on login screen")
                            color: Kirigami.Theme.disabledTextColor
                            font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                        }
                    }

                    ColumnLayout {
                        spacing: Kirigami.Units.smallSpacing

                        QQC2.ButtonGroup {
                            id: preselectedUserGroup
                        }

                        ModernRadio {
                            QQC2.ButtonGroup.group: preselectedUserGroup
                            autoExclusive: false
                            text: i18nc("@option:radio", "Last logged-in user")
                            checked: root.loginSettings.preselectedUser == ""
                            onToggled: { if (checked) root.loginSettings.preselectedUser = ""; }
                            KCM.SettingHighlighter {
                                highlight: root.loginSettings.preselectedUser != root.loginSettings.defaultPreselectedUser
                            }
                        }

                        RowLayout {
                            spacing: Kirigami.Units.smallSpacing

                            ModernRadio {
                                id: customPreselectedUserRadioButton
                                QQC2.ButtonGroup.group: preselectedUserGroup
                                autoExclusive: false
                                checked: root.loginSettings.preselectedUser != ""
                                onToggled: {
                                    if (checked) {
                                        root.loginSettings.preselectedUser = customPreselectedUserComboBox.indexOfValue(kcm.currentUser) !== -1
                                            ? kcm.currentUser
                                            : customPreselectedUserComboBox.valueAt(0)
                                    }
                                }
                                KCM.SettingHighlighter {
                                    highlight: root.loginSettings.preselectedUser != root.loginSettings.defaultPreselectedUser
                                }
                            }

                            QQC2.ComboBox {
                                id: customPreselectedUserComboBox
                                implicitWidth: Kirigami.Units.gridUnit * 13
                                model: root.loginUsers
                                textRole: "display"
                                valueRole: "name"
                                onActivated: root.loginSettings.preselectedUser = currentValue

                                Component.onCompleted: updateSelectedUser()
                                Connections {
                                    target: root.loginSettings
                                    function onPreselectedUserChanged() { customPreselectedUserComboBox.updateSelectedUser(); }
                                }

                                function updateSelectedUser() {
                                    currentIndex = indexOfValue(root.loginSettings.preselectedUser);
                                }

                                KCM.SettingStateBinding {
                                    visible: customPreselectedUserRadioButton.checked
                                    configObject: root.loginSettings
                                    settingName: "PreselectedUser"
                                    extraEnabledConditions: customPreselectedUserRadioButton.checked
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.06)
                }

                // Group 2: Default Session
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.mediumSpacing

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        QQC2.Label {
                            text: i18nc("@label", "Default session")
                            font.weight: Font.DemiBold
                        }
                        QQC2.Label {
                            text: i18n("Desktop environment session selected by default")
                            color: Kirigami.Theme.disabledTextColor
                            font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                        }
                    }

                    ColumnLayout {
                        spacing: Kirigami.Units.smallSpacing

                        QQC2.ButtonGroup {
                            id: preselectedSessionGroup
                        }

                        ModernRadio {
                            QQC2.ButtonGroup.group: preselectedSessionGroup
                            autoExclusive: false
                            text: i18nc("@option:radio", "Last logged-in session")
                            checked: root.loginSettings.preselectedSession == ""
                            onToggled: { if (checked) root.loginSettings.preselectedSession = ""; }
                            KCM.SettingHighlighter {
                                highlight: root.loginSettings.preselectedSession != root.loginSettings.defaultPreselectedSession
                            }
                        }

                        RowLayout {
                            spacing: Kirigami.Units.smallSpacing

                            ModernRadio {
                                id: customPreselectedSessionRadioButton
                                QQC2.ButtonGroup.group: preselectedSessionGroup
                                autoExclusive: false
                                checked: root.loginSettings.preselectedSession != ""
                                onToggled: {
                                    if (checked) {
                                        root.loginSettings.preselectedSession = customPreselectedSessionComboBox.valueAt(0);
                                    }
                                }
                                KCM.SettingHighlighter {
                                    highlight: root.loginSettings.preselectedSession != root.loginSettings.defaultPreselectedSession
                                }
                            }

                            QQC2.ComboBox {
                                id: customPreselectedSessionComboBox
                                implicitWidth: Kirigami.Units.gridUnit * 13
                                model: kcm.sessionModel
                                textRole: "display"
                                valueRole: "fileName"
                                onActivated: root.loginSettings.preselectedSession = currentValue

                                Component.onCompleted: updateCurrentIndex()
                                Connections {
                                    target: root.loginSettings
                                    function onPreselectedSessionChanged() { customPreselectedSessionComboBox.updateCurrentIndex(); }
                                }

                                function updateCurrentIndex() {
                                    currentIndex = indexOfValue(root.loginSettings.preselectedSession);
                                }

                                KCM.SettingStateBinding {
                                    visible: customPreselectedSessionRadioButton.checked
                                    configObject: root.loginSettings
                                    settingName: "PreselectedSession"
                                    extraEnabledConditions: customPreselectedSessionRadioButton.checked
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
