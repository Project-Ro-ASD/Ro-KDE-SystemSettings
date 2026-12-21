# Verification

On the host, without installing anything:

```sh
python3 scripts/validate.py
python3 tests/test-contract.py   # workflows, versions, architecture guard, patch size
python3 tests/check-kcm-i18n.py  # every string of the Ro pages has Turkish
bash tests/check-workflows.sh    # downloads pinned actionlint
```

Everything else runs in a disposable Fedora 44 x86_64 container with a
writable copy of the repository (Git metadata required):

```sh
bash tests/prepare-fedora44.sh                       # tools, all languages
RO_FAST_BUILD=1 bash tests/build-plasma-systemsettings.sh .work/hook-rpms
dnf install -y .work/hook-rpms/plasma-systemsettings-*.x86_64.rpm
dnf builddep -y packaging/fedora/ro-kde-systemsettings.spec
python3 tests/test-button-label.py                    # Ro Button/ToolButton (Qt Quick Test)
python3 tests/test-form-entry.py                      # Ro FormGroup/FormEntry/RadioButton (Qt Quick Test, KF 6.33)
bash tests/test-build-rpm.sh                         # RPM + SRPM, payload smoke
bash tests/test-bundle.sh                            # rpmlint, manifest/checksum +/- tests
bash tests/fetch-previous-rpm.sh
bash tests/run-fedora44.sh "" .work/previous.rpm     # install, upgrade from 0.1.0, remove
dnf install -y plasma-discover release-rpms/ro-kde-systemsettings-*.x86_64.rpm
bash tests/test-skin-runtime.sh .work/skin-screens   # Ro screens gate
```

`test-skin-runtime.sh` opens every Ro screen on a private X server
(`review-skin-screens.sh`), requires zero QML errors and every manifest group
active, and runs `check-skin-i18n.py` (every translatable string has Turkish).
Screenshots and logs stay in the output directory for review;
`REVIEW_MODES="1 0"` also captures the stock screens for comparison.

Containers lack PipeWire, PowerDevil and input devices, so Sound, Power and
Mouse show their "service unavailable" states there. Check them, and kscreen
on Wayland, in a real Plasma session before a release.
