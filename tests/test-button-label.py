#!/usr/bin/env python3
"""Ro Button/ToolButton: mnemonic label, Alt shortcuts and colours (GitHub #45).

Runs a Qt Quick Test offscreen against copies of overrides/qml/desktop/Button.qml
and ToolButton.qml. Needs qmltestrunner (qt6-qtdeclarative-devel) and Kirigami.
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


def main():
    with tempfile.TemporaryDirectory(prefix="ro-button-label-") as work:
        work = Path(work)
        shutil.copy(ROOT / "overrides/qml/desktop/Button.qml", work / "RoButton.qml")
        shutil.copy(ROOT / "overrides/qml/desktop/ToolButton.qml", work / "RoToolButton.qml")
        shutil.copy(ROOT / "overrides/qml/desktop/ComboBox.qml", work / "RoComboBox.qml")
        shutil.copy(ROOT / "tests/button-label/tst_buttonlabel.qml", work / "tst_buttonlabel.qml")
        env = dict(os.environ, QT_QPA_PLATFORM="offscreen")
        result = subprocess.run([runner(), "-input", str(work)], env=env,
                                capture_output=True, text=True, timeout=120)
    output = result.stdout + result.stderr
    print(output)
    if result.returncode != 0:
        sys.exit("button label test failed")
    if "Binding loop" in output or "QML" in output and "Error" in output:
        sys.exit("button label test logged a binding loop or QML error")
    print("Button label checks passed")


if __name__ == "__main__":
    main()
