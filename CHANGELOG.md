# Changelog

All notable changes to this project. Versions follow CalVer `YYYY.M.N`
(earlier releases used SemVer `v1.0.x`).

## Unreleased

### Changed
- Versioning switched to CalVer `YYYY.M.N`; the release tag is the only version
  number (no more `__version__` to bump), published by creating a GitHub release.
- Python dependencies managed with uv (`pyproject.toml` + `uv.lock`); the image
  installs the locked versions with hash checking.
- Python 3.15 everywhere (image, CI, `requires-python`).
- `docker-compose.yml` renamed to `compose.yaml`.

### Added
- Release images get SBOM and build-provenance attestations.
- CI: multi-arch image build and gitleaks secret scan on every change.
- Dependabot patch/minor updates merge automatically once CI is green.
- Release button (Actions → Release) cuts the next CalVer version.
- OpenSSF Scorecard, monthly GHCR cleanup (dry run), `SECURITY.md`.
- Background and design notes moved from `CLAUDE.md` to `docs/background.md`.

## 1.0.1 — 2026-11-06
### Changed
- Python 3.14, current dependencies and GitHub Actions; Dependabot.

## 1.0.0 — 2026-10-20
### Added
- First release: vCenter broadcast storm / loop detector with Telegram and Slack alerts.
