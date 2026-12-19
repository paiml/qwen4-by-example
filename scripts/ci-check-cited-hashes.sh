#!/usr/bin/env bash
set -euo pipefail

# Verify that every 64-hex SHA-256 hash cited in README.md or book/src/**/*.md
# matches the actual sha256sum of a committed regular file under evidence/.
# Zero-Python, self-testing, anti-vacuous.

safe_cleanup() {
    local dir="$1"
    case "$dir" in
        */q4be-hash.*)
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

check_cited_hashes() {
    local repo="$1"
    local evidence_dir="$repo/evidence"
    local book_dir="$repo/book/src"
    local readme="$repo/README.md"
    local tmpdir=""
    local index_file=""
    local rc=0
    local evidence_count=0
    local md_count=0
    local hash_count=0
    local f=""
    local line=""
    local lineno=""
    local h=""
    local h_lower=""

    if [ ! -d "$evidence_dir" ] || [ ! -d "$book_dir" ] || [ ! -f "$readme" ]; then
        printf 'FAIL: missing required path(s) under %s (need evidence/, book/src/, README.md)\n' "$repo" >&2
        return 1
    fi

    tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/q4be-hash.XXXXXX")"
    index_file="$tmpdir/evidence.sha256"
    : > "$index_file"

    while IFS= read -r f; do
        evidence_count=$((evidence_count + 1))
        sha256sum "$f" >> "$index_file"
    done < <(find "$evidence_dir" -type f | sort)

    if [ "$evidence_count" -eq 0 ]; then
        printf 'FAIL: anti-vacuity — zero files found under %s\n' "$evidence_dir" >&2
        safe_cleanup "$tmpdir"
        return 1
    fi

    while IFS= read -r f; do
        md_count=$((md_count + 1))
        while IFS= read -r line; do
            [ -z "$line" ] && continue
            lineno="${line%%:*}"
            h="${line#*:}"
            h_lower="$(printf '%s' "$h" | tr 'A-F' 'a-f')"
            hash_count=$((hash_count + 1))
            if ! grep -Fq "$h_lower " "$index_file"; then
                printf 'FAIL: %s:%s cites 64-hex hash %s with no matching file under evidence/\n' \
                    "$f" "$lineno" "$h" >&2
                rc=1
            fi
        done < <(
            awk '
                {
                    s = $0
                    while (match(s, /[0-9A-Fa-f]{64}/)) {
                        pre = (RSTART > 1) ? substr(s, RSTART - 1, 1) : ""
                        post = substr(s, RSTART + RLENGTH, 1)
                        tok = substr(s, RSTART, RLENGTH)
                        if (pre !~ /[0-9A-Za-z_]/ && post !~ /[0-9A-Za-z_]/) {
                            print NR ":" tok
                        }
                        s = substr(s, RSTART + RLENGTH)
                    }
                }
            ' "$f"
        )
    done < <(
        {
            printf '%s\n' "$readme"
            find "$book_dir" -type f -name '*.md'
        } | sort -u
    )

    safe_cleanup "$tmpdir"

    if [ "$md_count" -eq 0 ]; then
        printf 'FAIL: anti-vacuity — zero markdown files scanned in %s\n' "$repo" >&2
        return 1
    fi
    if [ "$hash_count" -eq 0 ]; then
        printf 'FAIL: anti-vacuity — zero 64-hex hashes cited in README.md or book/src/ under %s\n' "$repo" >&2
        return 1
    fi
    if [ "$rc" -ne 0 ]; then
        return 1
    fi
    printf 'PASS: verified %d cited SHA-256 hash(es) across %d markdown file(s) against %d evidence file(s) in %s\n' \
        "$hash_count" "$md_count" "$evidence_count" "$repo"
}

seed_valid_tree() {
    local dir="$1"
    local digest=""
    mkdir -p "$dir/evidence/receipts" "$dir/book/src/appendix"
    printf '{"verdict":"PASS"}\n' > "$dir/evidence/receipts/sample.json"
    digest="$(sha256sum "$dir/evidence/receipts/sample.json" | awk '{print $1}')"
    printf '# Sample\n| row | `sample.json` (`%s`) |\n' "$digest" > "$dir/README.md"
    printf '# Appendix\nVerified receipt `%s`.\n' "$digest" > "$dir/book/src/appendix/ch18.md"
}

run_self_test() {
    local tmpdir=""
    local rc=0
    local bad_hash="f5220a3cdd6a42f6dfaf43da8fe8b189f5a521d220937506e7268f5d8aa5a573"

    tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/q4be-hash.XXXXXX")"

    # 1. Valid tree accepted
    seed_valid_tree "$tmpdir/good"
    if ! check_cited_hashes "$tmpdir/good" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: valid tree was rejected\n' >&2
        rc=1
    fi

    # 2. One wrong 64-hex hash in README.md rejected (falsifier)
    seed_valid_tree "$tmpdir/badreadme"
    printf '| stale | `missing.json` (`%s`) |\n' "$bad_hash" >> "$tmpdir/badreadme/README.md"
    if check_cited_hashes "$tmpdir/badreadme" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: wrong 64-hex hash in README.md was not rejected\n' >&2
        rc=1
    fi

    # 3. One wrong 64-hex hash in book/src/ rejected (falsifier)
    seed_valid_tree "$tmpdir/badbook"
    printf 'Stale hash `%s`.\n' "$bad_hash" >> "$tmpdir/badbook/book/src/appendix/ch18.md"
    if check_cited_hashes "$tmpdir/badbook" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: wrong 64-hex hash in book/src/ was not rejected\n' >&2
        rc=1
    fi

    # 4. Anti-vacuity: empty evidence/ rejected
    seed_valid_tree "$tmpdir/emptyev"
    rm -f "$tmpdir/emptyev/evidence/receipts/sample.json"
    if check_cited_hashes "$tmpdir/emptyev" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: empty evidence/ was not rejected\n' >&2
        rc=1
    fi

    # 5. Anti-vacuity: zero cited hashes in README/book rejected
    seed_valid_tree "$tmpdir/nohashes"
    printf '# Sample without hashes\n' > "$tmpdir/nohashes/README.md"
    printf '# Appendix without hashes\n' > "$tmpdir/nohashes/book/src/appendix/ch18.md"
    if check_cited_hashes "$tmpdir/nohashes" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: zero cited hashes was not rejected\n' >&2
        rc=1
    fi

    safe_cleanup "$tmpdir"
    if [ "$rc" -ne 0 ]; then
        return "$rc"
    fi
    printf 'SELF-TEST PASS: ci-check-cited-hashes.sh\n'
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
            check_cited_hashes "."
            ;;
        *)
            printf 'Unknown option: %s\n' "$1" >&2
            return 2
            ;;
    esac
}

main "$@"
