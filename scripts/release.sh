#!/usr/bin/env bash
# Copyright (c) Microsoft Corporation.
# Licensed under the MIT License.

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
    [[ -f VERSION ]] || error "VERSION is missing"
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
    command -v sort >/dev/null 2>&1 || error "GNU sort was not found on PATH"
    if [[ "$requested" == "$current" ]]; then
        error "version $requested must be greater than VERSION $current"
    elif ! printf '%s\n%s\n' "$current" "$requested" | sort -V -C; then
        error "version $requested must be greater than VERSION $current"
    fi

    command -v git-cliff >/dev/null 2>&1 ||
        error "git-cliff was not found on PATH"
    if ! git-cliff --config cliff.toml --unreleased \
        --tag "v${requested}" --prepend CHANGELOG.md; then
        error "git-cliff failed to generate the changelog draft"
    fi
    printf '%s\n' "$requested" > VERSION ||
        error "could not update VERSION"
    printf 'Prepared changelog draft for v%s.\n' "$requested"
}

release() {
    local version
    local changelog_version
    local tag
    local existing

    version="$(read_version)"
    [[ -f CHANGELOG.md ]] || error "CHANGELOG.md is missing"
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
    validate_version "$changelog_version"
    [[ "$changelog_version" == "$version" ]] ||
        error "VERSION $version does not match top CHANGELOG.md release $changelog_version"

    tag="v${version}"
    command -v git >/dev/null 2>&1 || error "git was not found on PATH"
    existing="$(git tag --list "$tag")" ||
        error "could not inspect the local tag $tag"
    if [[ -n "$existing" ]]; then
        printf 'Tag %s already exists; nothing to release.\n' "$tag"
        return
    fi
    if ! git tag --annotate "$tag" --message "$tag" HEAD; then
        error "failed to create annotated tag $tag on HEAD"
    fi
    printf 'Created annotated tag %s on HEAD.\n' "$tag"
}

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)" ||
    error "could not locate the repository"
cd "$repo" || error "could not enter the repository"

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
