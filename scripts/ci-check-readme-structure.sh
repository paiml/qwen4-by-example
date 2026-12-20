#!/usr/bin/env bash
set -euo pipefail

# Verify README.md structure and YAML frontmatter for paiml/qwen4-by-example:
# 1. YAML frontmatter present with schema_version, kind: readme, and entrypoints
# 2. Single H1 heading, zero heading-level skips, required sections present
# 3. Balanced GFM tables (consistent column count per table)
# 4. Tagged and balanced code fences
# 5. Zero TODO/TBD/WIP placeholders
# 6. Live handbook URL (https://paiml.github.io/qwen4-by-example/) present
# Zero-Python, self-testing, anti-vacuous.

safe_cleanup() {
    local dir="$1"
    case "$dir" in
        */q4be-rdm.*)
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

check_readme_structure() {
    local readme="$1"

    if [ ! -f "$readme" ] || [ ! -s "$readme" ]; then
        printf 'FAIL: anti-vacuity — missing or empty README at %s\n' "$readme" >&2
        return 1
    fi

    awk -v path="$readme" '
        BEGIN {
            in_fm = 0
            fm_seen = 0
            fm_closed = 0
            has_schema = 0
            has_kind = 0
            has_entry_key = 0
            has_entry_item = 0

            in_fence = 0
            fence_open_line = 0
            fence_count = 0

            h1_count = 0
            heading_count = 0
            prev_level = 0

            req_measured = 0
            req_quality = 0
            req_quickstart = 0
            has_live_url = 0

            in_table = 0
            table_cols = 0
            table_rows = 0
            table_start = 0
            table_count = 0

            fails = 0
        }

        function count_cols(s,    t, n) {
            t = s
            gsub(/^[[:space:]]*\|/, "", t)
            gsub(/\|[[:space:]]*$/, "", t)
            if (t == "") return 0
            n = split(t, _parts, /\|/)
            return n
        }

        function finish_table() {
            if (in_table) {
                if (table_rows < 2) {
                    printf("FAIL: %s:%d GFM table has fewer than 2 rows\n", path, table_start) > "/dev/stderr"
                    fails++
                }
                in_table = 0
                table_cols = 0
                table_rows = 0
            }
        }

        NR == 1 && $0 == "---" {
            in_fm = 1
            fm_seen = 1
            next
        }

        in_fm {
            if ($0 == "---") {
                in_fm = 0
                fm_closed = 1
                next
            }
            if ($0 ~ /^schema_version:[[:space:]]*[^[:space:]]+/) has_schema = 1
            if ($0 ~ /^kind:[[:space:]]*readme[[:space:]]*$/) has_kind = 1
            if ($0 ~ /^entrypoints:[[:space:]]*$/) has_entry_key = 1
            if (has_entry_key && $0 ~ /^[[:space:]]*-[[:space:]]+[^[:space:]]+/) has_entry_item = 1
            next
        }

        {
            # Check for placeholder tokens everywhere outside frontmatter
            if ($0 ~ /(^|[^A-Za-z0-9_])(TODO|TBD|WIP)([^A-Za-z0-9_]|$)/) {
                printf("FAIL: %s:%d contains placeholder token (TODO/TBD/WIP)\n", path, NR) > "/dev/stderr"
                fails++
            }

            if (index($0, "https://paiml.github.io/qwen4-by-example/") > 0) {
                has_live_url = 1
            }

            # Code fences
            if ($0 ~ /^```/) {
                finish_table()
                if (!in_fence) {
                    tag = substr($0, 4)
                    gsub(/^[[:space:]]+|[[:space:]]+$/, "", tag)
                    if (tag == "") {
                        printf("FAIL: %s:%d untagged code fence (language tag required)\n", path, NR) > "/dev/stderr"
                        fails++
                    }
                    in_fence = 1
                    fence_open_line = NR
                    fence_count++
                } else {
                    in_fence = 0
                    fence_open_line = 0
                }
                next
            }

            if (in_fence) {
                next
            }

            # GFM tables
            if ($0 ~ /^\|/) {
                cols = count_cols($0)
                if (!in_table) {
                    in_table = 1
                    table_cols = cols
                    table_rows = 1
                    table_start = NR
                    table_count++
                    if (cols < 2) {
                        printf("FAIL: %s:%d GFM table header has < 2 columns\n", path, NR) > "/dev/stderr"
                        fails++
                    }
                } else {
                    table_rows++
                    if (cols != table_cols) {
                        printf("FAIL: %s:%d unbalanced GFM table row (%d cols, expected %d)\n", path, NR, cols, table_cols) > "/dev/stderr"
                        fails++
                    }
                }
                next
            } else {
                finish_table()
            }

            # ATX Headings
            if ($0 ~ /^#+[[:space:]]+/) {
                level = 0
                while (substr($0, level + 1, 1) == "#") {
                    level++
                }
                heading_count++
                if (level == 1) {
                    h1_count++
                }
                if (prev_level > 0 && level > prev_level + 1) {
                    printf("FAIL: %s:%d heading level skip (H%d -> H%d)\n", path, NR, prev_level, level) > "/dev/stderr"
                    fails++
                }
                prev_level = level

                if ($0 ~ /^## Measured on/) req_measured = 1
                if ($0 ~ /^## Quality Enforcement/) req_quality = 1
                if ($0 ~ /^## Quick Start/) req_quickstart = 1
            }
        }

        END {
            finish_table()
            if (!fm_seen || !fm_closed) {
                printf("FAIL: %s missing closed YAML frontmatter (--- ... ---)\n", path) > "/dev/stderr"
                fails++
            } else {
                if (!has_schema) {
                    printf("FAIL: %s frontmatter missing schema_version\n", path) > "/dev/stderr"
                    fails++
                }
                if (!has_kind) {
                    printf("FAIL: %s frontmatter missing kind: readme\n", path) > "/dev/stderr"
                    fails++
                }
                if (!has_entry_key || !has_entry_item) {
                    printf("FAIL: %s frontmatter missing non-empty entrypoints list\n", path) > "/dev/stderr"
                    fails++
                }
            }
            if (in_fence) {
                printf("FAIL: %s:%d unclosed code fence\n", path, fence_open_line) > "/dev/stderr"
                fails++
            }
            if (heading_count == 0) {
                printf("FAIL: %s anti-vacuity — zero headings found\n", path) > "/dev/stderr"
                fails++
            }
            if (h1_count != 1) {
                printf("FAIL: %s expected exactly 1 H1 heading, found %d\n", path, h1_count) > "/dev/stderr"
                fails++
            }
            if (!req_measured) {
                printf("FAIL: %s missing required heading: ## Measured on ...\n", path) > "/dev/stderr"
                fails++
            }
            if (!req_quality) {
                printf("FAIL: %s missing required heading: ## Quality Enforcement ...\n", path) > "/dev/stderr"
                fails++
            }
            if (!req_quickstart) {
                printf("FAIL: %s missing required heading: ## Quick Start\n", path) > "/dev/stderr"
                fails++
            }
            if (table_count == 0) {
                printf("FAIL: %s anti-vacuity — zero GFM tables found\n", path) > "/dev/stderr"
                fails++
            }
            if (fence_count == 0) {
                printf("FAIL: %s anti-vacuity — zero tagged code fences found\n", path) > "/dev/stderr"
                fails++
            }
            if (!has_live_url) {
                printf("FAIL: %s missing live handbook URL https://paiml.github.io/qwen4-by-example/\n", path) > "/dev/stderr"
                fails++
            }
            if (fails > 0) {
                exit 1
            }
            printf("PASS: %s structure verified (%d headings, %d tables, %d fences)\n", path, heading_count, table_count, fence_count)
        }
    ' "$readme"
}

seed_valid_readme() {
    local file="$1"
    cat > "$file" <<'EOF'
---
schema_version: "1.0"
kind: readme
entrypoints:
  - "https://paiml.github.io/qwen4-by-example/"
  - "contracts/qwen4-by-example-readme-v1.yaml"
---

# Qwen4 by Example

- **Live Handbook**: [https://paiml.github.io/qwen4-by-example/](https://paiml.github.io/qwen4-by-example/)

## Measured on `gx10-a5b5`

| Verb | Verdict |
|---|---|
| `apr inspect` | `PASS` |

## Quality Enforcement

Verified by `pv validate` and `pv lint`.

## Quick Start

```bash
cargo test --locked --offline
```
EOF
}

run_self_test() {
    local tmpdir=""
    local rc=0

    tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/q4be-rdm.XXXXXX")"

    # 1. Valid README accepted
    seed_valid_readme "$tmpdir/good.md"
    if ! check_readme_structure "$tmpdir/good.md" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: valid README was rejected\n' >&2
        rc=1
    fi

    # 2. Anti-vacuity: empty file rejected
    : > "$tmpdir/empty.md"
    if check_readme_structure "$tmpdir/empty.md" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: empty README was not rejected\n' >&2
        rc=1
    fi

    # 3. Missing YAML frontmatter rejected
    awk 'NR > 7' "$tmpdir/good.md" > "$tmpdir/nofm.md"
    if check_readme_structure "$tmpdir/nofm.md" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: missing YAML frontmatter was not rejected\n' >&2
        rc=1
    fi

    # 4. Multiple H1 headings rejected
    cp "$tmpdir/good.md" "$tmpdir/twoh1.md"
    printf '\n# Second H1\n' >> "$tmpdir/twoh1.md"
    if check_readme_structure "$tmpdir/twoh1.md" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: duplicate H1 heading was not rejected\n' >&2
        rc=1
    fi

    # 5. Heading level skip (H1 -> H3) rejected
    sed 's/^## Measured on/### Measured on/' "$tmpdir/good.md" > "$tmpdir/skip.md"
    if check_readme_structure "$tmpdir/skip.md" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: heading level skip was not rejected\n' >&2
        rc=1
    fi

    # 6. Unbalanced GFM table rejected
    sed 's/| `apr inspect` | `PASS` |/| `apr inspect` | `PASS` | `EXTRA` |/' "$tmpdir/good.md" > "$tmpdir/badtbl.md"
    if check_readme_structure "$tmpdir/badtbl.md" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: unbalanced GFM table was not rejected\n' >&2
        rc=1
    fi

    # 7. Untagged code fence rejected
    sed 's/^```bash$/```/' "$tmpdir/good.md" > "$tmpdir/notag.md"
    if check_readme_structure "$tmpdir/notag.md" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: untagged code fence was not rejected\n' >&2
        rc=1
    fi

    # 8. Planted TODO/TBD/WIP rejected
    cp "$tmpdir/good.md" "$tmpdir/todo.md"
    printf '\nTBD: add more results.\n' >> "$tmpdir/todo.md"
    if check_readme_structure "$tmpdir/todo.md" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: TBD placeholder was not rejected\n' >&2
        rc=1
    fi

    # 9. Missing live handbook URL rejected
    sed 's|https://paiml.github.io/qwen4-by-example/|https://example.invalid/|g' "$tmpdir/good.md" > "$tmpdir/nourl.md"
    if check_readme_structure "$tmpdir/nourl.md" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: missing live handbook URL was not rejected\n' >&2
        rc=1
    fi

    # 10. Missing required heading (Quick Start) rejected
    sed 's/^## Quick Start/## Getting Started/' "$tmpdir/good.md" > "$tmpdir/noreq.md"
    if check_readme_structure "$tmpdir/noreq.md" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: missing required Quick Start heading was not rejected\n' >&2
        rc=1
    fi

    safe_cleanup "$tmpdir"
    if [ "$rc" -ne 0 ]; then
        return "$rc"
    fi
    printf 'SELF-TEST PASS: ci-check-readme-structure.sh\n'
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
            check_readme_structure "README.md"
            ;;
        *)
            printf 'Unknown option: %s\n' "$1" >&2
            return 2
            ;;
    esac
}

main "$@"
