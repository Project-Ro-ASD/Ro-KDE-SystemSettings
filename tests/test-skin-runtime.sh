#!/usr/bin/env bash
# Release gate for the Ro screens, with both Ro packages installed in a
# disposable Fedora 44 container: every skinned screen opens without QML
# errors, every manifest group is active on this system and every
# translatable string has a Turkish translation.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
require_disposable
out="${1:-$REPO_DIR/.work/skin-screens}"
rm -rf "$out"
REVIEW_MODES=1 bash "$REPO_DIR/tests/review-skin-screens.sh" "$out"

fail=0
if grep -v 'qml-errors=0$' "$out/summary.txt"; then
    echo 'Ro screens report QML errors:' >&2
    grep -hE 'ReferenceError|TypeError|is not a type|is not installed|Cannot assign|Error loading|Unable to assign|unavailable' "$out"/*-ro.log | sort -u | head -40 >&2
    fail=1
fi

groups="$(python3 -c 'import json; print("\n".join(g["id"] for g in json.load(open("/usr/share/ro-kde-systemsettings/skin/manifest.json"))["groups"]))')"
while read -r group; do
    grep -q "group $group active" "$out/home-ro.log" || { echo "Skin group $group is not active" >&2; fail=1; }
done <<< "$groups"

python3 "$REPO_DIR/tests/check-skin-i18n.py" > "$out/i18n.txt" || { cat "$out/i18n.txt" >&2; fail=1; }
tail -1 "$out/i18n.txt"

[[ $fail == 0 ]] && echo 'Ro screens runtime gate passed'
exit $fail
