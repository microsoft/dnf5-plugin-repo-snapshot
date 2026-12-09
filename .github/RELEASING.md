# How to: cut a release

Releases are prepared and published through GitHub Actions.

## TL;DR

1. Trigger [**Prepare release**][prepare-release-run] on `main`, supplying the
   next stable version without `v` (for example, `0.2.0`).
2. Open the release PR from the workflow summary.
3. Curate the generated changelog into user-facing notes and record the actual
   patched-SDK CMake/CTest evidence in the PR, then merge to `main`.
4. [**Release**][release-run] creates the matching annotated tag and publishes
   the source archive and curated notes.

## Versioning and changelog

The root [VERSION](../VERSION) is the release version source of truth. Release
tags use `vMAJOR.MINOR.PATCH`.

[CHANGELOG.md](../CHANGELOG.md) follows Keep a Changelog. The prepare workflow
uses `scripts/release.sh changelog VERSION`, git-cliff, and [cliff.toml](../cliff.toml)
to draft the dated release section from Conventional Commits. The draft is
reviewed and curated in the release PR before merge.

## Workflow responsibilities

- [prepare-release.yml](workflows/prepare-release.yml) accepts the explicit
  version, generates the draft, updates `VERSION`, and creates a
  `release/vX.Y.Z` branch containing only `VERSION` and `CHANGELOG.md`.
  It does not open the PR.
- [release.yml](workflows/release.yml) runs after a `CHANGELOG.md` change on
  `main`. `scripts/release.sh release` validates `VERSION` against the top
  release heading and creates the local annotated tag. The workflow pushes
  that tag, builds `dnf5-plugin-repo-snapshot-X.Y.Z.tar.gz` from the exact Git
  source commit, and publishes one source-only GitHub Release.

Both workflows use the default `GITHUB_TOKEN`; no personal access token is
needed. Changes to an already-published version are skipped normally.

## If publication fails

Inspect the original failed run, tag, and release. A human must resolve any
tag conflict, leftover unpublished draft, or unexpected command failure before
retrying. Published tags and assets are never moved or replaced; publish a new
version for corrections.

Green formatting checks are not patched-SDK validation. Record actual SDK
build/test evidence in the release PR before merge.

[prepare-release-run]: https://github.com/microsoft/dnf5-plugin-repo-snapshot/actions/workflows/prepare-release.yml
[release-run]: https://github.com/microsoft/dnf5-plugin-repo-snapshot/actions/workflows/release.yml
