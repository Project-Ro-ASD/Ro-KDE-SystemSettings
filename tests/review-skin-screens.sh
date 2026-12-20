#!/usr/bin/env bash
# Open every Ro-skinned System Settings screen on a private X server and save a
# screenshot plus the QML/skin log, with the Ro skin and (for comparison) with
# RO_SYSTEMSETTINGS_SKIN=0. Runs only in a disposable container with both Ro
# packages installed. Usage: review-skin-screens.sh OUTPUT_DIR [MODULE...]
set -euo pipefail
[[ -f /run/.containerenv || -f /.dockerenv ]] || { echo 'Run in a disposable container.' >&2; exit 1; }
out="${1:?output directory}"; shift
mkdir -p "$out"
modules=("$@")
if [[ ${#modules[@]} == 0 ]]; then
    modules=(home kcm_mouse kcm_about-distro kcm_powerdevilprofilesconfig kcm_kscreen kcm_access
             kcm_fonts kcm_animations kcm_updates kcm_workspace kcm_plasmalogin kcm_notifications
             kcm_componentchooser kcm_pulseaudio kcm_ro_secondarycolor kcm_ro_launcher
             kcm_ro_controlcenter kcm_ro_clock kcm_ro_weather kcm_ro_lockscreen kcm_ro_loginscreen kcm_ro_bootscreen)
fi

Xvfb :99 -screen 0 1400x1000x24 -nolisten tcp >/dev/null 2>&1 &
xvfb=$!
trap 'kill $xvfb 2>/dev/null || true' EXIT
sleep 2
export DISPLAY=:99 QT_QPA_PLATFORM=xcb XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true \
    KDE_SESSION_VERSION=6 QT_QPA_PLATFORMTHEME=kde LANG="${REVIEW_LANG:-tr_TR.UTF-8}" LANGUAGE="${REVIEW_LANGUAGE:-tr}" \
    QT_LOGGING_RULES='org.ro.systemsettings.skin=true' QT_FORCE_STDERR_LOGGING=1

own='ro-systemsettings-skin-|qrc:/kcm/|/kcm/|kf\.kcmutils|org/kde/systemsettings|org/kde/kirigami|org/kde/desktop|org/kde/breeze'
errors='ReferenceError|TypeError|is not a type|is not installed|Cannot assign|failed to load|Error loading|Unable to assign|Cannot read property|module ".*" plugin ".*" not found|Type .* unavailable|non-existent property'
for skin in ${REVIEW_MODES:-1 0}; do
    for module in "${modules[@]}"; do
        name="$module-$([[ $skin == 1 ]] && echo ro || echo stock)"
        args=(); [[ "$module" != home ]] && args=("$module")
        RO_SYSTEMSETTINGS_SKIN=$skin timeout --signal=TERM 14s dbus-run-session -- \
            systemsettings "${args[@]}" > "$out/$name.log" 2>&1 &
        pid=$!
        sleep 10
        import -window root "$out/$name.png" 2>/dev/null || true
        wait $pid 2>/dev/null || true
        # Count only errors of System Settings' own screens; other processes started
        # with the session (e.g. Plasma Welcome) write to the same log.
        count="$(grep -E "$errors" "$out/$name.log" | grep -cE "$own" || true)"
        printf '%-40s qml-errors=%s\n' "$name" "$count" | tee -a "$out/summary.txt"
    done
done
