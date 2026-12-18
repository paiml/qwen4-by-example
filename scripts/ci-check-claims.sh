#!/usr/bin/env bash
set -euo pipefail

# Enforce honest, receipt-backed hardware claims across book/src/ and README.md:
# 1. ch18-hardware-receipts.md MUST use an actual {{#include ...measured-summary-table.md...}} directive
# 2. README.md's measured table MUST match evidence/receipts/gx10-0.80.0-real/measured-summary-table.md
# 3. README.md MUST record 119.63 GiB MemTotal and cite #8079, #9098, #9099, #9100
# 4. Any mention of 3.10 GiB or 7.11x MUST cite #9098
# 5. Reject ANY unbacked numeric tok/s or tokens/s throughput claim (only spec gate >= 10 tok/s allowed)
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

extract_anchor_table_norm() {
    local file="$1"
    awk '
        /ANCHOR: gx10_measured_table/ { f = 1; next }
        /ANCHOR_END: gx10_measured_table/ { f = 0; next }
        f && /^\|/ {
            # Strip markdown links [text](url) -> text and normalize whitespace for exact cell diff
            line = $0
            gsub(/\[[^]]+\]\([^)]+\)/, "LINK", line)
            gsub(/[[:space:]]+/, " ", line)
            print line
        }
    ' "$file"
}

check_claims() {
    local repo="$1"
    local ch18="$repo/book/src/appendix/ch18-hardware-receipts.md"
    local readme="$repo/README.md"
    local table_src="$repo/evidence/receipts/gx10-0.80.0-real/measured-summary-table.md"
    local fail=0
    local checked=0
    local f=""
    local issue=""
    local src_tbl=""
    local rdm_tbl=""

    if [ ! -f "$ch18" ] || [ ! -f "$readme" ] || [ ! -f "$table_src" ]; then
        printf 'FAIL: missing required claims file(s) under %s\n' "$repo" >&2
        return 1
    fi

    # 1. ch18 MUST contain an un-commented line-anchored {{#include ...measured-summary-table.md...}} directive
    if ! grep -Eq '^\{\{#include[[:space:]]+[^}]*evidence/receipts/gx10-0\.80\.0-real/measured-summary-table\.md(:[^}]*)?\}\}[[:space:]]*$' "$ch18"; then
        printf 'FAIL: %s missing line-anchored {{#include ...measured-summary-table.md}} directive\n' "$ch18" >&2
        fail=1
    fi

    # 2. README.md measured table MUST match measured-summary-table.md (no hand-typed drift)
    src_tbl="$(extract_anchor_table_norm "$table_src")"
    rdm_tbl="$(extract_anchor_table_norm "$readme")"
    if [ -z "$src_tbl" ] || [ "$src_tbl" != "$rdm_tbl" ]; then
        printf 'FAIL: %s measured table drifted from %s\n' "$readme" "$table_src" >&2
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
        # Reject ANY numeric tok/s, tokens/s, tok/sec, tokens per second, or t/s claim (zero exemptions)
        if grep -Eiq '[0-9]+(\.[0-9]+)?[[:space:]]*(tok/s|tokens/s|tok/sec|tokens per second|t/s)\b' "$f"; then
            printf 'FAIL: %s contains unbacked numeric throughput claim (tok/s / tokens/s / tok/sec / t/s)\n' "$f" >&2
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

seed_valid_tree() {
    local dir="$1"
    mkdir -p "$dir/book/src/appendix" "$dir/evidence/receipts/gx10-0.80.0-real"
    cat > "$dir/evidence/receipts/gx10-0.80.0-real/measured-summary-table.md" <<'EOF'
<!-- ANCHOR: gx10_measured_table -->
| Verb | Wall Time |
|---|---:|
| `apr inspect` | `89.75 s` |
<!-- ANCHOR_END: gx10_measured_table -->
EOF
    cat > "$dir/README.md" <<'EOF'
119.63 GiB #8079 #9098 #9099 #9100
<!-- ANCHOR: gx10_measured_table -->
| Verb | Wall Time |
|---|---:|
| `apr inspect` | `89.75 s` |
<!-- ANCHOR_END: gx10_measured_table -->
EOF
    printf '{{#include ../../../evidence/receipts/gx10-0.80.0-real/measured-summary-table.md:gx10_measured_table}}\n' \
        > "$dir/book/src/appendix/ch18-hardware-receipts.md"
}

run_self_test() {
    local tmpdir=""
    local rc=0

    tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/q4be-clm.XXXXXX")"

    # 1. Bare path without {{#include}} directive rejected
    seed_valid_tree "$tmpdir/noinc"
    printf 'See evidence/receipts/gx10-0.80.0-real/measured-summary-table.md\n' \
        > "$tmpdir/noinc/book/src/appendix/ch18-hardware-receipts.md"
    if check_claims "$tmpdir/noinc" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: bare path without {{#include}} directive was not rejected\n' >&2
        rc=1
    fi

    # 1b. Commented-out {{#include}} directive rejected
    seed_valid_tree "$tmpdir/commentinc"
    printf '<!-- {{#include ../../../evidence/receipts/gx10-0.80.0-real/measured-summary-table.md:gx10_measured_table}} -->\n' \
        > "$tmpdir/commentinc/book/src/appendix/ch18-hardware-receipts.md"
    if check_claims "$tmpdir/commentinc" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: commented-out {{#include}} directive was not rejected\n' >&2
        rc=1
    fi

    # 2. Drifted README table rejected (9.75 s vs 89.75 s)
    seed_valid_tree "$tmpdir/drift"
    sed 's/89\.75 s/9.75 s/' "$tmpdir/drift/README.md" > "$tmpdir/drift/README.md.tmp"
    mv "$tmpdir/drift/README.md.tmp" "$tmpdir/drift/README.md"
    if check_claims "$tmpdir/drift" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: drifted README table was not rejected\n' >&2
        rc=1
    fi

    # 3. Unlinked 7.11x claim rejected
    seed_valid_tree "$tmpdir/badquant"
    printf 'Achieves 7.11x compression to 3.10 GiB!\n' > "$tmpdir/badquant/book/src/ch10.md"
    if check_claims "$tmpdir/badquant" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: unlinked 7.11x claim was not rejected\n' >&2
        rc=1
    fi

    # 4. Unbacked numeric tok/s, tok/sec, tokens per second, t/s claims rejected (zero exemptions)
    seed_valid_tree "$tmpdir/badtps1"
    printf 'Measured GPU decode: 142.5tok/s.\n' > "$tmpdir/badtps1/book/src/ch16.md"
    if check_claims "$tmpdir/badtps1" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: 142.5tok/s claim was not rejected\n' >&2
        rc=1
    fi
    seed_valid_tree "$tmpdir/badtps2"
    printf 'Measured CPU decode: 55 tokens per second.\n' > "$tmpdir/badtps2/book/src/ch16.md"
    if check_claims "$tmpdir/badtps2" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: tokens per second claim was not rejected\n' >&2
        rc=1
    fi
    seed_valid_tree "$tmpdir/badtps3"
    printf 'Throughput: 80 tok/sec or 99 t/s.\n' > "$tmpdir/badtps3/book/src/ch16.md"
    if check_claims "$tmpdir/badtps3" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: tok/sec / t/s claim was not rejected\n' >&2
        rc=1
    fi

    # 5. Valid tree accepted
    seed_valid_tree "$tmpdir/good"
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
