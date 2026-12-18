#!/usr/bin/env bash
set -euo pipefail

# Verify every `apr <verb>` referenced in book/src or scripts/recipes is a real
# subcommand in `apr --help`. Zero-Python, self-testing, anti-vacuous.

safe_cleanup() {
    local dir="$1"
    case "$dir" in
        */q4be-verbs.*)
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

check_dir() {
    local target_dir="$1"
    local help_file="$2"
    local checked=0
    local fail=0
    local valid_verbs=""
    local file=""
    local verb=""

    if [ ! -f "$help_file" ] || [ ! -s "$help_file" ]; then
        printf 'FAIL: help catalog missing or empty: %s\n' "$help_file" >&2
        return 1
    fi

    valid_verbs="$(awk '/^Commands:/{f=1; next} f && /^  [a-z][a-z0-9-]*/{print $1}' "$help_file")"
    if [ -z "$valid_verbs" ]; then
        printf 'FAIL: anti-vacuity — parsed zero verbs from %s\n' "$help_file" >&2
        return 1
    fi

    while IFS= read -r file; do
        while IFS= read -r verb; do
            [ -z "$verb" ] && continue
            checked=$((checked + 1))
            if ! printf '%s\n' "$valid_verbs" | grep -qx "$verb"; then
                printf 'FAIL: unknown apr subcommand "apr %s" in %s\n' "$verb" "$file" >&2
                fail=1
            fi
        done < <(awk '
            {
                line = $0
                while (match(line, /`apr[[:space:]]+[a-z][a-z0-9-]*/)) {
                    tok = substr(line, RSTART + 1, RLENGTH - 1)
                    sub(/^apr[[:space:]]+/, "", tok)
                    print tok
                    line = substr(line, RSTART + RLENGTH)
                }
            }
        ' "$file")
    done < <(find "$target_dir" -type f \( -name '*.md' -o -name '*.sh' \) | sort)

    if [ "$checked" -eq 0 ]; then
        printf 'FAIL: anti-vacuity — zero apr command references found in %s\n' "$target_dir" >&2
        return 1
    fi
    if [ "$fail" -ne 0 ]; then
        return 1
    fi
    printf 'PASS: verified %d apr CLI verb reference(s) in %s\n' "$checked" "$target_dir"
}

run_self_test() {
    local tmpdir
    local rc=0
    tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/q4be-verbs.XXXXXX")"

    cat >"$tmpdir/help.txt" <<'EOF'
Commands:
  run      Run model directly
  test     Test harness
  trace    Trace model
EOF

    mkdir -p "$tmpdir/bad"
    # shellcheck disable=SC2016
    printf 'Run %s to check.\n' '`apr contract`' >"$tmpdir/bad/ch.md"
    if check_dir "$tmpdir/bad" "$tmpdir/help.txt" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: vaporware apr contract was not rejected\n' >&2
        rc=1
    fi

    mkdir -p "$tmpdir/empty"
    printf 'No commands here.\n' >"$tmpdir/empty/ch.md"
    if check_dir "$tmpdir/empty" "$tmpdir/help.txt" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: vacuous dir was not rejected\n' >&2
        rc=1
    fi

    mkdir -p "$tmpdir/good"
    # shellcheck disable=SC2016
    printf 'Run %s and %s.\n' '`apr test`' '`apr trace`' >"$tmpdir/good/ch.md"
    if ! check_dir "$tmpdir/good" "$tmpdir/help.txt" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: valid commands were rejected\n' >&2
        rc=1
    fi

    safe_cleanup "$tmpdir"
    if [ "$rc" -ne 0 ]; then
        return "$rc"
    fi
    printf 'SELF-TEST PASS: ci-check-cli-verbs.sh\n'
}

main() {
    local tmphelp=""
    local rc=0
    case "${1:-}" in
        --self-test)
            run_self_test
            ;;
        -h|--help)
            printf 'Usage: %s [--self-test]\n' "$0"
            ;;
        "")
            local catalog="evidence/receipts/gx10-0.80.0-real/apr-0.80.0-help.txt"
            if [ -f "$catalog" ]; then
                check_dir "book/src" "$catalog"
                return $?
            fi
            if ! command -v apr >/dev/null 2>&1; then
                printf 'FAIL: neither %s nor apr binary found\n' "$catalog" >&2
                return 1
            fi
            tmphelp="$(mktemp "${TMPDIR:-/tmp}/q4be-help.XXXXXX")"
            apr --help >"$tmphelp" 2>&1 || true
            check_dir "book/src" "$tmphelp" || rc=$?
            rm -f -- "${tmphelp:?}"
            return "$rc"
            ;;
        *)
            printf 'Unknown option: %s\n' "$1" >&2
            return 2
            ;;
    esac
}

main "$@"
