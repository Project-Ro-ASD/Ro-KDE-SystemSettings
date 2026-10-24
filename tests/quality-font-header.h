// SPDX-License-Identifier: GPL-3.0-or-later
// Test only: keyboard access to the Ro pill, original KDE dialog, Cancel only.
#include <QAccessible>

static QJsonObject fontHeaderKeyboard(QWidget *window, const QString &output)
{
    QQuickWidget *host = nullptr;
    QQuickItem *pill = nullptr;
    for (auto *widget : window->findChildren<QQuickWidget *>()) {
        pill = findQuickItem(widget->rootObject(), [](QQuickItem *item) {
            return item->objectName() == "roAdjustAllFonts";
        });
        if (!pill) pill = findQuickItem(widget->rootObject(), [](QQuickItem *item) {
            const auto text = item->property("text").toString();
            if (!text.contains("Adjust All Fonts") && !text.contains("Tümünü Ayarla")) return false;
            auto *accessible = QAccessible::queryAccessibleInterface(item);
            return accessible && accessible->role() == QAccessible::Button;
        });
        if (pill) { host = widget; break; }
    }
    if (!pill || !host) return {{"verified", false}, {"reason", "Fonts action not found"}};
    const auto before = configBytes();
    auto *setting = fontsSetting(window);
    const auto fonts = [setting] {
        QVariantMap values;
        if (setting) for (auto *name : {"font", "fixed", "smallestReadableFont", "toolBarFont", "menuFont", "activeFont"})
            values.insert(QString::fromLatin1(name), setting->property(name));
        return values;
    };
    const auto originalFonts = fonts();
    QJsonObject result;
    QObject traceScope;
    QElapsedTimer traceClock;
    traceClock.start();
    QJsonArray focusTrace;
    const auto trace = [&](const QString &event) {
        auto *focus = QGuiApplication::focusWindow();
        focusTrace.append(QJsonObject{{"ms", traceClock.elapsed()}, {"event", event},
            {"main_active", window->isActiveWindow()}, {"button_active_focus", pill->hasActiveFocus()},
            {"application_state", int(QGuiApplication::applicationState())},
            {"focus_window_class", focus ? focus->metaObject()->className() : "null"},
            {"focus_is_main_window", focus && focus == window->windowHandle()}});
    };
    QObject::connect(qApp, &QGuiApplication::focusWindowChanged, &traceScope,
        [&](QWindow *) { trace(QStringLiteral("focusWindowChanged")); });
    QObject::connect(qApp, &QGuiApplication::applicationStateChanged, &traceScope,
        [&](Qt::ApplicationState) { trace(QStringLiteral("applicationStateChanged")); });
    QObject::connect(pill, &QQuickItem::activeFocusChanged, &traceScope,
        [&] { trace(QStringLiteral("buttonActiveFocusChanged")); });
    trace(QStringLiteral("start"));
    auto *accessible = QAccessible::queryAccessibleInterface(pill);
    result["accessible_button"] = accessible && accessible->role() == QAccessible::Button;
    result["accessible_name"] = accessible ? accessible->text(QAccessible::Name) : QString();
    host->setFocus(Qt::TabFocusReason);
    QTest::qWait(60);
    const auto region = pill->mapRectToScene(pill->boundingRect()).toAlignedRect().adjusted(-2, -2, 2, 2);
    // Establish the unfocused baseline before following the actual Tab chain.
    pill->setFocus(false);
    const auto normal = host->grab(region).toImage();
    int tabs = 0;
    while (!pill->hasActiveFocus() && tabs < 80) {
        QTest::keyClick(host, Qt::Key_Tab);
        QTest::qWait(15);
        ++tabs;
    }
    QTest::qWait(100);
    const auto focused = host->grab(region).toImage();
    const bool visibleFocus = pill->hasActiveFocus() && pill->property("visualFocus").toBool()
        && normal != focused;
    focused.save(output + "-header-focus.png");
    result["tab_reaches_button"] = pill->hasActiveFocus();
    result["tab_count"] = tabs;
    result["visible_focus"] = visibleFocus;
    bool all = setting && result.value("accessible_button").toBool()
        && result.value("accessible_name").toString() == pill->property("text").toString()
        && !result.value("accessible_name").toString().isEmpty() && visibleFocus;
    QJsonArray activations;
    for (auto key : {Qt::Key_Space, Qt::Key_Return, Qt::Key_Enter, Qt::Key_unknown}) {
        QSignalSpy clicked(pill, SIGNAL(clicked()));
        bool opened = false;
        QString dialogClass;
        QJsonObject dialogOwnership;
        QTimer::singleShot(250, window, [&] {
            if (auto *dialog = qobject_cast<QDialog *>(QApplication::activeModalWidget())) {
                dialogClass = dialog->metaObject()->className();
                opened = dialog->isVisible() && dialogClass == "KFontChooserDialog";
                auto *handle = dialog->windowHandle();
                auto *transient = handle ? handle->transientParent() : nullptr;
                dialogOwnership = {{"has_widget_parent", bool(dialog->parentWidget())},
                    {"has_transient_parent", bool(transient)},
                    {"transient_parent_is_main", transient && transient == window->windowHandle()},
                    {"modality", int(dialog->windowModality())}};
                trace(QStringLiteral("beforeDialogCancel"));
                // This is the test process's own modal widget. An unexpected
                // dialog class fails the assertion but is still cancelled.
                dialog->reject();
            }
        });
        if (key == Qt::Key_unknown) clickQuickItem(host, pill);
        else if (pill->hasActiveFocus()) QTest::keyClick(host, key);
        QTest::qWait(350);
        // Font-dialog cancellation and Wayland focus restoration are
        // asynchronous. Observe restoration without forcing focus back.
        QElapsedTimer restore;
        restore.start();
        while (key != Qt::Key_unknown && !pill->hasActiveFocus() && restore.elapsed() < 2000)
            QTest::qWait(20);
        const bool restored = key == Qt::Key_unknown || pill->hasActiveFocus();
        const bool unchanged = setting && fonts() == originalFonts
            && configBytes() == before;
        const bool passed = opened && clicked.count() == 1 && unchanged && restored;
        trace(QStringLiteral("afterCancelObservation"));
        activations.append(QJsonObject{{"key", int(key)}, {"activation", key == Qt::Key_unknown ? "pointer" : "keyboard"}, {"clicked_count", clicked.count()},
            {"native_font_dialog_opened", opened}, {"dialog_class", dialogClass},
            {"dialog_ownership", dialogOwnership},
            {"focus_restored_after_cancel", restored}, {"focus_restore_wait_ms", restore.elapsed()},
            {"application_window_active", window->isActiveWindow()},
            {"cancel_preserved_font_and_config", unchanged}, {"passed", passed}});
        all = all && passed;
    }
    result["activations"] = activations;
    result["focus_trace"] = focusTrace;
    result["trace_scope"] = "Only this test process's Qt windows/items; no other applications or passwords recorded";
    result["verified"] = all;
    result["scope"] = "Tab, visible focus, accessible role/name, native dialog open and Cancel; no Apply/save";
    return result;
}
