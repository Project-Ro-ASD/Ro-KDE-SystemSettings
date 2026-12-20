#!/usr/bin/env python3
"""Find sidebar pages that show the same picture as a neighbour.

Resolves every category and module icon of the tree that tree.py builds through
the Ro icon theme chain (ro-icons, Papirus-Dark, Papirus, Breeze, hicolor) to the
file that is drawn, following symlinks, and reports two siblings, or a category
and one of its pages, that end up with the same file. Two pages anywhere in the sidebar must not share a picture either. A
category may share the icon of the page that owns it (the page it opens) or of a
page with its own name.

Usage (on a Ro-ASD system or VM, after tree.py wrote tree.json):
  python3 tests/settings-tree/icon-duplicates.py /tmp/modules.json /tmp/tree.json
Exit 1 when duplicates remain.
"""
import configparser
import glob
import json
import os
import sys

THEMES = ["ro-icons", "Papirus-Dark", "Papirus", "breeze-dark", "breeze", "hicolor"]
SIZES = ["32x32", "48x48", "64x64", "scalable", "24x24", "22x22", "16x16"]
SKIN = "/usr/share/ro-kde-systemsettings/skin"
CATEGORY_DIRS = [SKIN + "/categories", "/usr/share/systemsettings/categories"]
EXTERNAL = "/usr/share/plasma/systemsettings/externalmodules"


def desktop(path):
    parser = configparser.RawConfigParser(strict=False, interpolation=None)
    parser.optionxform = str
    parser.read(path)
    return parser["Desktop Entry"] if parser.has_section("Desktop Entry") else {}


def resolve(name):
    if not name:
        return ""
    if name.startswith("/"):
        return os.path.realpath(name)
    for theme in THEMES:
        for size in SIZES:
            for pattern in (f"/usr/share/icons/{theme}/{size}/*/{name}.svg",
                            f"/usr/share/icons/{theme}/{size}/*/{name}.png",
                            f"/usr/share/icons/{theme}/*/{size.split('x')[0]}/{name}.svg"):
                hits = glob.glob(pattern)
                if hits:
                    return os.path.realpath(hits[0])
    return "missing:" + name


def main():
    modules = {m["id"]: m for m in json.load(open(sys.argv[1]))}
    for path in glob.glob(EXTERNAL + "/*.desktop"):
        modules.setdefault(os.path.basename(path)[:-8], {"icon": desktop(path).get("Icon", "")})
    places = {}
    if os.path.exists(SKIN + "/manifest.json"):
        places = json.load(open(SKIN + "/manifest.json")).get("placement", {}).get("modules", {})
    categories = {}
    for directory in reversed(CATEGORY_DIRS):
        for path in glob.glob(directory + "/*.desktop"):
            entry = desktop(path)
            if entry.get("X-KDE-System-Settings-Category"):
                categories[entry["X-KDE-System-Settings-Category"]] = entry.get("Icon", "")

    def icon(node):
        if node.get("type") == "category":
            return categories.get(node["id"], "")
        return places.get(node["id"], {}).get("icon") or modules.get(node["id"], {}).get("icon", "")

    problems = []

    def walk(node):
        children = [c for c in node.get("children", []) if not c.get("hidden")]
        files = {}
        for child in children:
            files.setdefault(resolve(icon(child)), []).append(child)
        for file, same in files.items():
            if len(same) > 1:
                problems.append(f"{node['name']}: " + ", ".join(c["name"] for c in same) + f" -> {file}")
        if node.get("type") == "category" and node["id"] != "rootcategory":
            mine = resolve(icon(node))
            for child in children:
                if child["id"] == node.get("owner") or child["name"] == node["name"]:
                    continue
                if resolve(icon(child)) == mine:
                    problems.append(f"{node['name']} (category) and {child['name']} -> {mine}")
        for child in children:
            walk(child)

    pages = {}

    def collect(node):
        for child in node.get("children", []):
            if child.get("hidden"):
                continue
            if child.get("type") != "category":
                pages.setdefault(resolve(icon(child)), []).append(child["name"])
            collect(child)

    for root in json.load(open(sys.argv[2])):
        walk(root)
        collect(root)
    for file, names in pages.items():
        if len(names) > 1:
            line = "pages: " + ", ".join(names) + f" -> {file}"
            if not any(", ".join(names) in p for p in problems):
                problems.append(line)
    for problem in problems:
        print(problem)
    print(f"{len(problems)} duplicate icon(s)")
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
