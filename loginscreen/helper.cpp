/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

// KAuth helper for the Ro login screen settings (GitHub #42).
//
// org.projectro.loginscreen.save        (admin): greeter options + accent sync/reset
// org.projectro.loginscreen.syncaccent  (active session, no password): accent colours only
//
// The accent action writes nothing but the accent-derived colour keys of the
// greeter's kdeglobals, and only while the administrator left "follow the accent
// colour" on. Files in the plasmalogin home are written with that user's
// filesystem identity, so a planted link cannot redirect a root write.

#include "roaccentkeys.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QStandardPaths>

#include <KAuth/ActionReply>
#include <KAuth/HelperSupport>
#include <KConfig>
#include <KConfigGroup>

#include <grp.h>
#include <pwd.h>
#include <sys/fsuid.h>
#include <sys/stat.h>
#include <unistd.h>

using namespace Qt::StringLiterals;
using KAuth::ActionReply;

namespace
{
constexpr const char *PlasmaLoginUser = "plasmalogin";
constexpr const char *TintDropIn = "/etc/plasmalogin.conf.d/80-ro-accent-tint.conf";

struct LoginUser {
    uid_t uid = 0;
    gid_t gid = 0;
    QString home;
    bool valid = false;
};

LoginUser loginUser()
{
    LoginUser user;
    if (const passwd *pw = getpwnam(PlasmaLoginUser)) {
        user.uid = pw->pw_uid;
        user.gid = pw->pw_gid;
        user.home = QString::fromLocal8Bit(pw->pw_dir);
        user.valid = user.uid != 0 && !user.home.isEmpty();
    }
    return user;
}

// Runs fn with the plasmalogin filesystem identity, then restores root.
template<typename Fn>
bool asLoginUser(const LoginUser &user, Fn fn)
{
    setfsgid(user.gid);
    setfsuid(user.uid);
    const bool ok = fn();
    setfsuid(0);
    setfsgid(0);
    return ok;
}

KConfigGroup colourGroup(KConfig &config, const QString &group)
{
    const QStringList path = group.split(u"]["_s);
    KConfigGroup result = config.group(path.first());
    for (int i = 1; i < path.size(); ++i) {
        result = result.group(path.at(i));
    }
    return result;
}

ActionReply failure(const QString &message)
{
    ActionReply reply = ActionReply::HelperErrorReply();
    reply.setErrorDescription(message);
    return reply;
}

// Only accent colour keys with "r,g,b" values pass.
bool validColours(const QVariantMap &colours)
{
    for (auto it = colours.constBegin(); it != colours.constEnd(); ++it) {
        QString group;
        QString key;
        if (!RoAccentKeys::splitKey(it.key(), &group, &key) || !RoAccentKeys::isAllowed(group, key)
            || !RoAccentKeys::isColorValue(it.value().toString())) {
            return false;
        }
    }
    return true;
}

QString greeterConfigDir(const LoginUser &user)
{
    return user.home + u"/.config"_s;
}

// The colour scheme the greeter uses: its kdeglobals, then its kdedefaults, then RoDark.
QString greeterSchemeFile(const LoginUser &user)
{
    QString scheme;
    asLoginUser(user, [&] {
        const KConfig globals(greeterConfigDir(user) + u"/kdeglobals"_s, KConfig::SimpleConfig);
        scheme = globals.group(u"General"_s).readEntry("ColorScheme", QString());
        if (scheme.isEmpty()) {
            const KConfig defaults(greeterConfigDir(user) + u"/kdedefaults/kdeglobals"_s, KConfig::SimpleConfig);
            scheme = defaults.group(u"General"_s).readEntry("ColorScheme", QString());
        }
        return true;
    });
    if (scheme.isEmpty() || scheme.contains(u'/') || scheme.startsWith(u'.')) {
        scheme = u"RoDark"_s;
    }
    return QStandardPaths::locate(QStandardPaths::GenericDataLocation, u"color-schemes/"_s + scheme + u".colors"_s);
}

// Writes the accent colours into the greeter's kdeglobals, or restores the scheme's
// own values when colours is empty.
bool writeGreeterColours(const QVariantMap &colours)
{
    const LoginUser user = loginUser();
    if (!user.valid) {
        return false;
    }

    QVariantMap values = colours;
    QStringList resetKeys;
    if (values.isEmpty()) {
        const QString schemePath = greeterSchemeFile(user);
        if (!schemePath.isEmpty()) {
            const KConfig scheme(schemePath, KConfig::SimpleConfig);
            values = RoAccentKeys::readColors(scheme);
        }
    }

    return asLoginUser(user, [&] {
        const QString dir = greeterConfigDir(user);
        if (!QDir().mkpath(dir)) {
            return false;
        }
        const QString path = dir + u"/kdeglobals"_s;
        const QFileInfo info(path);
        if (info.isSymLink()) {
            return false;
        }
        KConfig globals(path, KConfig::SimpleConfig);
        // Keys the scheme does not define are removed so the greeter falls back to it.
        const RoAccentKeys::ColorMap current = RoAccentKeys::readColors(globals);
        for (auto it = current.constBegin(); it != current.constEnd(); ++it) {
            if (!values.contains(it.key())) {
                resetKeys.append(it.key());
            }
        }
        for (auto it = values.constBegin(); it != values.constEnd(); ++it) {
            QString group;
            QString key;
            RoAccentKeys::splitKey(it.key(), &group, &key);
            colourGroup(globals, group).writeEntry(key, it.value().toString());
        }
        for (const QString &mapKey : std::as_const(resetKeys)) {
            QString group;
            QString key;
            RoAccentKeys::splitKey(mapKey, &group, &key);
            colourGroup(globals, group).deleteEntry(key);
        }
        if (!globals.sync()) {
            return false;
        }
        chmod(QFile::encodeName(path).constData(), 0600);
        return true;
    });
}

// The glass card on the greeter: the greeter reads Card from its own ro-plasma-loginrc
// before /etc/xdg, so the lock screen keeps the user's own choice.
bool writeGreeterCard(bool card)
{
    const LoginUser user = loginUser();
    if (!user.valid) {
        return false;
    }
    return asLoginUser(user, [&] {
        const QString dir = greeterConfigDir(user);
        if (!QDir().mkpath(dir)) {
            return false;
        }
        const QString path = dir + u"/ro-plasma-loginrc"_s;
        if (QFileInfo(path).isSymLink()) {
            return false;
        }
        KConfig options(path, KConfig::SimpleConfig);
        options.group(u"General"_s).writeEntry("Card", card);
        return options.sync();
    });
}

// Wallpaper tint: org.kde.image with the Ro accent tint patch follows the greeter's
// own accent colour when FollowAccent is on and TintSource is "system".
bool writeTint(bool tint)
{
    const QString path = QString::fromLatin1(TintDropIn);
    if (!tint) {
        return !QFile::exists(path) || QFile::remove(path);
    }
    if (!QDir().mkpath(QFileInfo(path).absolutePath())) {
        return false;
    }
    KConfig dropIn(path, KConfig::SimpleConfig);
    KConfigGroup general = dropIn.group(u"Greeter"_s).group(u"Wallpaper"_s).group(u"org.kde.image"_s).group(u"General"_s);
    general.writeEntry("FollowAccent", true);
    general.writeEntry("TintSource", u"system"_s);
    if (!dropIn.sync()) {
        return false;
    }
    chmod(QFile::encodeName(path).constData(), 0644);
    return true;
}

bool writeSystemRecord(bool followAccent, bool tint, bool card)
{
    const QString path = QString::fromLatin1(RoAccentKeys::SystemOptionsFile);
    if (!QDir().mkpath(QFileInfo(path).absolutePath())) {
        return false;
    }
    KConfig system(path, KConfig::SimpleConfig);
    KConfigGroup greeter = system.group(QString::fromLatin1(RoAccentKeys::GreeterGroup));
    greeter.writeEntry("FollowAccent", followAccent);
    greeter.writeEntry("TintWallpaper", tint);
    greeter.writeEntry("Card", card);
    if (!system.sync()) {
        return false;
    }
    chmod(QFile::encodeName(path).constData(), 0644);
    return true;
}
}

class RoLoginScreenHelper : public QObject
{
    Q_OBJECT

public Q_SLOTS:
    ActionReply save(const QVariantMap &args);
    ActionReply syncaccent(const QVariantMap &args);
};

ActionReply RoLoginScreenHelper::save(const QVariantMap &args)
{
    const bool followAccent = args.value(u"followAccent"_s, true).toBool();
    const bool tint = args.value(u"tintWallpaper"_s, false).toBool();
    const bool card = args.value(u"card"_s, false).toBool();
    const QVariantMap colours = args.value(u"colors"_s).toMap();

    if (followAccent && (colours.isEmpty() || !validColours(colours))) {
        return failure(u"Invalid accent colours"_s);
    }
    if (!writeSystemRecord(followAccent, tint, card)) {
        return failure(u"Could not write %1"_s.arg(QString::fromLatin1(RoAccentKeys::SystemOptionsFile)));
    }
    if (!writeGreeterCard(card)) {
        return failure(u"Could not write the login screen options"_s);
    }
    if (!writeTint(tint)) {
        return failure(u"Could not write the login screen wallpaper options"_s);
    }
    if (!writeGreeterColours(followAccent ? colours : QVariantMap())) {
        return failure(u"Could not write the login screen colours"_s);
    }
    return ActionReply::SuccessReply();
}

ActionReply RoLoginScreenHelper::syncaccent(const QVariantMap &args)
{
    if (!RoAccentKeys::followAccentEnabled()) {
        // The administrator turned following off; nothing to do.
        return ActionReply::SuccessReply();
    }
    const QVariantMap colours = args.value(u"colors"_s).toMap();
    if (colours.isEmpty() || !validColours(colours)) {
        return failure(u"Invalid accent colours"_s);
    }
    if (!writeGreeterColours(colours)) {
        return failure(u"Could not write the login screen colours"_s);
    }
    return ActionReply::SuccessReply();
}

KAUTH_HELPER_MAIN("org.projectro.loginscreen", RoLoginScreenHelper)

#include "helper.moc"
