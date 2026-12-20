#!/usr/bin/env python3
"""Print the System Settings sidebar tree as the Ro skin builds it.

Mirrors systemsettings' SettingsBase::initMenuList: category files (Ro skin
directory first, unique by file name), KCM plugins and external modules, the
Ro module placement from the installed skin manifest, ordering by X-KDE-Weight
then name, and hiding of empty categories without an owner module. Modules
marked "(aygıta bağlı)" report their own relevance and disappear on systems
without that hardware.

Usage (in a container with the KDE packages and both Ro packages installed):
  g++ -std=c++17 -fPIC tests/settings-tree/dump-modules.cpp -o /tmp/dump-modules \\
      $(pkg-config --cflags --libs Qt6Core) -I/usr/include/KF6/KCoreAddons -lKF6CoreAddons
  LANGUAGE=tr /tmp/dump-modules > /tmp/modules.json
  python3 tests/settings-tree/tree.py /tmp/modules.json [tree.json]
"""
import configparser
import glob
import json
import os
import sys

SKIN = "/usr/share/ro-kde-systemsettings/skin"
CATEGORY_DIRS = [SKIN + "/categories", "/usr/share/systemsettings/categories"]
EXTERNAL = "/usr/share/plasma/systemsettings/externalmodules"


def desktop(path):
    parser = configparser.RawConfigParser(strict=False, interpolation=None)
    parser.optionxform = str
    parser.read(path, encoding="utf-8")
    return dict(parser["Desktop Entry"]) if parser.has_section("Desktop Entry") else {}


def name(entry):
    return entry.get("Name[tr]") or entry.get("Name", "?")


def load():
    modules = json.load(open(sys.argv[1]))
    for path in glob.glob(EXTERNAL + "/*.desktop"):
        entry = desktop(path)
        modules.append({"id": os.path.basename(path)[:-8], "name": name(entry), "hidden": False, "relevance": False,
                        "weight": int(entry.get("X-KDE-Weight", 100) or 100),
                        "parent": entry.get("X-KDE-System-Settings-Parent-Category", ""),
                        "parent2": entry.get("X-KDE-System-Settings-Parent-Category-V2", "")})
    manifest = SKIN + "/manifest.json"
    if os.path.exists(manifest):
        places = json.load(open(manifest)).get("placement", {}).get("modules", {})
        for module in modules:
            place = places.get(module["id"])
            if place:
                if "parent" in place:
                    module["parent"], module["parent2"] = place["parent"], ""
                module["weight"] = place.get("weight", module["weight"])
                if "icon" in place:
                    module["icon"] = place["icon"]
    categories, seen = [], set()
    for directory in CATEGORY_DIRS:
        for path in sorted(glob.glob(directory + "/*.desktop")):
            base = os.path.basename(path)
            if base in seen:
                continue
            seen.add(base)
            entry = desktop(path)
            categories.append({"id": entry.get("X-KDE-System-Settings-Category", ""),
                               "parent": entry.get("X-KDE-System-Settings-Parent-Category", ""),
                               "parent2": entry.get("X-KDE-System-Settings-Parent-Category-V2", ""),
                               "weight": int(entry.get("X-KDE-Weight", 100) or 100), "name": name(entry),
                               "owner": entry.get("X-KDE-System-Settings-Category-Module", ""),
                               "source": "Ro" if directory.startswith(SKIN) else "KDE"})
    return modules, categories


def children(category, modules, categories):
    items = [("category", c) for c in categories
             if c["id"] != "lost-and-found" and (c["parent"] == category or (c["parent2"] and c["parent2"] == category))]
    if category:
        items += [("module", m) for m in modules
                  if not m["hidden"] and (m["parent"] == category or (m["parent2"] and m["parent2"] == category))]
    items.sort(key=lambda item: (item[1]["weight"], item[1]["name"]))
    rows = []
    for kind, item in items:
        if kind == "category":
            sub = children(item["id"], modules, categories)
            if not sub and not item["owner"]:
                continue
            rows.append(dict(item, type="category", children=sub))
        else:
            rows.append(dict(item, type="module"))
    return rows


def show(rows, indent=""):
    for number, row in enumerate(rows, 1):
        note = " (aygıta bağlı)" if row.get("relevance") else ""
        owner = f" → açınca {row['owner']}" if row.get("owner") else ""
        print(f"{indent}{number}. {row['name']}{note}  [{row['id']}, {row['weight']}{owner}]")
        show(row.get("children", []), indent + "   ")


def main():
    modules, categories = load()
    tree = children("", modules, categories)
    if len(sys.argv) > 2:
        json.dump(tree, open(sys.argv[2], "w"), ensure_ascii=False, indent=1)
    show(tree)


if __name__ == "__main__":
    main()
