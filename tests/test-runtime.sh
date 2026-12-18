#!/usr/bin/env bash
# Load the Ro settings pages through Fedora's own KCM host and keep the event loop alive.
# Offscreen rendering cannot prove visual correctness; it catches missing QML
# modules, plugin load errors and crashes.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
# KCMUtils shows QML load errors inside the page, not on stderr, so check every
# module the page imports against the installed QML tree first.
while read -r module; do
    dir="/usr/lib64/qt6/qml/${module//.//}"
    [[ -f "$dir/qmldir" ]] || { echo "QML module $module is not installed ($dir)" >&2; exit 1; }
done < <(sed -n 's/^import \([A-Za-z][A-Za-z0-9.]*\).*/\1/p' "$REPO_DIR"/kcm/*/ui/main.qml | sort -u)
echo 'All QML imports of the Ro settings pages are installed'
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
chmod 700 "$tmp"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software XDG_RUNTIME_DIR="$tmp" \
    XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache"
for kcm in "${RO_KCMS[@]}"; do
    status=0
    timeout --signal=TERM 12s dbus-run-session -- kcmshell6 "$kcm" > "$tmp/log" 2>&1 || status=$?
    cat "$tmp/log"
    [[ "$status" == 124 ]] || { echo "kcmshell6 $kcm exited early ($status)" >&2; exit 1; }
    if grep -iE 'failed to load|is not installed|is not a type|module .* not found|cannot load library|undefined symbol|segmentation fault|ReferenceError|TypeError' "$tmp/log"; then
        echo "$kcm reported QML/plugin errors" >&2; exit 1
    fi
done
echo 'Ro settings pages runtime smoke passed'
