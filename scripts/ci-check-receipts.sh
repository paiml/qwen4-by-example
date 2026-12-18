#!/usr/bin/env bash
set -euo pipefail

# Verify hardware receipts under evidence/receipts/ have valid SHA256SUMS manifests
# and record the pinned apr version. Zero-Python, self-testing, anti-vacuous.

PIN_VERSION="0.80.0"

safe_cleanup() {
    local dir="$1"
    case "$dir" in
        /tmp/*)
            rm -rf -- "${dir:?}"
            ;;
        *)
            printf 'REFUSED unsafe cleanup path: %s\n' "$dir" >&2
            return 1
            ;;
    esac
}

verify_manifest_hashes() {
    local dir="$1"
    local manifest="$2"
    local expected_hash=""
    local rel_file=""
    local actual_hash=""
    local count=0

    while read -r expected_hash rel_file; do
        [ -z "$expected_hash" ] && continue
        case "$rel_file" in
            *..* | /*)
                printf 'FAIL: unsafe path in %s: %s\n' "$manifest" "$rel_file" >&2
                return 1
                ;;
        esac
        if [ ! -f "$dir/$rel_file" ]; then
            printf 'FAIL: missing receipt file %s/%s\n' "$dir" "$rel_file" >&2
            return 1
        fi
        actual_hash="$(sha256sum "$dir/$rel_file" | awk '{print $1}')"
        if [ "$actual_hash" != "$expected_hash" ]; then
            printf 'FAIL: sha256 mismatch for %s/%s\n' "$dir" "$rel_file" >&2
            return 1
        fi
        count=$((count + 1))
    done < "$manifest"

    if [ "$count" -eq 0 ]; then
        printf 'FAIL: empty SHA256SUMS manifest: %s\n' "$manifest" >&2
        return 1
    fi
}

check_receipts() {
    local root="$1"
    local dirs=0
    local fail=0
    local manifest=""
    local dir=""

    if [ ! -d "$root" ]; then
        printf 'FAIL: receipts directory not found: %s\n' "$root" >&2
        return 1
    fi

    while IFS= read -r manifest; do
        dirs=$((dirs + 1))
        dir="$(dirname "$manifest")"
        if ! verify_manifest_hashes "$dir" "$manifest"; then
            fail=1
        fi
        if [ ! -f "$dir/README.md" ]; then
            printf 'FAIL: missing provenance README.md in %s\n' "$dir" >&2
            fail=1
        elif ! grep -Fq "$PIN_VERSION" "$dir/README.md"; then
            printf 'FAIL: receipt README.md in %s does not record apr %s\n' "$dir" "$PIN_VERSION" >&2
            fail=1
        fi
    done < <(find "$root" -type f -name 'SHA256SUMS' | sort)

    if [ "$dirs" -eq 0 ]; then
        printf 'FAIL: anti-vacuity — zero SHA256SUMS receipt manifests found in %s\n' "$root" >&2
        return 1
    fi
    if [ "$fail" -ne 0 ]; then
        return 1
    fi
    printf 'PASS: verified %d hardware receipt bundle(s) in %s\n' "$dirs" "$root"
}

run_self_test() {
    local tmpdir
    local rc=0
    local digest=""
    tmpdir="$(mktemp -d /tmp/q4be-rcpt.XXXXXX)"

    mkdir -p "$tmpdir/empty"
    if check_receipts "$tmpdir/empty" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: empty receipts dir was not rejected\n' >&2
        rc=1
    fi

    mkdir -p "$tmpdir/tampered/r1"
    printf 'apr %s\n' "$PIN_VERSION" >"$tmpdir/tampered/r1/README.md"
    printf 'original\n' >"$tmpdir/tampered/r1/data.tsv"
    digest="$(sha256sum "$tmpdir/tampered/r1/data.tsv" | awk '{print $1}')"
    printf '%s  data.tsv\n' "$digest" >"$tmpdir/tampered/r1/SHA256SUMS"
    printf 'tampered\n' >"$tmpdir/tampered/r1/data.tsv"
    if check_receipts "$tmpdir/tampered" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: tampered receipt was not rejected\n' >&2
        rc=1
    fi

    mkdir -p "$tmpdir/good/r1"
    printf 'Provenance: apr %s\n' "$PIN_VERSION" >"$tmpdir/good/r1/README.md"
    printf 'ok\n' >"$tmpdir/good/r1/data.tsv"
    digest="$(sha256sum "$tmpdir/good/r1/data.tsv" | awk '{print $1}')"
    printf '%s  data.tsv\n' "$digest" >"$tmpdir/good/r1/SHA256SUMS"
    if ! check_receipts "$tmpdir/good" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: valid receipt was rejected\n' >&2
        rc=1
    fi

    safe_cleanup "$tmpdir"
    if [ "$rc" -ne 0 ]; then
        return "$rc"
    fi
    printf 'SELF-TEST PASS: ci-check-receipts.sh\n'
}

main() {
    case "${1:-}" in
        --self-test)
            run_self_test
            ;;
        -h|--help)
            printf 'Usage: %s [--self-test]\n' "$0"
            ;;
        "")
            check_receipts "evidence/receipts"
            ;;
        *)
            printf 'Unknown option: %s\n' "$1" >&2
            return 2
            ;;
    esac
}

main "$@"
