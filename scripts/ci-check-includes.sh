#!/usr/bin/env bash
set -euo pipefail

# Verify mdBook structure, {{#include}} targets, hero image budget, and zero placeholders.
# Zero-Python, self-testing, anti-vacuous.

MAX_HERO_BYTES=614400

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

check_book() {
    local book_src="$1"
    local md_count=0
    local fail=0
    local md_file=""
    local md_dir=""
    local inc_target=""
    local clean_path=""
    local hero=""
    local hero_bytes=0

    if [ ! -d "$book_src" ]; then
        printf 'FAIL: book source dir not found: %s\n' "$book_src" >&2
        return 1
    fi

    if [ ! -f "$book_src/SUMMARY.md" ]; then
        printf 'FAIL: missing %s/SUMMARY.md\n' "$book_src" >&2
        return 1
    fi

    while IFS= read -r md_file; do
        md_count=$((md_count + 1))

        if grep -Eqi '\b(TODO|TBD|WIP|coming soon|under construction)\b' "$md_file"; then
            printf 'FAIL: placeholder text found in %s\n' "$md_file" >&2
            fail=1
        fi

        md_dir="$(dirname "$md_file")"
        while IFS= read -r inc_target; do
            [ -z "$inc_target" ] && continue
            clean_path="${inc_target%%:*}"
            if [ ! -f "$md_dir/$clean_path" ]; then
                printf 'FAIL: broken include %s in %s\n' "$inc_target" "$md_file" >&2
                fail=1
            fi
        done < <(awk '
            {
                line = $0
                while (match(line, /\{\{#include[[:space:]]+[^}]+\}\}/)) {
                    token = substr(line, RSTART, RLENGTH)
                    sub(/^\{\{#include[[:space:]]+/, "", token)
                    sub(/\}\}$/, "", token)
                    print token
                    line = substr(line, RSTART + RLENGTH)
                }
            }
        ' "$md_file")
    done < <(find "$book_src" -type f -name '*.md' ! -name 'SUMMARY.md' | sort)

    if [ "$md_count" -eq 0 ]; then
        printf 'FAIL: anti-vacuity — zero chapter markdown files found in %s\n' "$book_src" >&2
        return 1
    fi

    hero="$book_src/assets/hero.png"
    if [ ! -f "$hero" ]; then
        printf 'FAIL: missing hero image: %s\n' "$hero" >&2
        fail=1
    else
        hero_bytes="$(wc -c < "$hero")"
        if [ "$hero_bytes" -eq 0 ] || [ "$hero_bytes" -gt "$MAX_HERO_BYTES" ]; then
            printf 'FAIL: hero image size %s bytes out of bounds (1..%s)\n' "$hero_bytes" "$MAX_HERO_BYTES" >&2
            fail=1
        fi
    fi

    if [ "$fail" -ne 0 ]; then
        return 1
    fi
    printf 'PASS: checked %d markdown file(s) and hero asset in %s\n' "$md_count" "$book_src"
}

run_self_test() {
    local tmpdir
    local rc=0
    tmpdir="$(mktemp -d /tmp/q4be-inc.XXXXXX)"

    mkdir -p "$tmpdir/empty"
    : >"$tmpdir/empty/SUMMARY.md"
    if check_book "$tmpdir/empty" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: empty book dir was not rejected\n' >&2
        rc=1
    fi

    mkdir -p "$tmpdir/bad_inc/assets"
    printf 'x' >"$tmpdir/bad_inc/assets/hero.png"
    printf '[Intro](README.md)\n' >"$tmpdir/bad_inc/SUMMARY.md"
    printf '{{#include missing.rs}}\n' >"$tmpdir/bad_inc/README.md"
    if check_book "$tmpdir/bad_inc" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: broken include was not rejected\n' >&2
        rc=1
    fi

    mkdir -p "$tmpdir/bad_todo/assets"
    printf 'x' >"$tmpdir/bad_todo/assets/hero.png"
    printf '[Intro](README.md)\n' >"$tmpdir/bad_todo/SUMMARY.md"
    printf 'This section is TODO.\n' >"$tmpdir/bad_todo/README.md"
    if check_book "$tmpdir/bad_todo" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: placeholder text was not rejected\n' >&2
        rc=1
    fi

    mkdir -p "$tmpdir/good/assets"
    printf 'x' >"$tmpdir/good/assets/hero.png"
    printf '[Intro](README.md)\n' >"$tmpdir/good/SUMMARY.md"
    printf '# Good Book\n' >"$tmpdir/good/README.md"
    if ! check_book "$tmpdir/good" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: valid book was rejected\n' >&2
        rc=1
    fi

    safe_cleanup "$tmpdir"
    if [ "$rc" -ne 0 ]; then
        return "$rc"
    fi
    printf 'SELF-TEST PASS: ci-check-includes.sh\n'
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
            check_book "book/src"
            ;;
        *)
            printf 'Unknown option: %s\n' "$1" >&2
            return 2
            ;;
    esac
}

main "$@"
