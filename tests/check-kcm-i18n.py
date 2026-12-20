#!/usr/bin/env python3
"""Check that every translatable string of the Ro settings pages (kcm/) is in the
Turkish catalog kcm/po/tr/kcm_ro_settings.po.

The pages read their catalog under their plugin id (the build installs this one
catalog under each name), so a string missing here shows up in English. Runs
anywhere: no KDE packages needed. Exit 1 on gaps.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PO = ROOT / "kcm" / "po" / "tr" / "kcm_ro_settings.po"

STRING = r'"((?:[^"\\]|\\.)*)"'
CALLS = [
    re.compile(r'\bi18nc\(\s*' + STRING + r'\s*,\s*' + STRING),
    re.compile(r'\bi18ndc\(\s*"[^"]*"\s*,\s*' + STRING + r'\s*,\s*' + STRING),
    re.compile(r'\bi18n\(\s*' + STRING),
]


def catalog():
    """(msgctxt, msgid) pairs with a non-empty msgstr; strings may span lines."""
    entries = set()
    current, field = {}, None
    for line in PO.read_text(encoding="utf-8").splitlines() + [""]:
        line = line.strip()
        keyword = re.match(r'^(msgctxt|msgid|msgstr) ' + STRING + '$', line)
        if keyword:
            field = keyword[1]
            current[field] = keyword[2]
        elif line.startswith('"') and field:
            current[field] += re.match('^' + STRING + '$', line)[1]
        elif not line:
            if current.get("msgid") and current.get("msgstr"):
                entries.add((current.get("msgctxt"), current["msgid"]))
            current, field = {}, None
    return entries


def main():
    known = catalog()
    missing = []
    files = sorted(ROOT.glob("kcm/**/*.qml")) + sorted(ROOT.glob("kcm/**/*.cpp"))
    for path in files:
        text = path.read_text(encoding="utf-8")
        for number, line in enumerate(text.splitlines(), 1):
            for pattern in CALLS:
                for match in pattern.finditer(line):
                    if pattern is CALLS[2]:
                        key = (None, match[1])
                    else:
                        key = (match[1], match[2])
                    if key not in known:
                        missing.append(f"{path.relative_to(ROOT)}:{number}: {key[0]!r} {key[1]!r}")
    for item in missing:
        print(item)
    print(f"{len(missing)} untranslated string(s) in the Ro settings pages")
    sys.exit(1 if missing else 0)


if __name__ == "__main__":
    main()
