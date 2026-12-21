#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "$0")/lib.sh"
resolve_rpm "${1:-}"
echo "==> Running smoke tests for ro-kde-systemsettings..."

# 1. Package identity
[[ "$(rpm -qp --qf '%{NAME}' "$RPM_FILE")" == ro-kde-systemsettings ]]
[[ "$(rpm -qp --qf '%{ARCH}' "$RPM_FILE")" == x86_64 ]]
[[ "$(rpm -qp --qf '%{VERSION}' "$RPM_FILE")" == "$VERSION" ]]
[[ "$(rpm -qp --qf '%{RELEASE}' "$RPM_FILE")" == 1.roasd1.fc44 ]]
[[ "$(rpm -qp --qf '%{LICENSE}' "$RPM_FILE")" == "$(sed -n 's/^License: *//p' "$REPO_DIR/packaging/fedora/ro-kde-systemsettings.spec")" ]]
HOOK_VERSION="$(sed -n 's/.*HookVersion = \([0-9]*\);.*/\1/p' "$REPO_DIR/hook/roskin.h")"
rpm -qp --requires "$RPM_FILE" | grep -qE "^ro-systemsettings-skin-hook >= ${HOOK_VERSION}\$"
# Ro icons for the sidebar
[[ "$(rpm -qlp "$RPM_FILE" | grep -c '^/usr/share/icons/hicolor/scalable/apps/ro-settings-.*\.svg$')" -ge 14 ]]

# 2. Ro page: public KCM extension points
PAYLOAD="$(rpm -qlp "$RPM_FILE")"
ro_pages=()
for kcm in "${RO_KCMS[@]}"; do
    ro_pages+=("/usr/lib64/qt6/plugins/plasma/kcms/systemsettings/$kcm.so" "/usr/share/applications/$kcm.desktop"
               "/usr/share/locale/tr/LC_MESSAGES/$kcm.mo")
done
for path in "${ro_pages[@]}" \
    /usr/share/plasma/systemsettings/externalmodules/ro-kdeconnect.desktop; do
    grep -Fxq "$path" <<< "$PAYLOAD" || { echo "Missing $path" >&2; exit 1; }
done
echo "  [OK] Ro page"

# 2b. Login screen accent sync: KAuth helper, its polkit actions and the KDED module
for path in /usr/libexec/kf6/kauth/ro_loginscreen_helper \
    /usr/share/polkit-1/actions/org.projectro.loginscreen.policy \
    /usr/share/dbus-1/system.d/org.projectro.loginscreen.conf \
    /usr/share/dbus-1/system-services/org.projectro.loginscreen.service \
    /usr/lib64/qt6/plugins/kf6/kded/ro_login_accent.so; do
    grep -Fxq "$path" <<< "$PAYLOAD" || { echo "Missing $path" >&2; exit 1; }
done
echo "  [OK] Login screen accent sync"
for path in /usr/libexec/kf6/kauth/ro_bootscreen_helper /usr/share/polkit-1/actions/org.projectro.bootscreen.policy; do
    grep -Fxq "$path" <<< "$PAYLOAD" || { echo "Missing $path" >&2; exit 1; }
done
echo "  [OK] Boot screen helper"
grep -Fxq /usr/lib64/qt6/plugins/kf6/kded/ro_folder_accent.so <<< "$PAYLOAD" || { echo "Missing ro_folder_accent.so" >&2; exit 1; }
grep -Fxq /usr/lib64/qt6/plugins/kf6/kded/ro_second_screen.so <<< "$PAYLOAD" || { echo "Missing ro_second_screen.so" >&2; exit 1; }
echo "  [OK] Folder preview accent module"
grep -Fxq /usr/lib64/qt6/plugins/kf6/kded/ro_splash_background.so <<< "$PAYLOAD" || { echo "Missing ro_splash_background.so" >&2; exit 1; }
echo "  [OK] Splash background module"

# 3. Ro skin: manifest and every file it names
SKIN=/usr/share/ro-kde-systemsettings/skin
grep -Fxq "$SKIN/manifest.json" <<< "$PAYLOAD"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
(cd "$tmp" && rpm2cpio "$RPM_FILE" | cpio -idm --quiet ".$SKIN/manifest.json")
python3 -c '
import json, sys
m = json.load(open(sys.argv[1]))
base = sys.argv[2]
for group in m["groups"]:
    for rel in group["files"].values():
        print(f"{base}/{rel}")
for domain in m["translations"]["domains"]:
    print(f"{base}/locale/tr/LC_MESSAGES/{domain}.mo")
' "$tmp$SKIN/manifest.json" "$SKIN" > "$tmp/expected"
missing="$(sort "$tmp/expected" | comm -23 - <(sort <<< "$PAYLOAD"))"
[[ -z "$missing" ]] || { echo "Manifest files missing from payload:" >&2; echo "$missing" >&2; exit 1; }
echo "  [OK] Ro skin: $(wc -l < "$tmp/expected") manifest files present"

# 4. No wrapper, preload library, global environment hook or Fedora-owned path
for path in /usr/bin/ro-systemsettings /usr/bin/systemsettings \
    /usr/share/applications/systemsettings.desktop /usr/share/applications/ro-systemsettings.desktop \
    /usr/lib/environment.d/50-ro-kde-systemsettings.conf /etc/profile.d/ro-kde-systemsettings.sh; do
    if grep -Fxq "$path" <<< "$PAYLOAD"; then echo "Forbidden payload: $path" >&2; exit 1; fi
done
# The Ro page is no longer a separate category: it is spread over the KDE ones.
if grep -E '/systemsettings/categories/settings-ro\.desktop$' <<< "$PAYLOAD"; then
    echo 'The separate Ro category is back in the payload' >&2; exit 1
fi
if grep -E '\.so$' <<< "$PAYLOAD" | grep -vE '/kcm_ro_(secondarycolor|launcher|controlcenter|clock|weather|lockscreen|loginscreen|bootscreen)\.so$' \
    | grep -vFx -e /usr/lib64/qt6/plugins/kf6/kded/ro_login_accent.so -e /usr/lib64/qt6/plugins/kf6/kded/ro_folder_accent.so -e /usr/lib64/qt6/plugins/kf6/kded/ro_second_screen.so -e /usr/lib64/qt6/plugins/kf6/kded/ro_splash_background.so; then
    echo 'Unexpected shared library in payload' >&2; exit 1
fi

echo "==> Smoke test PASSED for $RPM_FILE!"
