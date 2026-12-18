#!/usr/bin/env bash
set -euo pipefail

# Enforce honest, receipt-backed hardware claims across book/src/ and README.md:
# 1. ch18-hardware-receipts.md MUST include measured-summary-table.md via {{#include}}
# 2. README.md MUST record 119.63 GiB MemTotal and cite #8079, #9098, #9099, #9100
# 3. Any mention of 3.10 GiB or 7.11x in book/src or README.md MUST cite #9098
# 4. Reject fabricated live CUDA tok/s throughput claims
# Zero-Python, self-testing, anti-vacuous.

safe_cleanup() {
    local dir="$1"
    case "$dir" in
        */q4be-clm.*)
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

check_claims() {
    local repo="$1"
    local ch18="$repo/book/src/appendix/ch18-hardware-receipts.md"
    local readme="$repo/README.md"
    local fail=0
    local checked=0
    local f=""
    local issue=""

    if [ ! -f "$ch18" ]; then
        printf 'FAIL: missing %s\n' "$ch18" >&2
        return 1
    fi
    if [ ! -f "$readme" ]; then
        printf 'FAIL: missing %s\n' "$readme" >&2
        return 1
    fi

    if ! grep -Fq 'evidence/receipts/gx10-0.80.0-real/measured-summary-table.md' "$ch18"; then
        printf 'FAIL: %s does not {{#include}} measured-summary-table.md\n' "$ch18" >&2
        fail=1
    fi

    if ! grep -Fq '119.63 GiB' "$readme"; then
        printf 'FAIL: %s does not record usable 119.63 GiB MemTotal\n' "$readme" >&2
        fail=1
    fi

    for issue in '#8079' '#9098' '#9099' '#9100'; do
        if ! grep -Fq "$issue" "$readme"; then
            printf 'FAIL: %s missing tracked aprender issue %s\n' "$readme" "$issue" >&2
            fail=1
        fi
    done

    while IFS= read -r f; do
        checked=$((checked + 1))
        if grep -Eq '3\.10 GiB|7\.11x' "$f"; then
            if ! grep -Fq '9098' "$f"; then
                printf 'FAIL: %s cites 3.10 GiB / 7.11x without #9098 defect attribution\n' "$f" >&2
                fail=1
            fi
        fi
        if grep -Eiq 'CUDA.*[0-9]+(\.[0-9]+)?[[:space:]]+tok/s' "$f"; then
            printf 'FAIL: %s contains prohibited live CUDA tok/s throughput claim\n' "$f" >&2
            fail=1
        fi
    done < <(
        {
            printf '%s\n' "$readme"
            find "$repo/book/src" -type f -name '*.md'
        } | sort -u
    )

    if [ "$checked" -eq 0 ]; then
        printf 'FAIL: anti-vacuity — zero markdown files checked in %s\n' "$repo" >&2
        return 1
    fi
    if [ "$fail" -ne 0 ]; then
        return 1
    fi
    printf 'PASS: verified receipt-backed claims across %d markdown file(s) in %s\n' "$checked" "$repo"
}

run_self_test() {
    local tmpdir=""
    local rc=0

    tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/q4be-clm.XXXXXX")"

    # 1. Missing ch18 include rejected
    mkdir -p "$tmpdir/noinc/book/src/appendix"
    printf '119.63 GiB #8079 #9098 #9099 #9100\n' > "$tmpdir/noinc/README.md"
    printf '# Appendix\nHand typed table\n' > "$tmpdir/noinc/book/src/appendix/ch18-hardware-receipts.md"
    if check_claims "$tmpdir/noinc" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: ch18 without measured-summary-table.md include was not rejected\n' >&2
        rc=1
    fi

    # 2. Unlinked 7.11x claim rejected
    mkdir -p "$tmpdir/badquant/book/src/appendix"
    printf '119.63 GiB #8079 #9098 #9099 #9100\n' > "$tmpdir/badquant/README.md"
    printf '{{#include ../../../evidence/receipts/gx10-0.80.0-real/measured-summary-table.md:gx10_measured_table}}\n' \
        > "$tmpdir/badquant/book/src/appendix/ch18-hardware-receipts.md"
    printf 'Achieves 7.11x compression to 3.10 GiB!\n' > "$tmpdir/badquant/book/src/ch10.md"
    if check_claims "$tmpdir/badquant" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: unlinked 7.11x claim was not rejected\n' >&2
        rc=1
    fi

    # 3. Fabricated CUDA tok/s claim rejected
    mkdir -p "$tmpdir/badcuda/book/src/appendix"
    printf '119.63 GiB #8079 #9098 #9099 #9100\n' > "$tmpdir/badcuda/README.md"
    printf '{{#include ../../../evidence/receipts/gx10-0.80.0-real/measured-summary-table.md:gx10_measured_table}}\n' \
        > "$tmpdir/badcuda/book/src/appendix/ch18-hardware-receipts.md"
    printf 'Measured CUDA throughput: 42.5 tok/s on GB10.\n' > "$tmpdir/badcuda/book/src/ch16.md"
    if check_claims "$tmpdir/badcuda" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: fabricated CUDA tok/s claim was not rejected\n' >&2
        rc=1
    fi

    # 4. Valid tree accepted
    mkdir -p "$tmpdir/good/book/src/appendix"
    printf '119.63 GiB #8079 #9098 #9099 #9100\n' > "$tmpdir/good/README.md"
    printf '{{#include ../../../evidence/receipts/gx10-0.80.0-real/measured-summary-table.md:gx10_measured_table}}\n' \
        > "$tmpdir/good/book/src/appendix/ch18-hardware-receipts.md"
    if ! check_claims "$tmpdir/good" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: valid claims tree was rejected\n' >&2
        rc=1
    fi

    safe_cleanup "$tmpdir"
    if [ "$rc" -ne 0 ]; then
        return "$rc"
    fi
    printf 'SELF-TEST PASS: ci-check-claims.sh\n'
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
            check_claims "."
            ;;
        *)
            printf 'Unknown option: %s\n' "$1" >&2
            return 2
            ;;
    esac
}

main "$@"
