# Fedora 44 verification

On the host, without installing anything:

```sh
python3 scripts/validate.py
python3 tests/test-contract.py   # requires PyYAML; includes the architecture guard
bash tests/check-workflows.sh    # downloads pinned actionlint
```

Builds and every RPM transaction run in a disposable Fedora 44 x86_64
container with a writable copy of the repository (Git metadata required; new
files must be tracked for the source archive):

```sh
dnf builddep -y packaging/fedora/ro-kde-systemsettings.spec
bash tests/test-build-rpm.sh       # RPM + SRPM, payload smoke
bash tests/test-bundle.sh          # rpmlint, manifest/checksum +/- tests
bash tests/fetch-previous-rpm.sh   # pinned published 0.1.0 RPM
bash tests/run-fedora44.sh "" .work/previous.rpm
```

`run-fedora44.sh` checks file conflicts against every installed package,
installs the candidate, verifies linking and that `kcmshell6 --list` sees
`kcm_ro_settings`, loads the page offscreen through `kcmshell6` for 12 seconds
rejecting QML/plugin errors, removes it, then performs a real DNF upgrade from
0.1.0 and checks that every old launcher/override path is gone and Fedora's
System Settings is intact (`rpm -V plasma-systemsettings`).

Offscreen runs cannot prove visual correctness; check the page in a real
Plasma session before release.
