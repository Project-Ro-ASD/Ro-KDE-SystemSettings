// SPDX-License-Identifier: GPL-3.0-or-later
// Test-only observer, loaded into the original KDE application. Never installed.
#include <QApplication>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQuickWidget>
#include <QTimer>
#include <QQmlComponent>
#include <QQuickItem>
#include <QQuickWindow>
#include <QDialogButtonBox>
#include <QPushButton>
#include <QFont>
#include <QElapsedTimer>
#include <QJsonArray>
#include <QQmlEngine>
#include <QQmlContext>
#include <QAbstractItemModel>
#include <QJSValue>
#include <QSet>
#include <QtTest/QTest>
#include <QMutex>
#include <QMutexLocker>
#include <algorithm>
#include <atomic>
#include <chrono>
#include <memory>
#include <vector>
#include "quality-unsaved.h"
#include "quality-font-header.h"

static qint64 pss()
{
    QFile f("/proc/self/smaps_rollup");
    if (!f.open(QIODevice::ReadOnly)) return -1;
    for (const auto &line : f.readAll().split('\n'))
        if (line.startsWith("Pss:")) return line.simplified().split(' ').value(1).toLongLong();
    return -1;
}

static QJsonObject actions(QWidget *window, QQuickWidget *quick)
{
    QJsonObject result;
    QObject *setting = nullptr;
    for (auto *object : window->findChildren<QObject *>()) {
        const auto candidate = object->property("fontsSettings");
        if (candidate.isValid()) { setting = candidate.value<QObject *>(); break; }
    }
    QPushButton *apply = nullptr, *reset = nullptr, *defaults = nullptr;
    for (auto *box : window->findChildren<QDialogButtonBox *>()) {
        if (box->button(QDialogButtonBox::Apply)) {
            apply = box->button(QDialogButtonBox::Apply);
            reset = box->button(QDialogButtonBox::Reset);
            defaults = box->button(QDialogButtonBox::RestoreDefaults);
        }
    }
    result["real_fonts_backend_and_native_buttons"] = bool(setting && apply && reset && defaults);
    if (setting && apply && reset && defaults) {
        const auto original = setting->property("font").value<QFont>();
        auto changed = original;
        changed.setPointSizeF(original.pointSizeF() + 1);
        setting->setProperty("font", changed);
        QTest::qWait(120);
        result["apply_enabled_by_real_setting"] = apply->isEnabled();
        QTest::mouseClick(reset, Qt::LeftButton);
        QTest::qWait(120);
        result["reset_reloads_setting"] = setting->property("font").value<QFont>() == original;
        setting->setProperty("font", changed);
        QTest::qWait(120);
        QTest::mouseClick(apply, Qt::LeftButton);
        QTest::qWait(250);
        QFile config(qEnvironmentVariable("XDG_CONFIG_HOME") + "/kdeglobals");
        const bool opened = config.open(QIODevice::ReadOnly);
        result["apply_persisted_temporary_font"] = opened && config.readAll().contains(changed.toString().toUtf8());
        QTest::mouseClick(defaults, Qt::LeftButton);
        QTest::qWait(120);
        result["defaults_restored_original"] = setting->property("font").value<QFont>() == original;
        if (apply->isEnabled()) QTest::mouseClick(apply, Qt::LeftButton);
    }
    QQmlComponent helper(quick->engine());
    helper.setData("import QtQuick\nimport org.kde.kirigami as Kirigami\nimport org.kde.systemsettings.nav 1.0\nQtObject { property int level: SettingsNav.navLevel; property int duration: Kirigami.Units.longDuration; function step() { SettingsNav.goToLevel(level === 0 ? 1 : 0); } function access() { SettingsNav.goToLevel(2); } function back() { SettingsNav.goBack(); } function forward() { SettingsNav.goForward(); } }", QUrl());
    QObject *nav = helper.create();
    result["original_navigation_singleton_loaded"] = nav != nullptr;
    if (nav) {
        struct Frames {
            QMutex mutex;
            std::atomic<int> phase{-1};
            int previousPhase = -1;
            double previousTime = 0;
            int total = 0;
            std::vector<double> intervals;
        };
        const auto frames = std::make_shared<Frames>();
        const auto connection = QObject::connect(quick->quickWindow(), &QQuickWindow::afterRendering, quick, [frames] {
            const double now = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now().time_since_epoch()).count();
            QMutexLocker lock(&frames->mutex);
            const int phase = frames->phase.load();
            if (phase >= 0) {
                ++frames->total;
                if (phase == frames->previousPhase) frames->intervals.push_back(now - frames->previousTime);
            }
            frames->previousTime = now;
            frames->previousPhase = phase;
        }, Qt::DirectConnection);
        int successful = 0;
        int pageTransitions = 0;
        QObject *stack = nullptr;
        QQuickItem *sidebarItem = nullptr;
        for (auto *item : quick->rootObject()->findChildren<QQuickItem *>()) {
            if (QByteArray(item->metaObject()->className()).startsWith("SideBarItem_")) {
                stack = item->property("pageStack").value<QObject *>();
                sidebarItem = item;
                break;
            }
        }
        if (sidebarItem) {
            result["third_level_deferred_before_use"] = sidebarItem->metaObject()->indexOfProperty("subSubCategoryColumn") >= 0
                && sidebarItem->property("subSubCategoryColumn").value<QObject *>() == nullptr;
            QMetaObject::invokeMethod(nav, "access");
            QTest::qWait(300);
            QObject *page = sidebarItem->property("subSubCategoryColumn").value<QObject *>();
            result["third_level_opens"] = page && stack && stack->property("currentIndex").toInt() == 2;
            QMetaObject::invokeMethod(nav, "back");
            QTest::qWait(300);
            QMetaObject::invokeMethod(nav, "forward");
            QTest::qWait(300);
            result["third_level_retained_after_back_forward"] = page && sidebarItem->property("subSubCategoryColumn").value<QObject *>() == page
                && stack && stack->property("currentIndex").toInt() == 2;
        }
        QJsonArray memory;
        QJsonArray trace;
        const int cycles = qEnvironmentVariableIsSet("RO_REVIEW_CYCLES") ? qBound(1, qEnvironmentVariableIntValue("RO_REVIEW_CYCLES"), 100) : 100;
        result["requested_cycles"] = cycles;
        for (int i = 0; i < cycles; ++i) {
            frames->phase.store(i);
            const int previous = nav->property("level").toInt();
            QMetaObject::invokeMethod(nav, "step");
            QTest::qWait(qBound(20, nav->property("duration").toInt() + 30, 500));
            successful += nav->property("level").toInt() != previous;
            pageTransitions += stack && stack->property("currentIndex").toInt() == nav->property("level").toInt();
            if (i < 6) trace.append(QJsonObject{{"requested", previous == 0 ? 1 : 0},
                {"singleton_level", nav->property("level").toInt()},
                {"page_index", stack ? stack->property("currentIndex").toInt() : -99},
                {"depth", stack ? stack->property("depth").toInt() : -99}});
            if (i % 10 == 9) memory.append(QJsonObject{{"cycle", i + 1}, {"Pss_KiB", pss()}});
        }
        result["navigation_level_transitions"] = successful;
        result["navigation_page_index_matches"] = pageTransitions;
        result["navigation_trace"] = trace;
        result["navigation_pss_samples"] = memory;
        frames->phase.store(-1);
        QObject::disconnect(connection);
        {
            QMutexLocker lock(&frames->mutex);
            result["observed_sidebar_render_frames"] = frames->total;
            if (!frames->intervals.empty()) {
                std::sort(frames->intervals.begin(), frames->intervals.end());
                const auto index = static_cast<size_t>((frames->intervals.size() - 1) * 0.95);
                result["sidebar_render_interval_p95_ms"] = frames->intervals[index];
                result["sidebar_render_interval_samples"] = static_cast<int>(frames->intervals.size());
            }
        }
        result["presentation_frame_p95"] = "NOT VERIFIED: afterRendering is not compositor presentation timing";
        delete nav;
    }
    auto *sidebar = quick->rootContext()->contextProperty("systemsettings").value<QObject *>();
    auto *model = sidebar ? qobject_cast<QAbstractItemModel *>(sidebar->property("searchModel").value<QObject *>()) : nullptr;
    QQuickItem *search = nullptr;
    for (auto *item : quick->rootObject()->findChildren<QQuickItem *>())
        if (QByteArray(item->metaObject()->className()).startsWith("SearchField_")) { search = item; break; }
    if (search && model) {
        search->setProperty("text", "Fonts");
        QTest::qWait(250);
        result["native_search_fonts_rows"] = model->rowCount();
        search->setProperty("text", "ro-no-such-module-8f5903");
        QTest::qWait(250);
        result["native_search_no_match_rows"] = model->rowCount();
        search->setProperty("text", "");
    } else {
        result["native_search"] = "NOT VERIFIED: search object or model not located";
    }
    return result;
}

static void cards(QQuickItem *item, QJsonArray &result)
{
    if (!item) return;
    if (item->property("radius").toDouble() == 12 && item->width() >= 300 && item->property("color").canConvert<QColor>())
        result.append(QJsonObject{{"width", item->width()}, {"height", item->height()},
                                  {"radius", 12}, {"color", item->property("color").value<QColor>().name()}});
    for (auto *child : item->childItems()) cards(child, result);
}

static QJsonObject sidebarLayout(QQuickWidget *quick)
{
    auto *sidebar = findQuickItem(quick->rootObject(), [](QQuickItem *item) {
        return QByteArray(item->metaObject()->className()).startsWith("SideBarItem_");
    });
    auto *stack = sidebar ? sidebar->property("pageStack").value<QObject *>() : nullptr;
    auto *page = stack ? stack->property("currentItem").value<QQuickItem *>() : nullptr;
    if (!sidebar || !page) return QJsonObject{{"verified", false}};
    const QRectF viewport(sidebar->mapToScene(QPointF()), QSizeF(sidebar->width(), sidebar->height()));
    int visiblePages = 0;
    for (auto *item : quick->rootObject()->findChildren<QQuickItem *>()) {
        const QByteArray name = item->metaObject()->className();
        if (!(name.startsWith("CategoriesPage_") || name.startsWith("SubCategoryPage_") || name.startsWith("SubSubCategoryPage_"))) continue;
        const auto clipped = item->mapRectToScene(item->boundingRect()).intersected(viewport);
        if (item->isVisible() && item->opacity() > 0.99 && clipped.width() > 1 && clipped.height() > 1) ++visiblePages;
    }
    return QJsonObject{{"sidebar_width", sidebar->width()}, {"current_page_width", page->width()},
                       {"visible_pages", visiblePages}, {"verified", visiblePages == 1 && qAbs(sidebar->width() - page->width()) < 1}};
}

static void observe()
{
    const QString output = qEnvironmentVariable("RO_REVIEW_OUTPUT");
    if (output.isEmpty()) return;
    QWidget *window = nullptr;
    QQuickWidget *quick = nullptr;
    for (auto *widget : QApplication::topLevelWidgets()) {
        if (widget->isVisible() && widget->findChild<QQuickWidget *>()) {
            window = widget;
            quick = widget->findChild<QQuickWidget *>();
            break;
        }
    }
    if (!window || !quick) { qApp->exit(20); return; }
    window->resize(1200, 850);
    QTimer::singleShot(600, window, [window, quick, output] {
        if (qEnvironmentVariableIsSet("RO_REVIEW_UNSAVED_ROUTE")) {
            QApplication::setQuitOnLastWindowClosed(false);
            QPointer<QWidget> trackedWindow(window);
            const auto result = unsavedAction(window, quick);
            if (trackedWindow && !result.value("verified").toBool())
                trackedWindow->grab().save(output + "-failure.png");
            QFile file(output + ".json");
            if (file.open(QIODevice::WriteOnly)) file.write(QJsonDocument(result).toJson());
            file.close();
            if (trackedWindow) {
                for (auto *box : trackedWindow->findChildren<QDialogButtonBox *>())
                    if (auto *reset = box->button(QDialogButtonBox::Reset); reset && reset->isEnabled())
                        QTest::mouseClick(reset, Qt::LeftButton);
                QTest::qWait(150);
                trackedWindow->close();
            }
            qApp->exit(result.value("verified").toBool() ? 0 : 24);
            return;
        }
        const bool saved = window->grab().save(output + ".png");
        QJsonObject result{{"screenshot_saved", saved}, {"platform", QGuiApplication::platformName()},
                           {"application_font_point_size", QApplication::font().pointSizeF()},
                           {"root_type", quick->rootObject() ? quick->rootObject()->metaObject()->className() : "null"},
                           {"test_observer", true}, {"user_configuration_modified", false}, {"privileged_action_performed", false}};
        if (quick->rootObject())
            result["root_base_url"] = QQmlEngine::contextForObject(quick->rootObject())->baseUrl().toString();
        QJsonArray cardGeometry;
        for (auto *widget : window->findChildren<QQuickWidget *>()) cards(widget->rootObject(), cardGeometry);
        result["card_geometry"] = cardGeometry;
        result["sidebar_layout"] = sidebarLayout(quick);
        if (qEnvironmentVariableIsSet("RO_REVIEW_DESKTOP_STYLE_PROBE")) {
            QQmlComponent probe(quick->engine());
            probe.setData(R"(
                import QtQuick
                import org.kde.desktop as Desktop
                Item {
                    Desktop.Slider { id: slider }
                    Desktop.RadioButton { id: radio; text: "Ro" }
                    readonly property bool roSlider: slider.handle.handleDiameter === 18
                    readonly property bool roRadio: radio.indicator.children.length > 0
                        && radio.indicator.children[0].radius === 10
                        && radio.indicator.children[0].children.length > 0
                        && radio.indicator.children[0].children[0].radius === 4
                    readonly property string sliderHandleType: String(slider.handle)
                    readonly property string radioIndicatorType: String(radio.indicator)
                }
            )", QUrl());
            const std::unique_ptr<QObject> object(probe.create());
            QJsonObject identity{{"created", bool(object)}, {"errors", probe.errorString()},
                {"scope", "Read-only desktop control instances in the original native engine; not all KCM usage"}};
            if (object) for (auto *key : {"roSlider", "roRadio", "sliderHandleType", "radioIndicatorType"})
                identity[QString::fromLatin1(key)] = QJsonValue::fromVariant(object->property(key));
            result["desktop_style_probe"] = identity;
        }
        QJsonArray footerFonts;
        for (auto *box : window->findChildren<QDialogButtonBox *>()) {
            if (!box->button(QDialogButtonBox::Apply)) continue;
            for (auto *button : box->buttons()) {
                footerFonts.append(QJsonObject{{"text", button->text()},
                    {"font_points", button->font().pointSizeF()}, {"font_pixels", button->font().pixelSize()},
                    {"font_height", button->fontMetrics().height()}, {"height", button->height()},
                    {"size_hint_width", button->sizeHint().width()}});
            }
        }
        result["footer_button_fonts"] = footerFonts;
        QJsonArray fontHeader;
        for (auto *widget : window->findChildren<QQuickWidget *>()) {
            auto *pill = findQuickItem(widget->rootObject(), [](QQuickItem *item) {
                return item->objectName() == "roAdjustAllFonts";
            });
            auto *label = findQuickItem(widget->rootObject(), [](QQuickItem *item) {
                return item->objectName() == "roAdjustAllFontsLabel";
            });
            if (!label && pill) label = pill->property("contentItem").value<QQuickItem *>();
            if (!label) label = findQuickItem(widget->rootObject(), [](QQuickItem *item) {
                return item->property("text").toString() == QStringLiteral("Tümünü Ayarla…");
            });
            // The pre-fix review stage has no test objectNames.
            if (!pill && label && label->parentItem()) pill = label->parentItem()->parentItem();
            if (!pill || !label) continue;
            const auto content = label->mapRectToItem(pill, label->boundingRect());
            auto *background = pill->property("background").value<QQuickItem *>();
            fontHeader.append(QJsonObject{{"pill_width", pill->width()}, {"pill_height", pill->height()},
                {"radius", (background ? background : pill)->property("radius").toDouble()},
                {"label_width", label->width()}, {"label_height", label->height()},
                {"label_implicit_width", label->implicitWidth()}, {"label_implicit_height", label->implicitHeight()},
                {"truncated", label->property("truncated").toBool()},
                {"label_inside_pill", pill->boundingRect().contains(content)},
                {"visible", pill->isVisible() && label->isVisible()},
                {"text", label->property("text").toString()}});
        }
        result["font_header"] = fontHeader;
        result["session_kind"] = qEnvironmentVariable("RO_REVIEW_SESSION_KIND", "private");
        auto observedObjects = window->findChildren<QObject *>();
        for (auto *widget : window->findChildren<QQuickWidget *>()) {
            if (!widget->rootObject()) continue;
            observedObjects.append(widget->rootObject());
            observedObjects.append(widget->rootObject()->findChildren<QObject *>());
        }
        QSet<QObject *> seen;
        for (auto *object : observedObjects) {
            if (seen.contains(object)) continue;
            seen.insert(object);
            const auto powerService = object->property("powerManagementServiceRegistered");
            if (powerService.isValid()) result["power_management_service_registered"] = powerService.toBool();
            if (auto *model = qobject_cast<QAbstractItemModel *>(object)) {
                const QByteArray name = object->metaObject()->className();
                if (name.contains("SinkModel")) result["audio_sink_model_rows"] = model->rowCount();
                if (name.contains("SourceModel")) result["audio_source_model_rows"] = model->rowCount();
            }
            auto *backend = object->property("inputBackend").value<QObject *>();
            if (!backend) continue;
            const auto devices = quick->engine()->newQObject(backend).property("inputDevices");
            if (devices.hasProperty("length")) {
                result["mouse_input_device_count"] = devices.property("length").toInt();
                result["mouse_backend_class"] = backend->metaObject()->className();
            }
        }
        if (qEnvironmentVariableIsSet("RO_REVIEW_ACTIONS")) {
            result["temporary_config_save_test_performed"] = true;
            const auto tested = actions(window, quick);
            result["actions"] = tested;
            bool passed = true;
            for (const auto *key : {"real_fonts_backend_and_native_buttons", "apply_enabled_by_real_setting", "reset_reloads_setting", "apply_persisted_temporary_font", "defaults_restored_original", "third_level_deferred_before_use", "third_level_opens", "third_level_retained_after_back_forward"})
                passed = passed && tested.value(key).toBool();
            passed = passed && tested.value("navigation_level_transitions").toInt() == tested.value("requested_cycles").toInt()
                && tested.value("navigation_page_index_matches").toInt() == tested.value("requested_cycles").toInt()
                && tested.value("native_search_fonts_rows").toInt() > 0 && tested.value("native_search_no_match_rows").toInt(-1) == 0;
            result["actions_verified"] = passed;
        }
        if (qEnvironmentVariableIsSet("RO_REVIEW_FONT_HEADER_KEYBOARD"))
            result["font_header_keyboard"] = fontHeaderKeyboard(window, output);
        const bool keyboardFailed = result.contains("font_header_keyboard")
            && !result.value("font_header_keyboard").toObject().value("verified").toBool();
        const int status = !saved ? 21 : ((keyboardFailed || (result.contains("actions_verified") && !result.value("actions_verified").toBool())) ? 22 : 0);
        const int hold = qBound(0, qEnvironmentVariableIntValue("RO_REVIEW_HOLD_OPEN_SECONDS"), 180);
        if (hold > 0 && !status) {
            result["read_only_hold_seconds"] = hold;
            QFile file(output + ".json");
            if (file.open(QIODevice::WriteOnly)) file.write(QJsonDocument(result).toJson());
            QTimer::singleShot(hold * 1000, window, [window] { window->close(); });
            return;
        }
        // Exercise KDE's closeEvent before QApplication teardown. Exiting the
        // event loop directly leaves the Audio KCM alive during static cleanup.
        const bool closed = window->close();
        result["shutdown_mode"] = "native_window_close";
        result["native_close_accepted"] = closed;
        QFile file(output + ".json");
        if (file.open(QIODevice::WriteOnly)) file.write(QJsonDocument(result).toJson());
        // A successful close uses Qt's normal last-window shutdown. Keep test
        // failure codes explicit; all runs use a disposable configuration.
        if (!closed || status) qApp->exit(!closed ? 23 : status);
    });
}

static void startObserver() { QTimer::singleShot(2400, qApp, observe); }
Q_COREAPP_STARTUP_FUNCTION(startObserver)
