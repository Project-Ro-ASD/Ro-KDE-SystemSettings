#!/usr/bin/env python3
"""Stage the Ro skin for System Settings from the developer's override map.

overrides/qml/overrides.qrc is the single source of truth: every entry maps
an upstream resource path (prefix + alias) to a Ro file. This script groups
those entries (overrides/skin-groups.json), copies the files, compiles the
translation catalogs and writes manifest.json for the Ro skin hook
(hook/roskin.cpp) into OUTPUT_DIR, which is installed as
/usr/share/ro-kde-systemsettings/skin.

Usage: generate-skin.py OUTPUT_DIR
"""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
QML = ROOT / "overrides" / "qml"
HOOK_VERSION = 2


def qrc_entries():
    tree = ET.parse(QML / "overrides.qrc")
    entries = []
    for resource in tree.getroot().iter("qresource"):
        prefix = "/" + resource.get("prefix", "/").strip("/")
        for item in resource.iter("file"):
            alias = item.get("alias") or item.text
            path = (prefix.rstrip("/") + "/" + alias).replace("//", "/")
            source = QML / item.text
            if not source.is_file():
                sys.exit(f"overrides.qrc references a missing file: {item.text}")
            entries.append((path, source))
    paths = [p for p, _ in entries]
    if len(paths) != len(set(paths)):
        sys.exit("overrides.qrc maps one resource path twice")
    return entries


def group_for(path, groups):
    for group in groups:
        if path.startswith(group["prefix"]):
            if group["id"] == "kcm_*":
                return dict(group, id=path.split("/")[2])
            return group
    sys.exit(f"no skin group for {path}; add one to overrides/skin-groups.json")


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    out = Path(sys.argv[1])
    if out.exists():
        shutil.rmtree(out)
    out.mkdir(parents=True)
    config = json.loads((ROOT / "overrides" / "skin-groups.json").read_text())
    defaults = config["validated_defaults"]

    groups = {}
    for path, source in qrc_entries():
        spec = group_for(path, config["groups"])
        group = groups.setdefault(spec["id"], {
            "id": spec["id"],
            "validated": dict(defaults, **spec.get("validated", {})),
            "needs": spec.get("needs", []),
            "intercept": "import_module" not in spec,
            "importPaths": ["imports"] if "import_module" in spec else [],
            "files": {},
        })
        if "import_module" in spec:
            relative = Path("imports") / spec["import_module"] / path[len(spec["prefix"]):]
        else:
            relative = Path("qml") / path.lstrip("/")
        (out / relative).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, out / relative)
        group["files"][path] = str(relative)

    for group in groups.values():
        unknown = [n for n in group["needs"] if n not in groups]
        if unknown:
            sys.exit(f"group {group['id']} needs unknown groups {unknown}")

    manifest = {"schema": 1, "hook": HOOK_VERSION, "groups": sorted(groups.values(), key=lambda g: g["id"])}

    translations = config.get("translations")
    if translations:
        # overrides/translations/<domain>.po holds only Ro additions. The hook
        # replaces a whole domain catalog, so each one is merged over the
        # installed upstream catalog (Ro entries win) and shipped complete.
        upstream_dir = Path(os.environ.get("RO_SKIN_UPSTREAM_LOCALE", "/usr/share/locale")) / "tr" / "LC_MESSAGES"
        domains = []
        for po in sorted((ROOT / translations["dir"]).glob("*.po")):
            upstream = upstream_dir / (po.stem + ".mo")
            if not upstream.is_file():
                sys.exit(f"upstream catalog {upstream} is missing; install its package for the build")
            target = out / "locale" / "tr" / "LC_MESSAGES" / (po.stem + ".mo")
            target.parent.mkdir(parents=True, exist_ok=True)
            with tempfile.TemporaryDirectory() as tmp:
                base = Path(tmp) / "upstream.po"
                merged = Path(tmp) / "merged.po"
                subprocess.run(["msgunfmt", "-o", str(base), str(upstream)], check=True)
                subprocess.run(["msgcat", "--use-first", "-o", str(merged), str(po), str(base)], check=True)
                subprocess.run(["msgfmt", "--check-format", "-o", str(target), str(merged)], check=True)
            domains.append(po.stem)
        manifest["translations"] = {"dir": "locale", "domains": domains,
                                    "validated": dict(defaults, **translations.get("validated", {}))}

    categories = config.get("categories")
    if categories:
        target = out / "categories"
        target.mkdir()
        for desktop in sorted((ROOT / categories["dir"]).glob("*.desktop")):
            shutil.copy2(desktop, target / desktop.name)
        manifest["categories"] = {"dir": "categories",
                                  "validated": dict(defaults, **categories.get("validated", {}))}

    stylesheet = config.get("stylesheet")
    if stylesheet:
        source = ROOT / stylesheet["file"]
        shutil.copy2(source, out / source.name)
        manifest["stylesheet"] = {"file": source.name,
                                  "validated": dict(defaults, **stylesheet.get("validated", {}))}
        if stylesheet.get("holdFor"):
            manifest["stylesheet"]["holdFor"] = stylesheet["holdFor"]

    pages = config.get("pages")
    if pages:
        manifest["pages"] = {"keep": pages["keep"], "except": pages.get("except", []),
                             "validated": dict(defaults, **pages.get("validated", {}))}

    placement = config.get("placement")
    if placement:
        manifest["placement"] = {"modules": placement["modules"],
                                 "validated": dict(defaults, **placement.get("validated", {}))}

    (out / "manifest.json").write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n")
    print(f"Ro skin: {sum(len(g['files']) for g in groups.values())} files in {len(groups)} groups -> {out}")


if __name__ == "__main__":
    main()
