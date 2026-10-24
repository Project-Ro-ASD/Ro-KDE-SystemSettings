#!/usr/bin/env python3
"""Preserve the approved developer geometry and KCM action handlers."""
from pathlib import Path
import re
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[1]
BASE = '4a0f33ad2b6689307dc3bc67e0ff937f0212b809'


class VisualContract(unittest.TestCase):
    def test_approved_geometry_and_actions(self):
        geometry = re.compile(r'^\s*(?:(?:implicit|minimum|maximum|preferred)?(?:Width|Height)|width|height|radius|spacing|padding|\w+Padding|anchors\.\w+|Layout\.\w+|on\w+):')
        for file in (ROOT / 'overrides/qml').rglob('*.qml'):
            relative = file.relative_to(ROOT).as_posix()
            old = subprocess.check_output(['git', 'show', f'{BASE}:{relative}'], cwd=ROOT, text=True)
            now = file.read_text()
            if relative == 'overrides/qml/kcm_fonts/main.qml':
                # Documented accessibility exception: preserve the original
                # minimum size, allow this pill to grow with the chosen font.
                for adaptive, original in (
                    ('implicitWidth: Math.max(180, adjustAllContent.implicitWidth + 24)', 'implicitWidth: 180'),
                    ('implicitHeight: Math.max(32, adjustAllContent.implicitHeight + 8)', 'implicitHeight: 32'),
                ):
                    self.assertEqual(now.count(adaptive), 1)
                    now = now.replace(adaptive, original)
                # Native AbstractButton replaces the MouseArea. Its zero
                # padding and full-size background keep the original pill;
                # nesting/indentation and the removed MouseArea fill differ.
                self.assertEqual(now.count('                        padding: 0'), 1)
                now = now.replace('                        padding: 0\n', '')
                now = now.replace('onClicked: kcm.adjustAllFonts()',
                                  'anchors.fill: parent\n onClicked: kcm.adjustAllFonts()')
                old = '\n'.join(line.strip() for line in old.splitlines())
                now = '\n'.join(line.strip() for line in now.splitlines())
            with self.subTest(file=relative):
                self.assertEqual([line for line in old.splitlines() if geometry.match(line)],
                                 [line for line in now.splitlines() if geometry.match(line)])

    def test_no_fixed_surface_or_accent_colors(self):
        # ColorblindnessCorrection contains actual color samples, not UI roles.
        for file in (ROOT / 'overrides/qml').rglob('*.qml'):
            if file.name == 'ColorblindnessCorrection.qml':
                continue
            with self.subTest(file=str(file)):
                self.assertIsNone(re.search(r'"#[\da-fA-F]{6}"', file.read_text()))

    def test_launcher_does_not_enable_legacy_interposition(self):
        launcher = (ROOT / 'bin/ro-systemsettings').read_text()
        self.assertNotIn('export LD_PRELOAD', launcher)
        self.assertIn('exec /usr/bin/systemsettings', launcher)


if __name__ == '__main__':
    unittest.main()
