#!/usr/bin/env python3
"""Check that every translatable string of the Ro screens has a translation.

System Settings loads KCM QML with the KCM plugin id as translation domain and
its shell with the "systemsettings" domain. A Ro screen that changes an
upstream string (wording, a trailing colon, a context) loses the upstream
translation. Each i18n call is looked up in the installed upstream catalog of
its domain and in the Ro catalogs shipped by the skin (overrides/translations).

Run where the upstream catalogs are installed (a Fedora 44 container with the
KDE packages). Usage: check-skin-i18n.py [LANG] (default tr). Exit 1 on gaps.
"""
import json
from pathlib import Path
import re
import subprocess
import sys
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
QML = ROOT / "overrides" / "qml"
LANG = sys.argv[1] if len(sys.argv) > 1 else "tr"
LOCALE = Path("/usr/share/locale") / LANG / "LC_MESSAGES"

STRING = r'"((?:[^"\\]|\\.)*)"'
CALLS = [
    ("i18n", re.compile(r'\bx?i18n\(\s*' + STRING), lambda m: (None, m[1])),
    ("i18nc", re.compile(r'\bx?i18nc\(\s*' + STRING + r'\s*,\s*' + STRING), lambda m: (m[1], m[2])),
    ("i18np", re.compile(r'\bx?i18np\(\s*' + STRING), lambda m: (None, m[1])),
    ("i18ncp", re.compile(r'\bx?i18ncp\(\s*' + STRING + r'\s*,\s*' + STRING), lambda m: (m[1], m[2])),
]
TURKISH = re.compile(r"[çğıöşüÇĞİÖŞÜ]")


def unescape(text):
    return text.encode().decode("unicode_escape").encode("latin-1").decode("utf-8")


def domain_for(path):
    if path.startswith("/kcm/") and not path.startswith("/kcm/components/"):
        return path.split("/")[2]
    if path.startswith("/qt/qml/org/kde/systemsettings/"):
        return "systemsettings"
    return None  # Kirigami/qqc2 controls: no user strings of their own


def catalog(domain, cache={}):
    if domain in cache:
        return cache[domain]
    entries = set()
    for mo in [LOCALE / f"{domain}.mo", ROOT / "overrides" / "translations" / f"{domain}.po"]:
        if not mo.exists():
            continue
        po = subprocess.run(["msgunfmt", str(mo)] if mo.suffix == ".mo" else ["msgcat", str(mo)],
                            capture_output=True, text=True, check=True).stdout
        for block in po.split("\n\n"):
            ctx = re.search(r'^msgctxt (".*"(?:\n".*")*)', block, re.M)
            mid = re.search(r'^msgid (".*"(?:\n".*")*)', block, re.M)
            msgstr = re.search(r'^msgstr(?:\[0\])? (".*"(?:\n".*")*)', block, re.M)
            if not mid or not msgstr:
                continue
            join = lambda s: "".join(unescape(x) for x in re.findall(STRING, s))
            if join(msgstr[1]):
                entries.add((join(ctx[1]) if ctx else None, join(mid[1])))
    cache[domain] = entries
    return entries


def main():
    tree = ET.parse(QML / "overrides.qrc")
    missing, literal, checked = {}, {}, 0
    for resource in tree.getroot().iter("qresource"):
        prefix = "/" + resource.get("prefix", "/").strip("/")
        for item in resource.iter("file"):
            path = prefix.rstrip("/") + "/" + (item.get("alias") or item.text)
            domain = domain_for(path)
            if not domain or not item.text.endswith(".qml"):
                continue
            text = (QML / item.text).read_text()
            entries = catalog(domain)
            for _, pattern, key in CALLS:
                for match in pattern.finditer(text):
                    ctx, msgid = (unescape(x) if x is not None else None for x in key(match))
                    checked += 1
                    if TURKISH.search(msgid):
                        literal.setdefault(item.text, []).append(msgid)
                    elif (ctx, msgid) not in entries:
                        missing.setdefault(item.text, []).append((domain, ctx, msgid))
    for name, rows in sorted(missing.items()):
        print(f"{name}: {len(rows)} untranslated")
        for domain, ctx, msgid in rows:
            print(f"    [{domain}] {('(' + ctx + ') ') if ctx else ''}{msgid!r}")
    for name, rows in sorted(literal.items()):
        print(f"{name}: {len(rows)} Turkish literal msgids (shown as is in every language)")
    total = sum(len(r) for r in missing.values())
    print(json.dumps({"checked": checked, "untranslated": total,
                      "turkish_literals": sum(len(r) for r in literal.values())}))
    return 1 if total else 0


if __name__ == "__main__":
    sys.exit(main())
