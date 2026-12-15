# Fedora 44 packaging and V2 producer

The spec builds `ro-kde-systemsettings-VERSION-1.roasd1.fc44.x86_64.rpm` and
its `.src.rpm`. The payload is exactly:

- `/usr/lib64/qt6/plugins/plasma/kcms/systemsettings/kcm_ro_settings.so`
- `/usr/share/systemsettings/categories/settings-ro.desktop`
- `/usr/share/applications/kcm_ro_settings.desktop`
- `/usr/share/locale/tr/LC_MESSAGES/kcm_ro_settings.mo`
- license and documentation files

No Fedora file is replaced; there are no Obsoletes, Conflicts or Provides.
Upgrading from 0.1.0 removes the old launcher, menu entry and private override
directories automatically, because 0.2.0 no longer owns them.

`release.yml` builds and tests on `workflow_dispatch` without publishing (a
dispatch-only job verifies real attestations for the dry-run bundle). An exact
`vVERSION` tag on the default branch publishes: it refuses an existing release,
creates a draft, writes `component-artifact-manifest-v1.json` and `SHA256SUMS`
for exactly the binary RPM and SRPM, attests all four assets, verifies them
against this repository/workflow/commit, uploads and publishes an immutable
release.

The published `v0.1.0` is mutable and must not be rewritten; the upgrade test
pins its RPM by SHA256.
