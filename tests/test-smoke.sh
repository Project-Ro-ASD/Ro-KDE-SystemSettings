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

# 2. Exactly the public extension points, nothing else outside docs/licenses
PAYLOAD="$(rpm -qlp "$RPM_FILE")"
EXPECTED="$(printf '%s\n' \
    /usr/lib64/qt6/plugins/plasma/kcms/systemsettings/kcm_ro_settings.so \
    /usr/share/applications/kcm_ro_settings.desktop \
    /usr/share/locale/tr/LC_MESSAGES/kcm_ro_settings.mo \
    /usr/share/systemsettings/categories/settings-ro.desktop | sort)"
ACTUAL="$(grep -vE '^/usr/share/(doc|licenses)/' <<< "$PAYLOAD" | sort)"
diff -u <(echo "$EXPECTED") <(echo "$ACTUAL")
echo "  [OK] Payload is the Ro KCM, its category and its translation"

# 3. No wrapper, preload library or global environment hook
for path in /usr/bin/ro-systemsettings /usr/bin/systemsettings \
    /usr/share/applications/systemsettings.desktop /usr/share/applications/ro-systemsettings.desktop \
    /usr/lib/environment.d/50-ro-kde-systemsettings.conf /etc/profile.d/ro-kde-systemsettings.sh; do
    if grep -Fxq "$path" <<< "$PAYLOAD"; then echo "Forbidden payload: $path" >&2; exit 1; fi
done
if grep -q '/ro-kde-systemsettings/' <<< "$(grep -vE '^/usr/share/(doc|licenses)/' <<< "$PAYLOAD")"; then
    echo 'Forbidden private override directory in payload' >&2; exit 1
fi

echo "==> Smoke test PASSED for $RPM_FILE!"
