#!/usr/bin/env python3
"""Turn Fedora's plasma-systemsettings spec into the Ro-ASD rebuild spec.

Usage: python3 packaging/fedora/plasma-systemsettings/apply-ro-asd-spec.py <path/to/plasma-systemsettings.spec>

Adds only:
  - the Ro skin hook sources (hook/roskin.cpp, hook/roskin.h), copied into app/
  - patches/systemsettings/*.patch, in order
  - Provides: ro-systemsettings-skin-hook = <HookVersion>
  - the roasdN release tag and a changelog entry
Fedora's own build steps, file list and dependencies are left untouched.
The spec is edited in place; run it on a fresh copy of Fedora's spec.
"""
from datetime import date
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[3]
# roasd2: QML mirror in a persistent cache (QML disk cache works across runs).
# roasd3: hook 2, Ro icons for modules in the placement part.
# roasd4: patch 0002, no crash after Apply when the subcategory row is gone.
# roasd5: style sheet lifted while the network page is built.
# roasd6: patch 0003, left pages stay built and open quickly again.
# roasd7: patch 0004, one caching file selector instead of one per page.
RELEASE_TAG = "roasd7"


def hook_version():
    text = (ROOT / "hook" / "roskin.h").read_text()
    match = re.search(r"HookVersion\s*=\s*(\d+)", text)
    if not match:
        sys.exit("HookVersion not found in hook/roskin.h")
    return match[1]


def rpm_date():
    d = date.today()
    days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    return f"{days[d.weekday()]} {months[d.month - 1]} {d.day:02d} {d.year}"


def replace_once(text, old, new):
    if text.count(old) != 1:
        sys.exit(f"spec layout not recognised, expected exactly one: {old.strip()!r}")
    return text.replace(old, new)


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    spec_path = Path(sys.argv[1])
    spec = spec_path.read_text()
    if "Ro-ASD" in spec:
        sys.exit("spec already contains Ro-ASD changes; start from Fedora's original spec")

    patches = sorted((ROOT / "patches" / "systemsettings").glob("*.patch"))
    if not patches:
        sys.exit("no patches found in patches/systemsettings")

    spec, n = re.subn(r"^(Release:\s*)(\d+)(%\{\?dist\})$", rf"\g<1>\g<2>.{RELEASE_TAG}\g<3>",
                      spec, count=1, flags=re.M)
    if n != 1:
        sys.exit("Release line not recognised")

    lines = ["", "# Ro-ASD (Ro-KDE-SystemSettings): Ro skin hook, see hook/ and patches/systemsettings/",
             "Source100: roskin.cpp",
             "Source101: roskin.h"]
    lines += [f"Patch{i}: {p.name}" for i, p in enumerate(patches, start=100)]
    spec, n = re.subn(r"^(Source1:.*\n)", lambda m: m[1] + "\n".join(lines) + "\n", spec, count=1, flags=re.M)
    if n != 1:
        sys.exit("Source1 line not recognised")

    spec = replace_once(spec, "Requires:      kf6-kirigami2%{?_isa}\n",
                        "Requires:      kf6-kirigami2%{?_isa}\n"
                        "# Ro-ASD: contract version of the Ro skin manifest this build understands\n"
                        f"Provides:      ro-systemsettings-skin-hook = {hook_version()}\n")

    spec = replace_once(spec, "%autosetup -n %{base_name}-%{version} -p1\n",
                        "%autosetup -n %{base_name}-%{version} -p1\n"
                        "# Ro-ASD: Ro skin hook sources\n"
                        "cp -p %{SOURCE100} %{SOURCE101} app/\n")

    version = re.search(r"^Version:\s*(\S+)", spec, re.M)[1]
    release = re.search(r"^Release:\s*(\S+?)%\{\?dist\}", spec, re.M)[1]
    entry = (f"* {rpm_date()} Ro-ASD Maintainers <maintainers@project-ro-asd.org> - {version}-{release}\n"
             "- Ro-ASD rebuild: Ro skin hook (Ro-KDE-SystemSettings)\n"
             "- The Ro QML mirror is kept in ~/.cache, so pages are compiled once, not on every start\n"
             "- Hook 2: the Ro skin can give modules their own icon\n"
             "- No crash after Apply when the remembered subcategory row is gone\n"
             "- Pages stay built after leaving them, so returning to them is quick\n"
             "- Pages open faster: QML file selectors are asked once per file\n\n")
    spec = replace_once(spec, "%changelog\n", "%changelog\n" + entry)

    spec_path.write_text(spec)


if __name__ == "__main__":
    main()
