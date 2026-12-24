#!/usr/bin/env bash
set -euo pipefail

# Make sure a CI tool is the wanted version, not only present: a restored cache
# can bring back an older binary, and `command -v` cannot see that.
# Usage: ci-cli-pin.sh <program> <crate> <X.Y.Z> | --self-test
# Zero-Python, self-testing.

safe_cleanup() {
    local dir="$1"
    case "$dir" in
        */q4be-pin.*)
            if [ -d "$dir" ]; then
                rm -rf -- "${dir:?}"
            fi
            ;;
        *)
            printf 'REFUSED unsafe cleanup path: %s\n' "$dir" >&2
            return 1
            ;;
    esac
}

# True only when <program> exists and the second word of the first line of its
# `--version` is exactly <version>.
is_wanted() {
    local program="$1"
    local want="$2"
    local out=""
    local have=""

    command -v "$program" >/dev/null 2>&1 || return 1
    out="$("$program" --version 2>/dev/null)" || return 1
    have="$(awk 'NR == 1 {print $2}' <<<"$out")"
    [ "$have" = "$want" ]
}

pin() {
    local program="$1"
    local crate="$2"
    local want="$3"

    if [[ ! "$want" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        printf 'FAIL: the wanted version of %s must be X.Y.Z, got "%s"\n' "$program" "$want" >&2
        return 1
    fi
    if is_wanted "$program" "$want"; then
        printf 'PASS: %s is %s\n' "$program" "$want"
        return 0
    fi
    "${CARGO:-cargo}" install "$crate" --locked --force --version "$want"
    hash -r
    if ! is_wanted "$program" "$want"; then
        printf 'FAIL: %s is still not %s after the install\n' "$program" "$want" >&2
        return 1
    fi
    printf 'PASS: %s installed at %s\n' "$program" "$want"
}

fake_tool() {
    local path="$1"
    local line="$2"
    printf '#!/bin/sh\necho "%s"\n' "$line" >"$path"
    chmod +x "$path"
}

run_self_test() {
    local tmpdir=""
    local rc=0
    local line=""

    tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/q4be-pin.XXXXXX")"

    for line in 'pv 0.80.0 (old)' 'pv 10.82.0 (x)' 'pv 0.82.0-dev (x)' ''; do
        fake_tool "$tmpdir/pv" "$line"
        if is_wanted "$tmpdir/pv" 0.82.0; then
            printf 'SELF-TEST FAIL: "%s" was taken for 0.82.0\n' "$line" >&2
            rc=1
        fi
    done
    if is_wanted "$tmpdir/absent" 0.82.0; then
        printf 'SELF-TEST FAIL: a missing program was accepted\n' >&2
        rc=1
    fi

    # An install that changes nothing must fail; one that brings the version passes.
    fake_tool "$tmpdir/pv" 'pv 0.80.0 (old)'
    if CARGO=true pin "$tmpdir/pv" some-crate 0.82.0 >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: a still-old program passed after the install\n' >&2
        rc=1
    fi
    # The fake cargo records its arguments: an install without --force keeps the old binary.
    cat >"$tmpdir/cargo" <<CARGO
#!/bin/sh
printf '%s\n' "\$*" >"$tmpdir/args"
printf '#!/bin/sh\necho "pv 0.82.0 (new)"\n' >"$tmpdir/pv"
CARGO
    chmod +x "$tmpdir/cargo"
    if ! CARGO="$tmpdir/cargo" pin "$tmpdir/pv" some-crate 0.82.0 >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: a good install was rejected\n' >&2
        rc=1
    fi
    if [ "$(cat "$tmpdir/args" 2>/dev/null)" != 'install some-crate --locked --force --version 0.82.0' ]; then
        printf 'SELF-TEST FAIL: the install did not run with --locked --force --version\n' >&2
        rc=1
    fi
    if ! CARGO=false pin "$tmpdir/pv" some-crate 0.82.0 >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: the right version was installed again\n' >&2
        rc=1
    fi
    if CARGO=true pin "$tmpdir/pv" some-crate "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: an empty wanted version was accepted\n' >&2
        rc=1
    fi

    safe_cleanup "$tmpdir"
    if [ "$rc" -ne 0 ]; then
        return "$rc"
    fi
    printf 'SELF-TEST PASS: ci-cli-pin.sh\n'
}

main() {
    case "${1:-}" in
        --self-test)
            run_self_test
            ;;
        -h | --help)
            printf 'Usage: %s <program> <crate> <version> | --self-test\n' "$0"
            ;;
        *)
            if [ "$#" -ne 3 ]; then
                printf 'Usage: %s <program> <crate> <version> | --self-test\n' "$0" >&2
                return 2
            fi
            pin "$1" "$2" "$3"
            ;;
    esac
}

main "$@"
