#!/usr/bin/env python3
"""Ro FormGroup/FormEntry/RadioButton: untitled entries keep their text (Proxy page).

Runs a Qt Quick Test offscreen against copies of the overrides, once for each form
style (cards and flat). Needs qmltestrunner (qt6-qtdeclarative-devel) and Kirigami.
"""
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RUNNERS = ("/usr/lib64/qt6/bin/qmltestrunner", "/usr/lib/qt6/bin/qmltestrunner", "qmltestrunner-qt6")


def runner():
    for candidate in RUNNERS:
        found = shutil.which(candidate)
        if found:
            return found
    sys.exit("qmltestrunner not found (install qt6-qtdeclarative-devel)")


def check(style):
    with tempfile.TemporaryDirectory(prefix="ro-form-entry-") as work:
        work = Path(work)
        forms = ROOT / "overrides/qml/forms/private" / style
        shutil.copy(forms / "FormGroup.qml", work / "RoFormGroup.qml")
        shutil.copy(forms / "FormEntry.qml", work / "RoFormEntry.qml")
        shutil.copy(ROOT / "overrides/qml/desktop/RadioButton.qml", work / "RoRadioButton.qml")
        # RadioButton.qml takes Label from its own directory in org.kde.desktop.
        (work / "Label.qml").write_text("import QtQuick.Controls as QQC2\nQQC2.Label {}\n")
        shutil.copy(ROOT / "tests/form-entry/tst_formentry.qml", work / "tst_formentry.qml")
        env = dict(os.environ, QT_QPA_PLATFORM="offscreen",
                   QT_QUICK_CONTROLS_STYLE="org.kde.desktop")
        result = subprocess.run([runner(), "-input", str(work)], env=env,
                                capture_output=True, text=True, timeout=120)
    output = result.stdout + result.stderr
    print(output)
    if result.returncode != 0:
        sys.exit(f"form entry test failed ({style})")
    if "Binding loop" in output or "QML" in output and "Error" in output:
        sys.exit(f"form entry test logged a binding loop or QML error ({style})")


if __name__ == "__main__":
    for form_style in ("cards", "flat"):
        check(form_style)
    print("Form entry checks passed")
