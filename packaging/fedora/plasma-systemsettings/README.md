# plasma-systemsettings rebuild (Ro skin hook)

Ro-ASD rebuilds Fedora's `plasma-systemsettings` with one small patch that calls
the Ro skin hook (`hook/roskin.cpp`). Package names stay Fedora's; the release
carries a `.roasdN` tag, e.g. `plasma-systemsettings-6.8.4-1.roasd1.fc44`.
Without `ro-kde-systemsettings` installed the hook does nothing.

- `plasma-systemsettings.spec.fedora`: Fedora's unmodified spec of the baseline
- `baseline.json`: Fedora NEVR, Source0 and SHA256, upstream tag, Qt private API
- `apply-ro-asd-spec.py`: adds only the hook sources, the patch, the `.roasdN`
  release, `Provides: ro-systemsettings-skin-hook = N` and a changelog entry
- `rpmlint.toml`: filters only findings inherited from Fedora's license texts

Build: `tests/build-plasma-systemsettings.sh OUTPUT_DIR` (disposable Fedora 44
container). Release: `.github/workflows/release-plasma-systemsettings.yml`, tag
`plasma-systemsettings-v<Version>-<Release>` (Ro-Infrastructure component
`ro-plasma-systemsettings`, `tag_prefix` `plasma-systemsettings-v`).

## Yeni Fedora sürümüne geçiş

See `docs/SKIN-MAINTENANCE.md`, "Yeni Fedora sürümü".
