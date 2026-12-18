#!/usr/bin/env bash
set -euo pipefail

# Verify Cargo.toml pin rules:
# - No committed path/git overrides for aprender*/apr-* crates
# - Every aprender*/apr-* dependency (when present) must be pinned to =0.80.0
# Zero-Python, self-testing, anti-vacuous.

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

check_manifest() {
    local manifest="$1"
    local found_pkg=0
    local bad_pins=""

    if [ ! -f "$manifest" ]; then
        printf 'FAIL: manifest not found: %s\n' "$manifest" >&2
        return 1
    fi

    if grep -Eq '^name[[:space:]]*=[[:space:]]*"qwen4-by-example"' "$manifest"; then
        found_pkg=1
    fi
    if [ "$found_pkg" -eq 0 ]; then
        printf 'FAIL: vacuous or wrong manifest (missing qwen4-by-example): %s\n' "$manifest" >&2
        return 1
    fi

    if grep -Eq '^(aprender|apr-)[a-z0-9_-]*[[:space:]]*=.*(path|git)[[:space:]]*=' "$manifest"; then
        printf 'FAIL: forbidden local path/git override for aprender/apr crate in %s\n' "$manifest" >&2
        return 1
    fi

    bad_pins="$(awk -v pin="$PIN_VERSION" '
        /^(aprender|apr-)[a-z0-9_-]*[[:space:]]*=/ {
            if (index($0, "\"=" pin "\"") == 0) {
                print NR ": " $0
            }
        }
    ' "$manifest")"
    if [ -n "$bad_pins" ]; then
        printf 'FAIL: aprender/apr dependency not pinned to =%s in %s:\n%s\n' "$PIN_VERSION" "$manifest" "$bad_pins" >&2
        return 1
    fi

    printf 'PASS: %s dependency pin policy verified (pin=%s)\n' "$manifest" "$PIN_VERSION"
}

run_self_test() {
    local tmpdir
    local rc=0
    tmpdir="$(mktemp -d /tmp/q4be-deps.XXXXXX)"

    cat >"$tmpdir/bad_path.toml" <<'EOF'
[package]
name = "qwen4-by-example"
[dependencies]
aprender-serve = { path = "../aprender/crates/aprender-serve" }
EOF
    if check_manifest "$tmpdir/bad_path.toml" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: bad_path.toml was not rejected\n' >&2
        rc=1
    fi

    cat >"$tmpdir/bad_ver.toml" <<'EOF'
[package]
name = "qwen4-by-example"
[dependencies]
aprender-serve = "0.79.0"
EOF
    if check_manifest "$tmpdir/bad_ver.toml" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: bad_ver.toml was not rejected\n' >&2
        rc=1
    fi

    : >"$tmpdir/empty.toml"
    if check_manifest "$tmpdir/empty.toml" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: empty.toml was not rejected\n' >&2
        rc=1
    fi

    cat >"$tmpdir/good.toml" <<'EOF'
[package]
name = "qwen4-by-example"
[dependencies]
aprender-serve = "=0.80.0"
EOF
    if ! check_manifest "$tmpdir/good.toml" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: good.toml was rejected\n' >&2
        rc=1
    fi

    safe_cleanup "$tmpdir"
    if [ "$rc" -ne 0 ]; then
        return "$rc"
    fi
    printf 'SELF-TEST PASS: ci-check-deps.sh\n'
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
            check_manifest "Cargo.toml"
            ;;
        *)
            printf 'Unknown option: %s\n' "$1" >&2
            return 2
            ;;
    esac
}

main "$@"
