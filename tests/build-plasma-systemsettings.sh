#!/usr/bin/env bash
# Build Ro-ASD's plasma-systemsettings rebuild (Fedora spec + Ro skin hook) in a
# disposable Fedora 44 container. Usage: build-plasma-systemsettings.sh OUTPUT_DIR
# Leaves the binary RPM and the SRPM in OUTPUT_DIR. Set RO_FAST_BUILD=1 to skip
# the debuginfo split (test builds only; release builds keep Fedora's settings).
set -euo pipefail
source "$(dirname "$0")/lib.sh"
out="${1:?output directory}"
[[ -f /run/.containerenv || -f /.dockerenv ]] || { echo 'Run in a disposable container.' >&2; exit 1; }
[[ "$(rpm -E '%{fedora}')" == 44 ]]
# Fedora's spec downloads from %{stable_kf6}; without kf6-rpm-macros the URL stays literal.
[[ "$(rpm -E '%{stable_kf6}')" != '%{stable_kf6}' ]] || { echo 'Install kf6-rpm-macros (tests/prepare-fedora44.sh).' >&2; exit 1; }

pkg="$REPO_DIR/packaging/fedora/plasma-systemsettings"
top="${RPMBUILD_TOPDIR:-$REPO_DIR/.work/plasma-systemsettings}"
[[ ! -e "$top/RPMS" ]] || { echo "Use a fresh RPMBUILD_TOPDIR: $top" >&2; exit 1; }
mkdir -p "$top"/{SPECS,SOURCES,RPMS,SRPMS} "$out"

cp "$pkg/plasma-systemsettings.spec.fedora" "$top/SPECS/plasma-systemsettings.spec"
cp "$REPO_DIR"/hook/roskin.cpp "$REPO_DIR"/hook/roskin.h "$REPO_DIR"/patches/systemsettings/*.patch "$top/SOURCES/"

read -r source0 sha < <(python3 -c 'import json,sys; b=json.load(open(sys.argv[1])); print(b["source0"], b["source0_sha256"])' "$pkg/baseline.json")
# KDE's download redirector picks a random mirror; retry, then fall back to the
# same tarball inside Fedora's SRPM. The SHA256 from baseline.json decides either way.
for attempt in 1 2 3; do
    [[ -f "$top/SOURCES/$source0" ]] && break
    spectool -g -C "$top/SOURCES" -S "$top/SPECS/plasma-systemsettings.spec" || true
done
if [[ ! -f "$top/SOURCES/$source0" ]]; then
    nevr="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["fedora_nevr"])' "$pkg/baseline.json")"
    srpm_dir="$(mktemp -d)"
    dnf download --source --destdir "$srpm_dir" "$nevr"
    (cd "$top/SOURCES" && rpm2cpio "$srpm_dir"/*.src.rpm | cpio -idm --quiet "$source0")
fi
echo "$sha  $top/SOURCES/$source0" | sha256sum -c -

python3 "$pkg/apply-ro-asd-spec.py" "$top/SPECS/plasma-systemsettings.spec"
dnf builddep -y "$top/SPECS/plasma-systemsettings.spec"

extra=()
[[ "${RO_FAST_BUILD:-0}" == 1 ]] && extra+=(--define 'debug_package %{nil}')
rpmbuild -ba --define "_topdir $top" --define 'dist .fc44' "${extra[@]}" "$top/SPECS/plasma-systemsettings.spec"

version="$(awk '/^Version:/ { print $2; exit }' "$pkg/plasma-systemsettings.spec.fedora")"
cp "$top"/RPMS/x86_64/plasma-systemsettings-"$version"-*.x86_64.rpm "$top"/SRPMS/plasma-systemsettings-"$version"-*.src.rpm "$out/"
rpm -qp --provides "$out"/plasma-systemsettings-*.x86_64.rpm | grep -qE '^ro-systemsettings-skin-hook = [0-9]+$'
qt="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["qt_private_api"])' "$pkg/baseline.json")"
rpm -qp --requires "$out"/plasma-systemsettings-*.x86_64.rpm | grep -qxF "libQt6Qml.so.6(Qt_${qt}_PRIVATE_API)(64bit)"
ls -l "$out"
