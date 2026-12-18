#!/usr/bin/env bash
set -euo pipefail

# Verify hardware receipts under evidence/receipts/:
# 1. Strict SHA256SUMS bijection (every file in every receipt dir listed & verified)
# 2. Immutability of gx10-0.80.0/ data files against origin/main (except README.md, SHA256SUMS)
# 3. Strict pinned version anchor: ^apr=apr 0\.80\.0 
# 4. Structured receipt verdict schema for *-real/ receipt markdown files
# Zero-Python, self-testing, anti-vacuous.

PIN_VERSION="0.80.0"
PIN_ANCHOR_RE="^apr=apr 0\\.80\\.0 "

safe_cleanup() {
    local dir="$1"
    case "$dir" in
        */q4be-rcpt.*)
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

verify_manifest_bijection() {
    local dir="$1"
    local manifest="$2"
    local expected_hash=""
    local rel_file=""
    local actual_hash=""
    local count=0
    local listed_tmp=""
    local actual_tmp=""
    local extra=""

    listed_tmp="$(mktemp "${TMPDIR:-/tmp}/q4be-rcpt-list.XXXXXX")"
    actual_tmp="$(mktemp "${TMPDIR:-/tmp}/q4be-rcpt-act.XXXXXX")"

    while read -r expected_hash rel_file; do
        [ -z "$expected_hash" ] && continue
        case "$rel_file" in
            *..* | /*)
                printf 'FAIL: unsafe path in %s: %s\n' "$manifest" "$rel_file" >&2
                rm -f -- "$listed_tmp" "$actual_tmp"
                return 1
                ;;
        esac
        if [ ! -f "$dir/$rel_file" ]; then
            printf 'FAIL: missing receipt file %s/%s\n' "$dir" "$rel_file" >&2
            rm -f -- "$listed_tmp" "$actual_tmp"
            return 1
        fi
        actual_hash="$(sha256sum "$dir/$rel_file" | awk '{print $1}')"
        if [ "$actual_hash" != "$expected_hash" ]; then
            printf 'FAIL: sha256 mismatch for %s/%s\n' "$dir" "$rel_file" >&2
            rm -f -- "$listed_tmp" "$actual_tmp"
            return 1
        fi
        printf '%s\n' "$rel_file" >> "$listed_tmp"
        count=$((count + 1))
    done < "$manifest"

    if [ "$count" -eq 0 ]; then
        printf 'FAIL: empty SHA256SUMS manifest: %s\n' "$manifest" >&2
        rm -f -- "$listed_tmp" "$actual_tmp"
        return 1
    fi

    (
        cd "$dir"
        find . -type f ! -name 'SHA256SUMS' | sed 's|^\./||' | sort
    ) > "$actual_tmp"
    sort -u "$listed_tmp" -o "$listed_tmp"

    extra="$(comm -23 "$actual_tmp" "$listed_tmp")"
    rm -f -- "$listed_tmp" "$actual_tmp"

    if [ -n "$extra" ]; then
        printf 'FAIL: bijection violation — unlisted file(s) in %s:\n%s\n' "$dir" "$extra" >&2
        return 1
    fi
}

verify_version_anchor() {
    local dir="$1"
    local matched=0

    if [ -f "$dir/host-and-shards.txt" ] && grep -Eq "$PIN_ANCHOR_RE" "$dir/host-and-shards.txt"; then
        matched=1
    fi
    if [ -f "$dir/README.md" ] && grep -Eq "$PIN_ANCHOR_RE" "$dir/README.md"; then
        matched=1
    fi
    if [ "$matched" -ne 1 ]; then
        printf 'FAIL: receipt bundle %s missing strict version anchor matching /%s/\n' "$dir" "$PIN_ANCHOR_RE" >&2
        return 1
    fi
}

verify_verdict_schema_file() {
    local file="$1"
    local verdict=""
    local exit_code=""
    local device=""
    local bin_sha=""
    local issue_url=""

    verdict="$(awk '/^verdict:[[:space:]]*/ {sub(/^verdict:[[:space:]]*/, ""); print; exit}' "$file")"
    exit_code="$(awk '/^exit_code:[[:space:]]*/ {sub(/^exit_code:[[:space:]]*/, ""); print; exit}' "$file")"
    device="$(awk '/^device:[[:space:]]*/ {sub(/^device:[[:space:]]*/, ""); print; exit}' "$file")"
    bin_sha="$(awk '/^apr_bin_sha256:[[:space:]]*/ {sub(/^apr_bin_sha256:[[:space:]]*/, ""); print; exit}' "$file")"
    issue_url="$(awk '/^issue_url:[[:space:]]*/ {sub(/^issue_url:[[:space:]]*/, ""); print; exit}' "$file")"

    case "$verdict" in
        PASS|NOT_RUN|FAIL) ;;
        *)
            printf 'FAIL: %s missing valid verdict (PASS|NOT_RUN|FAIL), got: "%s"\n' "$file" "$verdict" >&2
            return 1
            ;;
    esac

    if ! printf '%s' "$exit_code" | grep -Eq '^-?[0-9]+$'; then
        printf 'FAIL: %s missing integer exit_code, got: "%s"\n' "$file" "$exit_code" >&2
        return 1
    fi

    if [ -z "$device" ]; then
        printf 'FAIL: %s missing non-empty device field\n' "$file" >&2
        return 1
    fi

    if ! printf '%s' "$bin_sha" | grep -Eq '^[0-9a-f]{64}$'; then
        printf 'FAIL: %s missing 64-hex apr_bin_sha256, got: "%s"\n' "$file" "$bin_sha" >&2
        return 1
    fi

    if [ "$verdict" = "NOT_RUN" ] || [ "$verdict" = "FAIL" ]; then
        if ! printf '%s' "$issue_url" | grep -Eq '^https://github\.com/'; then
            printf 'FAIL: %s has verdict=%s without https://github.com/ issue_url\n' "$file" "$verdict" >&2
            return 1
        fi
    fi
}

verify_verdict_schema_dir() {
    local dir="$1"
    local base=""
    local md=""
    local fail=0

    base="$(basename "$dir")"
    case "$base" in
        *-real)
            while IFS= read -r md; do
                [ "$(basename "$md")" = "README.md" ] && continue
                if ! verify_verdict_schema_file "$md"; then
                    fail=1
                fi
            done < <(find "$dir" -type f -name '*.md' | sort)
            ;;
    esac
    return "$fail"
}

verify_legacy_immutability() {
    local repo_root="$1"
    local base_ref="$2"
    local legacy_prefix="evidence/receipts/gx10-0.80.0"
    local rel=""
    local base_hash=""
    local cur_hash=""
    local fail=0

    if ! git -C "$repo_root" rev-parse --verify "${base_ref}^{commit}" >/dev/null 2>&1; then
        return 0
    fi

    while IFS= read -r rel; do
        [ -z "$rel" ] && continue
        case "$rel" in
            "${legacy_prefix}/README.md"|"${legacy_prefix}/SHA256SUMS")
                continue
                ;;
        esac
        if [ ! -f "$repo_root/$rel" ]; then
            printf 'FAIL: immutable legacy receipt deleted: %s\n' "$rel" >&2
            fail=1
            continue
        fi
        base_hash="$(git -C "$repo_root" show "${base_ref}:${rel}" | sha256sum | awk '{print $1}')"
        cur_hash="$(sha256sum "$repo_root/$rel" | awk '{print $1}')"
        if [ "$base_hash" != "$cur_hash" ]; then
            printf 'FAIL: immutable legacy receipt modified vs %s: %s\n' "$base_ref" "$rel" >&2
            fail=1
        fi
    done < <(git -C "$repo_root" ls-tree -r --name-only "$base_ref" -- "$legacy_prefix")

    return "$fail"
}

check_receipts() {
    local root="$1"
    local repo_root="${2:-.}"
    local base_ref="${3:-origin/main}"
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
        if ! verify_manifest_bijection "$dir" "$manifest"; then
            fail=1
        fi
        if [ ! -f "$dir/README.md" ]; then
            printf 'FAIL: missing provenance README.md in %s\n' "$dir" >&2
            fail=1
        elif ! grep -Fq "$PIN_VERSION" "$dir/README.md"; then
            printf 'FAIL: receipt README.md in %s does not record apr %s\n' "$dir" "$PIN_VERSION" >&2
            fail=1
        fi
        if ! verify_version_anchor "$dir"; then
            fail=1
        fi
        if ! verify_verdict_schema_dir "$dir"; then
            fail=1
        fi
    done < <(find "$root" -type f -name 'SHA256SUMS' | sort)

    if [ "$dirs" -eq 0 ]; then
        printf 'FAIL: anti-vacuity — zero SHA256SUMS receipt manifests found in %s\n' "$root" >&2
        return 1
    fi

    if [ -n "$base_ref" ] && [ -d "$repo_root/.git" ]; then
        if ! verify_legacy_immutability "$repo_root" "$base_ref"; then
            fail=1
        fi
    fi

    if [ "$fail" -ne 0 ]; then
        return 1
    fi
    printf 'PASS: verified %d hardware receipt bundle(s) in %s\n' "$dirs" "$root"
}

write_bundle_sums() {
    local dir="$1"
    (
        cd "$dir"
        find . -type f ! -name 'SHA256SUMS' | sed 's|^\./||' | sort | while IFS= read -r f; do
            sha256sum "$f"
        done
    ) > "$dir/SHA256SUMS"
}

run_self_test() {
    local tmpdir=""
    local rc=0
    local good_sha="7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1"

    tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/q4be-rcpt.XXXXXX")"

    # 1. Anti-vacuity: empty receipts dir rejected
    mkdir -p "$tmpdir/empty"
    if check_receipts "$tmpdir/empty" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: empty receipts dir was not rejected\n' >&2
        rc=1
    fi

    # 2. Tampered file rejected
    mkdir -p "$tmpdir/tampered/r1"
    printf 'apr=apr %s (0c936fc7e)\n' "$PIN_VERSION" > "$tmpdir/tampered/r1/README.md"
    printf 'original\n' > "$tmpdir/tampered/r1/data.tsv"
    write_bundle_sums "$tmpdir/tampered/r1"
    printf 'tampered\n' > "$tmpdir/tampered/r1/data.tsv"
    if check_receipts "$tmpdir/tampered" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: tampered receipt was not rejected\n' >&2
        rc=1
    fi

    # 3. Bijection: unlisted file in receipt dir rejected
    mkdir -p "$tmpdir/unlisted/r1"
    printf 'apr=apr %s (0c936fc7e)\n' "$PIN_VERSION" > "$tmpdir/unlisted/r1/README.md"
    printf 'ok\n' > "$tmpdir/unlisted/r1/data.tsv"
    write_bundle_sums "$tmpdir/unlisted/r1"
    printf 'sneaky\n' > "$tmpdir/unlisted/r1/extra.txt"
    if check_receipts "$tmpdir/unlisted" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: unlisted file in receipt dir was not rejected\n' >&2
        rc=1
    fi

    # 4. Strict version anchor: loose 0.80.0 without ^apr=apr 0.80.0  rejected
    mkdir -p "$tmpdir/loosever/r1"
    printf 'Mentions %s loosely\n' "$PIN_VERSION" > "$tmpdir/loosever/r1/README.md"
    write_bundle_sums "$tmpdir/loosever/r1"
    if check_receipts "$tmpdir/loosever" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: loose version string without strict anchor was not rejected\n' >&2
        rc=1
    fi

    # 5. Verdict schema: NOT_RUN without issue_url rejected; missing apr_bin_sha256 rejected
    mkdir -p "$tmpdir/badschema/gx10-0.80.0-real"
    printf 'apr=apr %s (0c936fc7e)\n' "$PIN_VERSION" > "$tmpdir/badschema/gx10-0.80.0-real/README.md"
    printf 'verdict: NOT_RUN\nexit_code: 8\ndevice: cuda\napr_bin_sha256: %s\n' "$good_sha" \
        > "$tmpdir/badschema/gx10-0.80.0-real/probe.md"
    write_bundle_sums "$tmpdir/badschema/gx10-0.80.0-real"
    if check_receipts "$tmpdir/badschema" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: NOT_RUN receipt without issue_url was not rejected\n' >&2
        rc=1
    fi

    # 6. Immutability: edit + rehash of gx10-0.80.0/ data file vs origin/main rejected
    mkdir -p "$tmpdir/immut/evidence/receipts/gx10-0.80.0"
    (
        cd "$tmpdir/immut"
        git init -q -b main
        git config user.email "test@paiml.com"
        git config user.name "Test"
        printf 'apr=apr %s (0c936fc7e)\n' "$PIN_VERSION" > evidence/receipts/gx10-0.80.0/README.md
        printf 'host=gx10-a5b5\napr=apr %s (0c936fc7e)\n' "$PIN_VERSION" > evidence/receipts/gx10-0.80.0/host-and-shards.txt
        write_bundle_sums "$tmpdir/immut/evidence/receipts/gx10-0.80.0"
        git add .
        git commit --no-verify -q -m "base"
        git update-ref refs/remotes/origin/main HEAD
        printf 'host=gx10-a5b5\napr=apr %s (0c936fc7e)\nedited\n' "$PIN_VERSION" > evidence/receipts/gx10-0.80.0/host-and-shards.txt
        write_bundle_sums "$tmpdir/immut/evidence/receipts/gx10-0.80.0"
    )
    if check_receipts "$tmpdir/immut/evidence/receipts" "$tmpdir/immut" "origin/main" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: edited+rehashed legacy receipt was not rejected\n' >&2
        rc=1
    fi

    # 7. Valid bundle with PASS and NOT_RUN+issue_url receipts accepted
    mkdir -p "$tmpdir/good/gx10-0.80.0-real"
    printf 'apr=apr %s (0c936fc7e)\n' "$PIN_VERSION" > "$tmpdir/good/gx10-0.80.0-real/README.md"
    printf 'verdict: PASS\nexit_code: 0\ndevice: cpu\napr_bin_sha256: %s\n' "$good_sha" \
        > "$tmpdir/good/gx10-0.80.0-real/cpu-run.md"
    printf 'verdict: NOT_RUN\nexit_code: 8\ndevice: cuda\napr_bin_sha256: %s\nissue_url: https://github.com/paiml/aprender/issues/8079\n' "$good_sha" \
        > "$tmpdir/good/gx10-0.80.0-real/cuda-run.md"
    write_bundle_sums "$tmpdir/good/gx10-0.80.0-real"
    if ! check_receipts "$tmpdir/good" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: valid receipt bundle was rejected\n' >&2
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
            check_receipts "evidence/receipts" "." "origin/main"
            ;;
        *)
            printf 'Unknown option: %s\n' "$1" >&2
            return 2
            ;;
    esac
}

main "$@"
