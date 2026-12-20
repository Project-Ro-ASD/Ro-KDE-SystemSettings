/*
    SPDX-FileCopyrightText: 2026 Project Ro-ASD

    SPDX-License-Identifier: GPL-3.0-or-later
*/

#pragma once

#include <QUrl>

namespace RoWallpaper
{
// The lock screen's image wallpaper as a local image file, for the previews.
// Empty when it is not an image wallpaper or cannot be resolved.
QUrl lockScreenWallpaper();
}
