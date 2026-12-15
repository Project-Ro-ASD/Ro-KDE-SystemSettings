# Fedora 44 packaging

Two Ro-Repo V2 components come from this repository:

| Component (Ro-Infrastructure) | Spec | Tag | Workflow |
| --- | --- | --- | --- |
| `ro-kde-systemsettings` | `ro-kde-systemsettings.spec` | `vVERSION` | `release.yml` |
| `ro-plasma-systemsettings` | `plasma-systemsettings/` (Fedora spec + Ro hook) | `plasma-systemsettings-v<Version>-<Release>` | `release-plasma-systemsettings.yml` |

`ro-kde-systemsettings` requires `ro-systemsettings-skin-hook >= 1`, which only
the rebuild provides; release the rebuild first. Its payload: the Ro page KCM
and category, `/usr/share/ro-kde-systemsettings/skin/` (Ro screens, manifest,
merged Turkish catalogs, categories, style sheet) and licenses. It replaces no
Fedora file; upgrading from 0.1.0 removes the old launcher and overrides.

Both workflows build and test in a fedora:44 container, refuse to reuse an
existing release, attest every asset, verify the attestations and publish.
See `plasma-systemsettings/README.md` and `tests/README.md`.
