/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

#include "roaccentkeys.h"

#include <QCryptographicHash>
#include <QStringList>

#include <KConfig>
#include <KConfigGroup>
#include <KSharedConfig>

using namespace Qt::StringLiterals;

namespace
{
// Colour groups of a scheme. "Header][Inactive" is the nested inactive header group.
const QStringList &colourGroups()
{
    static const QStringList groups = {
        u"Colors:Button"_s,
        u"Colors:Complementary"_s,
        u"Colors:Header"_s,
        u"Colors:Header][Inactive"_s,
        u"Colors:Selection"_s,
        u"Colors:Tooltip"_s,
        u"Colors:View"_s,
        u"Colors:Window"_s,
    };
    return groups;
}

// Keys the accent changes in every colour group (Plasma's colour applicator).
const QStringList &accentKeys()
{
    static const QStringList keys = {
        u"DecorationFocus"_s,
        u"DecorationHover"_s,
        u"ForegroundActive"_s,
        u"ForegroundLink"_s,
        u"ForegroundVisited"_s,
    };
    return keys;
}

// The selection group and the alternate button background are derived from the
// accent as a whole.
const QStringList &selectionKeys()
{
    static const QStringList keys = {
        u"BackgroundNormal"_s,
        u"BackgroundAlternate"_s,
        u"ForegroundNormal"_s,
        u"ForegroundInactive"_s,
        u"ForegroundActive"_s,
        u"ForegroundLink"_s,
        u"ForegroundVisited"_s,
        u"DecorationFocus"_s,
        u"DecorationHover"_s,
    };
    return keys;
}
}

namespace RoAccentKeys
{
bool isAllowed(const QString &group, const QString &key)
{
    if (!colourGroups().contains(group)) {
        return false;
    }
    if (group == u"Colors:Selection"_s) {
        return selectionKeys().contains(key);
    }
    if (group == u"Colors:Button"_s && key == u"BackgroundAlternate"_s) {
        return true;
    }
    return accentKeys().contains(key);
}

bool isColorValue(const QString &value)
{
    const QStringList parts = value.split(u',');
    if (parts.size() != 3 && parts.size() != 4) {
        return false;
    }
    for (const QString &part : parts) {
        bool ok = false;
        const int number = part.trimmed().toInt(&ok);
        if (!ok || number < 0 || number > 255 || part.trimmed().size() > 3) {
            return false;
        }
    }
    return true;
}

bool splitKey(const QString &mapKey, QString *group, QString *key)
{
    const int slash = mapKey.lastIndexOf(u'/');
    if (slash <= 0 || slash == mapKey.size() - 1) {
        return false;
    }
    *group = mapKey.left(slash);
    *key = mapKey.mid(slash + 1);
    return true;
}

static KConfigGroup colourGroup(const KConfig &config, const QString &group)
{
    // "Colors:Header][Inactive" is stored as the nested group Inactive of Colors:Header.
    const QStringList path = group.split(u"]["_s);
    KConfigGroup result = config.group(path.first());
    for (int i = 1; i < path.size(); ++i) {
        result = result.group(path.at(i));
    }
    return result;
}

ColorMap readColors(const KConfig &config)
{
    ColorMap colors;
    for (const QString &group : colourGroups()) {
        const KConfigGroup cg = colourGroup(config, group);
        const QStringList keys = group == u"Colors:Selection"_s ? selectionKeys() : accentKeys() + QStringList{u"BackgroundAlternate"_s};
        for (const QString &key : keys) {
            if (!isAllowed(group, key) || !cg.hasKey(key)) {
                continue;
            }
            const QString value = cg.readEntry(key, QString());
            if (isColorValue(value)) {
                colors.insert(group + u'/' + key, value);
            }
        }
    }
    return colors;
}

ColorMap currentUserColors()
{
    KSharedConfigPtr globals = KSharedConfig::openConfig(u"kdeglobals"_s);
    globals->reparseConfiguration();
    return readColors(*globals);
}

QString digest(const ColorMap &colors)
{
    QCryptographicHash hash(QCryptographicHash::Sha256);
    for (auto it = colors.constBegin(); it != colors.constEnd(); ++it) {
        hash.addData(it.key().toUtf8());
        hash.addData("=");
        hash.addData(it.value().toString().toUtf8());
        hash.addData("\n");
    }
    return QString::fromLatin1(hash.result().toHex());
}

bool followAccentEnabled()
{
    const KConfig system(QString::fromLatin1(SystemOptionsFile), KConfig::SimpleConfig);
    return system.group(QString::fromLatin1(GreeterGroup)).readEntry("FollowAccent", true);
}
}
