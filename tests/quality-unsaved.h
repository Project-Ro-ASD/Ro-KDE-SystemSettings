// SPDX-License-Identifier: GPL-3.0-or-later
// Test-only: original Fonts backend and original KDE resolution dialog.
#include <QAbstractButton>
#include <QDialog>
#include <QPointer>
#include <QLabel>
#include <functional>
#include <QtTest/QSignalSpy>

static QQuickItem *findQuickItem(QQuickItem *root, const std::function<bool(QQuickItem *)> &matches)
{
    if (!root) return nullptr;
    if (matches(root)) return root;
    for (auto *child : root->childItems())
        if (auto *found = findQuickItem(child, matches)) return found;
    return nullptr;
}

static void clickQuickItem(QQuickWidget *quick, QQuickItem *item)
{
    const auto point = item->mapToScene(QPointF(item->width() / 2, item->height() / 2)).toPoint();
    QTest::mouseMove(quick, point);
    QTest::mousePress(quick, Qt::LeftButton, Qt::NoModifier, point);
    QTest::qWait(60);
    QTest::mouseRelease(quick, Qt::LeftButton, Qt::NoModifier, point);
}

static QObject *fontsSetting(QWidget *window)
{
    for (auto *object : window->findChildren<QObject *>()) {
        const auto value = object->property("fontsSettings");
        if (value.isValid()) return value.value<QObject *>();
    }
    return nullptr;
}

static QByteArray configBytes()
{
    QFile file(qEnvironmentVariable("XDG_CONFIG_HOME") + "/kdeglobals");
    return file.open(QIODevice::ReadOnly) ? file.readAll() : QByteArray();
}

static QObject *navigationStack(QQuickWidget *quick)
{
    auto *item = findQuickItem(quick->rootObject(), [](QQuickItem *item) {
        return QByteArray(item->metaObject()->className()).startsWith("SideBarItem_");
    });
    return item ? item->property("pageStack").value<QObject *>() : nullptr;
}

static QQuickItem *navigationButton(QQuickWidget *quick, const QString &symbol, const QString &label = {})
{
    auto *item = findQuickItem(quick->rootObject(), [&](QQuickItem *item) {
        const auto center = item->mapToScene(QPointF(item->width() / 2, item->height() / 2));
        return item->isVisible() && item->isEnabled() && QRectF(quick->rect()).contains(center)
            && (item->property("symbol").toString() == symbol || (!label.isEmpty() && item->property("text").toString() == label));
    });
    while (item && item->metaObject()->indexOfSignal("clicked()") < 0) item = item->parentItem();
    return item;
}

static QJsonObject unsavedAction(QWidget *window, QQuickWidget *quick)
{
    QJsonObject result;
    const auto route = qEnvironmentVariable("RO_REVIEW_UNSAVED_ROUTE");
    const auto choice = qEnvironmentVariable("RO_REVIEW_UNSAVED_CHOICE");
    result["route"] = route;
    result["choice"] = choice;
    result["root_base_url"] = QQmlEngine::contextForObject(quick->rootObject())->baseUrl().toString();
    QPointer<QWidget> trackedWindow(window);
    QPointer<QObject> setting = fontsSetting(window);
    if (!setting) return QJsonObject{{"verified", false}, {"error", "Fonts backend not found"}};
    const auto original = setting->property("font").value<QFont>();
    auto changed = original;
    changed.setPointSizeF(original.pointSizeF() + 1);
    const auto before = configBytes();
    setting->setProperty("font", changed);
    QTest::qWait(150);
    bool dirty = false;
    for (auto *box : window->findChildren<QDialogButtonBox *>())
        if (auto *apply = box->button(QDialogButtonBox::Apply)) dirty = apply->isEnabled();
    result["dirty_before_action"] = dirty;

    if (route == "history") {
        auto *stack = navigationStack(quick);
        int dialogs = 0;
        QTimer guard;
        QObject::connect(&guard, &QTimer::timeout, window, [&] {
            if (auto *dialog = qobject_cast<QDialog *>(QApplication::activeModalWidget())) {
                ++dialogs;
                dialog->reject();
            }
        });
        guard.start(40);
        result["initial_page"] = stack ? stack->property("currentIndex").toInt() : -1;
        auto *back = navigationButton(quick, "<");
        if (!stack || !back) return QJsonObject{{"verified", false}, {"error", "History controls unavailable"}};
        clickQuickItem(quick, back);
        QTest::qWait(300);
        result["back_page"] = stack->property("currentIndex").toInt();
        result["pending_after_back"] = setting && setting->property("font").value<QFont>() == changed;
        result["same_backend_after_back"] = setting && fontsSetting(window) == setting.data();
        result["file_unchanged_after_back"] = configBytes() == before;
        auto *forward = navigationButton(quick, ">");
        if (!forward) return QJsonObject{{"verified", false}, {"error", "Forward control unavailable"}};
        clickQuickItem(quick, forward);
        QTest::qWait(300);
        result["forward_page"] = stack->property("currentIndex").toInt();
        result["pending_after_forward"] = setting && setting->property("font").value<QFont>() == changed;
        result["same_backend_after_forward"] = setting && fontsSetting(window) == setting.data();
        auto *page = stack->property("currentItem").value<QQuickItem *>();
        result["forward_page_in_viewport"] = page && page->isVisible()
            && QRectF(quick->rect()).contains(page->mapToScene(QPointF(page->width() / 2, page->height() / 2)));
        result["file_unchanged_after_forward"] = configBytes() == before;
        result["unexpected_dialogs"] = dialogs;
        result["verified"] = dirty && result["initial_page"].toInt() == 1
            && result["back_page"].toInt() == 0 && result["forward_page"].toInt() == 1
            && result["pending_after_back"].toBool() && result["pending_after_forward"].toBool()
            && result["same_backend_after_back"].toBool() && result["same_backend_after_forward"].toBool()
            && result["forward_page_in_viewport"].toBool()
            && result["file_unchanged_after_back"].toBool() && result["file_unchanged_after_forward"].toBool() && dialogs == 0;
        return result;
    }

    auto *sidebar = quick->rootContext()->contextProperty("systemsettings").value<QObject *>();
    auto *model = sidebar ? qobject_cast<QAbstractItemModel *>(sidebar->property("searchModel").value<QObject *>()) : nullptr;
    QQuickItem *search = nullptr;
    QModelIndex target;
    QQuickItem *targetDelegate = nullptr;
    const int originalCategory = sidebar ? sidebar->property("activeCategoryRow").toInt() : -1;
    if (route == "category") {
        const QString targetName = qEnvironmentVariable("RO_REVIEW_UNSAVED_TARGET",
            qEnvironmentVariable("RO_SYSTEMSETTINGS_DATA_DIR").isEmpty()
            ? QStringLiteral("Default Applications") : QStringLiteral("Apps & Windows"));
        auto *back = navigationButton(quick, "<", "Back");
        if (back) { clickQuickItem(quick, back); QTest::qWait(300); }
        auto *stack = navigationStack(quick);
        model = sidebar ? qobject_cast<QAbstractItemModel *>(sidebar->property("categoryModel").value<QObject *>()) : nullptr;
        if (!model || !stack || stack->property("currentIndex").toInt() != 0)
            return QJsonObject{{"verified", false}, {"error", "Category page unavailable"}};
        QJsonArray names;
        for (int row = 0; row < model->rowCount(); ++row) {
            const auto index = model->index(row, 0);
            names.append(index.data().toString());
            if (index.data().toString() == targetName) target = index;
        }
        result["category_names"] = names;
        if (!target.isValid()) {
            result["verified"] = false;
            result["error"] = "Different target category not found";
            return result;
        }
        result["target_category_row"] = target.row();
        result["target_category_name"] = targetName;
        result["original_category_row"] = originalCategory;
        result["same_row_before_selection"] = target.row() == originalCategory;
        targetDelegate = findQuickItem(quick->rootObject(), [&](QQuickItem *item) {
            return item->isVisible() && item->isEnabled() && item->property("text").toString() == target.data().toString()
                && item->metaObject()->indexOfSignal("clicked()") >= 0;
        });
        if (!targetDelegate) return QJsonObject{{"verified", false}, {"error", "Category delegate unavailable"}};
        targetDelegate->forceActiveFocus();
        QTest::qWait(150);
        const auto center = targetDelegate->mapToScene(QPointF(targetDelegate->width() / 2, targetDelegate->height() / 2));
        if (!QRectF(quick->rect()).contains(center)) return QJsonObject{{"verified", false}, {"error", "Category delegate clipped"}};
        result["activation"] = qEnvironmentVariable("RO_REVIEW_UNSAVED_ACTIVATION", "pointer");
    }
    for (auto *item : quick->rootObject()->findChildren<QQuickItem *>())
        if (QByteArray(item->metaObject()->className()).startsWith("SearchField_")) { search = item; break; }
    if (route == "search") {
        if (!search || !model) return QJsonObject{{"verified", false}, {"error", "Native search unavailable"}};
        // A PageRow can keep an off-screen page visible for transitions;
        // isVisible alone does not mean its search field is on screen.
        {
            auto *back = findQuickItem(quick->rootObject(), [](QQuickItem *item) {
                return item->isVisible() && item->isEnabled()
                    && (item->property("symbol").toString() == "<" || item->property("text").toString() == "Back");
            });
            while (back && back->metaObject()->indexOfSignal("clicked()") < 0) back = back->parentItem();
            result["back_button_found"] = back != nullptr;
            if (back) {
                clickQuickItem(quick, back);
                QTest::qWait(300);
            }
        }
        auto *sidebarItem = findQuickItem(quick->rootObject(), [](QQuickItem *item) {
            return QByteArray(item->metaObject()->className()).startsWith("SideBarItem_");
        });
        auto *stack = sidebarItem ? sidebarItem->property("pageStack").value<QObject *>() : nullptr;
        result["sidebar_page_index_before_search"] = stack ? stack->property("currentIndex").toInt() : -1;
        if (!stack || stack->property("currentIndex").toInt() != 0) {
            result["verified"] = false;
            result["error"] = "Main search page did not become current after Back";
            return result;
        }
        if (!search->isVisible()) return QJsonObject{{"verified", false}, {"error", "Search field still hidden"}};
        result["search_center_before_click"] = search->mapToScene(QPointF(search->width() / 2, search->height() / 2)).x();
        QSignalSpy subcategorySignals(sidebar, SIGNAL(activeSubCategoryRowChanged()));
        clickQuickItem(quick, search);
        result["page_index_after_search_click"] = stack->property("currentIndex").toInt();
        search->forceActiveFocus();
        result["page_index_after_search_focus"] = stack->property("currentIndex").toInt();
        QTest::keyClicks(quick, "Notifications");
        QTest::qWait(250);
        result["sidebar_page_index_after_search"] = stack->property("currentIndex").toInt();
        result["active_subcategory_signals_during_search"] = subcategorySignals.count();
        auto *column = stack->property("columnView").value<QObject *>();
        if (column) {
            result["column_content_x"] = column->property("contentX").toDouble();
            result["column_moving"] = column->property("moving").toBool();
        }
        if (stack->property("currentIndex").toInt() != 0) {
            result["verified"] = false;
            result["error"] = "Search focus restored the old sidebar page";
            return result;
        }
        result["search_text"] = search->property("text").toString();
        const auto searchPosition = search->mapToScene(QPointF(search->width() / 2, search->height() / 2));
        result["search_center_x"] = searchPosition.x();
        result["search_center_y"] = searchPosition.y();
        if (result["search_text"].toString() != "Notifications") {
            window->grab().save(qEnvironmentVariable("RO_REVIEW_OUTPUT") + "-input-failure.png");
            result["verified"] = false;
            result["error"] = "Search keyboard input did not reach the field";
            return result;
        }
        result["search_result_rows"] = model->rowCount();
        QJsonArray names;
        for (int row = 0; row < model->rowCount(); ++row) {
            const auto index = model->index(row, 0);
            names.append(index.data().toString());
            if (index.data().toString() == "Notifications") target = index;
        }
        result["search_result_names"] = names;
        if (!target.isValid()) {
            result["verified"] = false;
            result["error"] = "Notifications search result not found";
            return result;
        }
        result["target_display"] = target.data().toString();
        targetDelegate = findQuickItem(quick->rootObject(), [&](QQuickItem *item) {
            return item->isVisible() && item->isEnabled() && item->property("text").toString() == target.data().toString()
                && item->metaObject()->indexOfSignal("clicked()") >= 0;
        });
        if (!targetDelegate) {
            result["verified"] = false;
            result["error"] = "Visible Notifications delegate not found";
            return result;
        }
        result["activation"] = qEnvironmentVariable("RO_REVIEW_UNSAVED_ACTIVATION", "pointer");
        // Native delegate focus handler scrolls the selected row into view.
        // Visibility alone does not rule out clipping by the ListView viewport.
        targetDelegate->forceActiveFocus();
        QTest::qWait(150);
        const auto center = targetDelegate->mapToScene(QPointF(targetDelegate->width() / 2, targetDelegate->height() / 2));
        result["target_center_x"] = center.x();
        result["target_center_y"] = center.y();
        if (!QRectF(quick->rect()).contains(center)) {
            result["verified"] = false;
            result["error"] = "Target delegate is outside the Quick viewport";
            return result;
        }
    }

    bool dialogSeen = false, clicked = false;
    QSignalSpy nativeCategorySignals(sidebar, SIGNAL(activeCategoryRowChanged()));
    QJsonArray buttons;
    QTimer responder;
    responder.setInterval(40);
    QObject::connect(&responder, &QTimer::timeout, window, [&] {
        auto *dialog = qobject_cast<QDialog *>(QApplication::activeModalWidget());
        if (!dialog) return;
        dialogSeen = true;
        result["dialog_class"] = dialog->metaObject()->className();
        if (QByteArray(dialog->metaObject()->className()) != "KMessageDialog") {
            responder.stop();
            dialog->reject();
            return;
        }
        for (auto *box : dialog->findChildren<QDialogButtonBox *>()) {
            for (auto *button : box->buttons()) {
                const auto role = box->buttonRole(button);
                buttons.append(QJsonObject{{"text", button->text()}, {"role", int(role)}});
                const bool match = (choice == "cancel" && role == QDialogButtonBox::RejectRole)
                    || (choice == "apply" && (role == QDialogButtonBox::AcceptRole || role == QDialogButtonBox::YesRole))
                    || (choice == "discard" && (role == QDialogButtonBox::DestructiveRole || role == QDialogButtonBox::NoRole));
                if (match) {
                    clicked = true;
                    responder.stop();
                    QTest::mouseClick(button, Qt::LeftButton);
                    return;
                }
            }
        }
        // Unknown dialog must fail, never guess a privileged or destructive action.
        responder.stop();
        dialog->reject();
    });
    responder.start();
    // Fail boundedly if the expected native dialog is not available.
    QTimer::singleShot(5000, &responder, [&] {
        if (auto *dialog = qobject_cast<QDialog *>(QApplication::activeModalWidget())) dialog->reject();
    });
    bool accepted = false;
    if (route == "close") accepted = window->close();
    else {
        window->grab().save(qEnvironmentVariable("RO_REVIEW_OUTPUT") + "-before-selection.png");
        result["target_class"] = targetDelegate->metaObject()->className();
        QSignalSpy clickedSignal(targetDelegate, SIGNAL(clicked()));
        if (result["activation"].toString() == "keyboard") {
            QTest::keyClick(quick, Qt::Key_Return);
        } else {
            clickQuickItem(quick, targetDelegate);
        }
        QTest::qWait(200);
        result["target_clicked_signals"] = clickedSignal.count();
        accepted = true; // Dispatch only; actual module lifecycle is checked below.
    }
    QTest::qWait(200);
    responder.stop();
    result["dialog_seen"] = dialogSeen;
    result["dialog_button_clicked"] = clicked;
    result["dialog_buttons"] = buttons;
    result["request_returned_true"] = accepted;
    result["native_category_activation_signals"] = nativeCategorySignals.count();
    const bool persisted = configBytes().contains(changed.toString().toUtf8());
    result["changed_font_persisted"] = persisted;
    result["config_bytes_unchanged"] = configBytes() == before;
    result["fonts_backend_retained"] = !setting.isNull();
    result["pending_font_retained"] = setting && setting->property("font").value<QFont>() == changed;
    result["window_visible"] = trackedWindow && trackedWindow->isVisible();
    result["window_title"] = trackedWindow ? trackedWindow->windowTitle() : QString();
    const bool cancelled = choice == "cancel";
    bool routeCorrect = route == "close" ? accepted == !cancelled && result["window_visible"].toBool() == cancelled
        : accepted && (cancelled ? bool(setting) : setting.isNull() && result["window_title"].toString().contains("Notifications"));
    if (route == "category") {
        auto *stack = navigationStack(quick);
        const bool roNavigation = !qEnvironmentVariable("RO_SYSTEMSETTINGS_DATA_DIR").isEmpty();
        result["active_category_after_action"] = sidebar->property("activeCategoryRow").toInt();
        result["sidebar_page_after_action"] = stack ? stack->property("currentIndex").toInt() : -1;
        QJsonArray errors;
        const auto isLoadError = [](const QString &text) {
            return text.contains("Could not find plugin", Qt::CaseInsensitive)
                || text.contains("Error loading QML", Qt::CaseInsensitive)
                || text.contains("Could not load module", Qt::CaseInsensitive);
        };
        for (auto *label : window->findChildren<QLabel *>())
            if (label->isVisible() && isLoadError(label->text())) errors.append(label->text());
        for (auto *item : window->findChildren<QQuickItem *>())
            if (item->isVisible() && isLoadError(item->property("text").toString())) errors.append(item->property("text").toString());
        result["visible_module_load_errors"] = errors;
        const auto expectedTitle = qEnvironmentVariable("RO_REVIEW_UNSAVED_MODULE_TITLE", "Default Applications");
        const bool titleMatches = expectedTitle == "*" ? !result["window_title"].toString().isEmpty()
            : result["window_title"].toString().contains(expectedTitle);
        routeCorrect = accepted && (cancelled ? bool(setting) && result["active_category_after_action"].toInt() == originalCategory
            && nativeCategorySignals.count() == 0 && (!roNavigation || result["sidebar_page_after_action"].toInt() == 0) : setting.isNull()
            && nativeCategorySignals.count() > 0
            && result["active_category_after_action"].toInt() == target.row()
            && titleMatches && errors.isEmpty());
    }
    result["verified"] = dirty && dialogSeen && clicked && routeCorrect
        && (choice == "apply" ? persisted : configBytes() == before)
        && (!cancelled || result["pending_font_retained"].toBool());
    // Reset only after observing Cancel, so cleanup cannot hide data loss.
    if (setting && cancelled) setting->setProperty("font", original);
    return result;
}
