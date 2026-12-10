#!/usr/bin/env bash
# Copyright (c) Microsoft Corporation.
# Licensed under the MIT License.

# Release tasks shared with CI: draft a changelog for the requested version, or
# create its local annotated tag. Workflows own branches, pushes, and publishing.
# See .github/RELEASING.md for the release process.

set -euo pipefail

usage() {
    printf 'Usage: %s changelog [--] VERSION | release\n' "${0##*/}" >&2
    exit 2
}

error() {
    printf 'error: %s\n' "$*" >&2
    exit 1
}

validate_version() {
    local value="$1"
    [[ "$value" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] ||
        error "invalid stable version '$value'; use MAJOR.MINOR.PATCH without 'v'"
}

read_version() {
    local value
    value="$(cat VERSION)" || error "could not read VERSION"
    value="${value#"${value%%[![:space:]]*}"}"
    value="${value%"${value##*[![:space:]]}"}"
    validate_version "$value"
    printf '%s\n' "$value"
}

changelog() {
    local requested="$1"
    local current

    validate_version "$requested"
    current="$(read_version)"

    # Version-sort compares numeric components; --unique also rejects equality.
    printf '%s\n%s\n' "$current" "$requested" | sort -V -C -u ||
        error "version $requested must be greater than VERSION $current"

    # git-cliff owns the dated section and preserves earlier releases.
    # Update VERSION only after the draft has been generated successfully.
    git-cliff --config cliff.toml --unreleased \
        --tag "v${requested}" --prepend CHANGELOG.md
    printf '%s\n' "$requested" > VERSION
    printf 'Prepared changelog draft for v%s.\n' "$requested"
}

release() {
    local version
    local changelog_version
    local tag
    local existing

    version="$(read_version)"
    # Ignore an optional Unreleased section; the first numeric heading is the release.
    changelog_version="$(
        awk '
            /^##[[:space:]]+\[[0-9]+\.[0-9]+\.[0-9]+\]/ {
                version = $0
                sub(/^##[[:space:]]+\[/, "", version)
                sub(/\].*$/, "", version)
                print version
                exit
            }
        ' CHANGELOG.md
    )" || error "could not read CHANGELOG.md"
    [[ -n "$changelog_version" ]] ||
        error "CHANGELOG.md has no numeric release heading"
    [[ "$changelog_version" == "$version" ]] ||
        error "VERSION $version does not match top CHANGELOG.md release $changelog_version"

    tag="v${version}"
    # Existing tags make reruns a no-op. Publishing is a separate workflow step.
    existing="$(git tag --list "$tag")"
    if [[ -n "$existing" ]]; then
        printf 'Tag %s already exists; nothing to release.\n' "$tag"
        return
    fi
    git tag --annotate "$tag" --message "$tag" HEAD
    printf 'Created annotated tag %s on HEAD.\n' "$tag"
}

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$repo"

[[ $# -ge 1 ]] || usage
case "$1" in
    changelog)
        shift
        if [[ "${1:-}" == "--" ]]; then
            shift
        fi
        [[ $# -eq 1 ]] || usage
        changelog "$1"
        ;;
    release)
        [[ $# -eq 1 ]] || usage
        release
        ;;
    *)
        usage
        ;;
esac
