#!/usr/bin/env bash
set -euo pipefail

# Verify every handbook chapter in book/src/{pillar-*,appendix}/ch*.md has:
# 1. All 5 required section headings with non-empty bodies
# 2. >= 400 prose words (excluding {{#include ...}} directive lines)
# Zero-Python, self-testing, anti-vacuous.

MIN_WORDS=400

safe_cleanup() {
    local dir="$1"
    case "$dir" in
        */q4be-chap.*)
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

check_chapter_file() {
    local file="$1"
    local fail=0
    local words=0
    local h=""

    for h in \
        "## What it shows" \
        "## Command" \
        "## Real output" \
        "## Failure mode" \
        "## What this does NOT prove"; do
        if ! grep -Fxq "$h" "$file"; then
            printf 'FAIL: %s missing required heading: %s\n' "$file" "$h" >&2
            fail=1
        fi
    done

    # Check that no required heading has an empty or HTML-comment-only body
    if awk '
        /^## (What it shows|Command|Real output|Failure mode|What this does NOT prove)$/ {
            if (in_sec && body == 0) { bad = 1 }
            in_sec = 1; body = 0; next
        }
        /^## / {
            if (in_sec && body == 0) { bad = 1 }
            in_sec = 0; next
        }
        {
            line = $0
            gsub(/<!--[^>]*-->/, "", line)
            if (in_sec && line ~ /[^[:space:]]/) { body = 1 }
        }
        END { if (in_sec && body == 0) bad = 1; exit bad }
    ' "$file"; then
        :
    else
        printf 'FAIL: %s has an empty required section\n' "$file" >&2
        fail=1
    fi

    words="$(grep -v '{{#include' "$file" | wc -w | awk '{print $1}')"
    if [ "$words" -lt "$MIN_WORDS" ]; then
        printf 'FAIL: %s has %d words (< %d minimum)\n' "$file" "$words" "$MIN_WORDS" >&2
        fail=1
    fi

    return "$fail"
}

check_chapters() {
    local root="$1"
    local min_count="${2:-18}"
    local count=0
    local fail=0
    local f=""

    if [ ! -d "$root" ]; then
        printf 'FAIL: chapters root not found: %s\n' "$root" >&2
        return 1
    fi

    while IFS= read -r f; do
        count=$((count + 1))
        if ! check_chapter_file "$f"; then
            fail=1
        fi
    done < <(find "$root" -type f -name 'ch*.md' | sort)

    if [ "$count" -lt "$min_count" ]; then
        printf 'FAIL: anti-vacuity — found %d chapter(s) in %s (expected >= %d)\n' "$count" "$root" "$min_count" >&2
        return 1
    fi
    if [ "$fail" -ne 0 ]; then
        return 1
    fi
    printf 'PASS: verified %d chapter(s) (>= %d words, all 5 required sections) in %s\n' "$count" "$MIN_WORDS" "$root"
}

make_filler_words() {
    local n="$1"
    local i=0
    while [ "$i" -lt "$n" ]; do
        printf 'verification '
        i=$((i + 1))
    done
    printf '\n'
}

run_self_test() {
    local tmpdir=""
    local rc=0

    tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/q4be-chap.XXXXXX")"

    # 1. Anti-vacuity: empty dir rejected
    mkdir -p "$tmpdir/empty"
    if check_chapters "$tmpdir/empty" 1 >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: empty chapters dir was not rejected\n' >&2
        rc=1
    fi

    # 2. Missing required heading rejected
    mkdir -p "$tmpdir/missing_sec"
    {
        printf '# Ch01\n## What it shows\n'
        make_filler_words 420
        printf '## Command\ncmd\n## Real output\nout\n## Failure mode\nfail\n'
    } > "$tmpdir/missing_sec/ch01.md"
    if check_chapters "$tmpdir/missing_sec" 1 >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: chapter missing required section was not rejected\n' >&2
        rc=1
    fi

    # 3. Under-400-word chapter rejected
    mkdir -p "$tmpdir/short"
    printf '# Ch01\n## What it shows\na\n## Command\nb\n## Real output\nc\n## Failure mode\nd\n## What this does NOT prove\ne\n' \
        > "$tmpdir/short/ch01.md"
    if check_chapters "$tmpdir/short" 1 >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: under-400-word chapter was not rejected\n' >&2
        rc=1
    fi

    # 3b. Empty / HTML-comment-only required section rejected
    mkdir -p "$tmpdir/empty_sec"
    {
        printf '# Ch01\n## What it shows\n'
        make_filler_words 420
        printf '## Command\ncmd\n## Real output\nout\n## Failure mode\n<!-- comment only -->\n## What this does NOT prove\nscope\n'
    } > "$tmpdir/empty_sec/ch01.md"
    if check_chapters "$tmpdir/empty_sec" 1 >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: chapter with HTML-comment-only section was not rejected\n' >&2
        rc=1
    fi

    # 4. Valid chapter accepted
    mkdir -p "$tmpdir/good"
    {
        printf '# Ch01\n## What it shows\n'
        make_filler_words 410
        printf '## Command\ncmd\n## Real output\nout\n## Failure mode\nfail\n## What this does NOT prove\nscope\n'
    } > "$tmpdir/good/ch01.md"
    if ! check_chapters "$tmpdir/good" 1 >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: valid chapter was rejected\n' >&2
        rc=1
    fi

    safe_cleanup "$tmpdir"
    if [ "$rc" -ne 0 ]; then
        return "$rc"
    fi
    printf 'SELF-TEST PASS: ci-check-chapters.sh\n'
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
            check_chapters "book/src" 18
            ;;
        *)
            printf 'Unknown option: %s\n' "$1" >&2
            return 2
            ;;
    esac
}

main "$@"
