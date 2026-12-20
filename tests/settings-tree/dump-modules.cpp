/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD
    SPDX-License-Identifier: GPL-3.0-or-later

    Print, as JSON, the KCM plugin metadata System Settings reads
    (same plugin namespaces and form-factor filter as systemsettings'
    app/kcmmetadatahelpers.h). Used by tests/settings-tree/tree.py.
*/

#include <KPluginMetaData>
#include <QCoreApplication>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <cstdio>

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    const auto desktop = [](const KPluginMetaData &data) {
        const QStringList formFactors = data.formFactors();
        return formFactors.isEmpty() || formFactors.contains(QStringLiteral("all")) || formFactors.contains(QStringLiteral("desktop"));
    };
    QJsonArray modules;
    for (const char *ns : {"plasma/kcms", "plasma/kcms/systemsettings", "plasma/kcms/systemsettings_qwidgets"}) {
        for (const KPluginMetaData &data : KPluginMetaData::findPlugins(QString::fromLatin1(ns), desktop)) {
            modules.append(QJsonObject{
                {QStringLiteral("id"), data.pluginId()},
                {QStringLiteral("name"), data.name()},
                {QStringLiteral("icon"), data.iconName()},
                {QStringLiteral("hidden"), data.isHidden()},
                {QStringLiteral("relevance"), data.value(QStringLiteral("X-KDE-System-Settings-Uses-ModuleData"), false)},
                {QStringLiteral("weight"), data.value(QStringLiteral("X-KDE-Weight"), 100)},
                {QStringLiteral("parent"), data.value(QStringLiteral("X-KDE-System-Settings-Parent-Category"))},
                {QStringLiteral("parent2"), data.value(QStringLiteral("X-KDE-System-Settings-Parent-Category-V2"))},
            });
        }
    }
    std::printf("%s\n", QJsonDocument(modules).toJson(QJsonDocument::Compact).constData());
    return 0;
}
