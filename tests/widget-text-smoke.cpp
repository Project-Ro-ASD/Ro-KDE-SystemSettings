// SPDX-License-Identifier: GPL-3.0-or-later
// Test-only Breeze widgets with the actual System Settings stylesheet.
#include <QApplication>
#include <QWidget>
#include <QPushButton>
#include <QToolButton>
#include <QComboBox>
#include <QVBoxLayout>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStyleFactory>
#include <QtTest/QTest>

static int difference(const QImage &a, const QImage &b)
{
    if (a.size() != b.size()) return -1;
    int count = 0;
    for (int y = 0; y < a.height(); ++y)
        for (int x = 0; x < a.width(); ++x)
            if (a.pixel(x, y) != b.pixel(x, y)) ++count;
    return count;
}

int main(int argc, char **argv)
{
    QApplication::setDesktopSettingsAware(false);
    QApplication app(argc, argv);
    if (argc != 4) return 2;
    auto *breeze = QStyleFactory::create("Breeze");
    if (!breeze) return 3;
    app.setStyle(breeze);
    app.setFont(QFont("Noto Sans", QString(argv[2]).toInt()));
    QFile style(argv[1]);
    if (!style.open(QIODevice::ReadOnly)) return 4;
    app.setStyleSheet(QString::fromUtf8(style.readAll()));
    QWidget window;
    auto *layout = new QVBoxLayout(&window);
    layout->setSpacing(24);
    auto *button = new QPushButton("Reset");
    auto *tool = new QToolButton;
    tool->setText("More options");
    auto *combo = new QComboBox;
    combo->addItems({"First option", "Second option"});
    auto *other = new QPushButton("Focus destination");
    const QList<QWidget *> controls{button, tool, combo};
    for (auto *control : controls) {
        control->setFocusPolicy(Qt::StrongFocus);
        layout->addWidget(control);
    }
    layout->addWidget(other);
    window.resize(380, 320);
    window.show();
    window.activateWindow();
    QTest::qWait(150);
    QTest::mouseMove(&window, QPoint(window.width() - 2, window.height() - 2));
    QJsonArray results;
    bool passed = true;
    int index = 0;
    for (auto *control : controls) {
        other->setFocus(Qt::TabFocusReason);
        QTest::qWait(200);
        const auto area = control->geometry().adjusted(-3, -3, 3, 3);
        const auto normal = window.grab(area).toImage();
        control->setFocus(Qt::TabFocusReason);
        QTest::qWait(200);
        const auto focused = window.grab(area).toImage();
        const int changed = difference(normal, focused);
        const bool scales = control->fontMetrics().height() >= QFontMetrics(app.font()).height() - 1;
        const bool focus = control->hasFocus() && changed >= 20;
        results.append(QJsonObject{{"control", control->metaObject()->className()},
            {"global_font_height", QFontMetrics(app.font()).height()},
            {"control_font_height", control->fontMetrics().height()},
            {"font_scale_respected", scales}, {"focus_pixels_changed", changed}, {"focus_visible", focus},
            {"width", control->width()}, {"height", control->height()},
            {"size_hint_width", control->sizeHint().width()}, {"size_hint_height", control->sizeHint().height()}});
        normal.save(QString(argv[3]) + QString("-%1-normal.png").arg(index));
        focused.save(QString(argv[3]) + QString("-%1-focus.png").arg(index));
        passed = passed && scales && focus;
        ++index;
    }
    const QJsonObject result{{"font_points", app.font().pointSizeF()}, {"controls", results},
        {"scope", "Offscreen Breeze renderer; typography and visible keyboard focus, not complete KDE theme/state acceptance"},
        {"verified", passed}};
    QFile out(QString(argv[3]) + ".json");
    if (!out.open(QIODevice::WriteOnly)) return 5;
    out.write(QJsonDocument(result).toJson());
    return passed ? 0 : 1;
}
