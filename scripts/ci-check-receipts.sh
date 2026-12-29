#!/usr/bin/env bash
set -euo pipefail

# Verify hardware receipts under evidence/receipts/:
# 1. Every top-level bundle directory MUST contain SHA256SUMS (no unhashed dirs)
# 2. Strict SHA256SUMS bijection (every file in every bundle listed & verified)
# 3. Immutability of gx10-0.80.0/ data files against origin/main (fail-closed if ref missing).
#    A file may differ only by an old/new digest pair listed in evidence/receipts/REDACTIONS;
#    every listed pair must still match, and the list must be the one pinned below.
# 4. Each bundle records the release its folder names (^apr=apr X.Y.Z ) and that release's
#    apr_bin_sha256; a bundle for the release in APR_VERSION must exist.
# 5. Structured receipt verdict/exit-code schema for EVERY bundle dir except legacy gx10-0.80.0
# 6. Mechanical re-derivation of raw/*.stats from raw/*.smaps + raw/*.out (anon <= rss)
# 7. Mechanical re-derivation of measured-summary-table.md cells from raw/*.stats + receipt front-matter
# Zero-Python, self-testing, anti-vacuous.

# The release the reader installs, read from APR_VERSION. One bundle must name it; it need
# not hold a measurement.
CURRENT_VERSION=""
# One redaction per line: <old sha256, as on main when written> <new sha256> redacted <path>
REDACTIONS="evidence/receipts/REDACTIONS"
REDACTIONS_SHA256="22f6eae8b8cc7949bbe97ed42a5bbe67de8c4a866bcaae627cebccff77d4414b"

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

# A bundle is held to the release in its folder name; three older ones carry none.
version_of_bundle() {
    local base="$1"
    case "$base" in
        gx10-qwen4-20pct-faster | multi-hardware-parity | embedded-wasm-simd128)
            printf '0.80.0\n'
            return 0
            ;;
    esac
    [[ "$base" =~ -([0-9]+\.[0-9]+\.[0-9]+)(-|$) ]] || return 1
    printf '%s\n' "${BASH_REMATCH[1]}"
}

# The apr binary each release's receipts were made with.
apr_bin_sha256_of() {
    case "$1" in
        0.80.0) printf '7c6cc229c31c82eec1ef6627d7fa8855165e72792ecbb773e3bd6645d37c99a1\n' ;;
        0.82.0) printf 'a5e1462e0444fa41cde675f4400b1c6711b8674a632008deece253846bc8dbaa\n' ;;
        0.83.0) printf 'fac9095ad9a914208cb0f117a57a4d8c4ba16677937562546f34adfe208beeb0\n' ;;
        *) return 1 ;;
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
    local version="$2"
    local matched=0
    local anchor="^apr=apr ${version//./\\.} "

    if [ -f "$dir/host-and-shards.txt" ] && grep -Eq "$anchor" "$dir/host-and-shards.txt"; then
        matched=1
    fi
    if [ -f "$dir/README.md" ] && grep -Eq "$anchor" "$dir/README.md"; then
        matched=1
    fi
    if [ "$matched" -ne 1 ]; then
        printf 'FAIL: receipt bundle %s missing strict version anchor matching /%s/\n' "$dir" "$anchor" >&2
        return 1
    fi
}

verify_verdict_schema_file() {
    local file="$1"
    local want_sha="$2"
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
        PASS|FAIL|TIMEOUT|NOT_RUN) ;;
        *)
            printf 'FAIL: %s missing valid verdict (PASS|FAIL|TIMEOUT|NOT_RUN), got: "%s"\n' "$file" "$verdict" >&2
            return 1
            ;;
    esac

    if ! grep -Eq '^-?[0-9]+$' <<<"$exit_code"; then
        printf 'FAIL: %s missing integer exit_code, got: "%s"\n' "$file" "$exit_code" >&2
        return 1
    fi

    if [ -z "$device" ]; then
        printf 'FAIL: %s missing non-empty device field\n' "$file" >&2
        return 1
    fi

    if [ "$bin_sha" != "$want_sha" ]; then
        printf 'FAIL: %s apr_bin_sha256 mismatch (expected %s, got "%s")\n' "$file" "$want_sha" "$bin_sha" >&2
        return 1
    fi

    case "$verdict" in
        PASS)
            if [ "$exit_code" -ne 0 ]; then
                printf 'FAIL: %s verdict=PASS incompatible with exit_code=%s\n' "$file" "$exit_code" >&2
                return 1
            fi
            ;;
        TIMEOUT)
            if [ "$exit_code" -ne 124 ]; then
                printf 'FAIL: %s verdict=TIMEOUT requires exit_code=124, got %s\n' "$file" "$exit_code" >&2
                return 1
            fi
            ;;
        FAIL)
            if [ "$exit_code" -eq 0 ]; then
                printf 'FAIL: %s verdict=FAIL incompatible with exit_code=0\n' "$file" >&2
                return 1
            fi
            if ! grep -Eq '^https://github\.com/' <<<"$issue_url"; then
                printf 'FAIL: %s has verdict=FAIL without https://github.com/ issue_url\n' "$file" >&2
                return 1
            fi
            ;;
        NOT_RUN)
            if [ "$exit_code" -ne -1 ]; then
                printf 'FAIL: %s verdict=NOT_RUN requires exit_code=-1, got %s\n' "$file" "$exit_code" >&2
                return 1
            fi
            if ! grep -Eq '^https://github\.com/' <<<"$issue_url"; then
                printf 'FAIL: %s has verdict=NOT_RUN without https://github.com/ issue_url\n' "$file" >&2
                return 1
            fi
            ;;
    esac
}

verify_verdict_schema_dir() {
    local dir="$1"
    local want_sha="$2"
    local base=""
    local md=""
    local fail=0

    base="$(basename "$dir")"
    # Only the immutable legacy gx10-0.80.0 bundle is exempt from front-matter schema
    if [ "$base" = "gx10-0.80.0" ]; then
        return 0
    fi

    while IFS= read -r md; do
        [ "$(basename "$md")" = "README.md" ] && continue
        if ! verify_verdict_schema_file "$md" "$want_sha"; then
            fail=1
        fi
    done < <(find "$dir" -maxdepth 1 -type f -name '*.md' | sort)
    return "$fail"
}

verify_raw_stats_derivation() {
    local dir="$1"
    local raw_dir="$dir/raw"
    local stats=""
    local stem=""
    local smaps=""
    local out=""
    local derived=""
    local d_rss=""
    local d_anon=""
    local d_min=""
    local d_samples=""
    local d_out=""
    local s_rss=""
    local s_anon=""
    local s_min=""
    local s_samples=""
    local s_out=""
    local fail=0

    [ -d "$raw_dir" ] || return 0

    while IFS= read -r stats; do
        stem="$(basename "$stats" .stats)"
        smaps="$raw_dir/${stem}.smaps"
        out="$raw_dir/${stem}.out"
        if [ ! -f "$smaps" ]; then
            printf 'FAIL: missing raw smaps for %s: %s\n' "$stats" "$smaps" >&2
            fail=1
            continue
        fi
        if [ ! -f "$out" ]; then
            printf 'FAIL: missing raw out for %s: %s\n' "$stats" "$out" >&2
            fail=1
            continue
        fi

        if ! derived="$(awk '
            BEGIN { mr=0; ma=0; minv=999999999999; n=0; bad=0 }
            {
                r=0; a=0; av=0
                for (i=1; i<=NF; i++) {
                    if ($i ~ /^rss_kb=/) { sub(/^rss_kb=/, "", $i); r=$i+0 }
                    if ($i ~ /^anon_kb=/) { sub(/^anon_kb=/, "", $i); a=$i+0 }
                    if ($i ~ /^mem_avail_kb=/) { sub(/^mem_avail_kb=/, "", $i); av=$i+0 }
                }
                if (a > r) { bad=1 }
                if (r > mr) mr=r
                if (a > ma) ma=a
                if (av > 0 && av < minv) minv=av
                n++
            }
            END {
                if (bad) exit 1
                if (minv == 999999999999) minv=0
                printf "%d %d %d %d\n", mr, ma, minv, n
            }
        ' "$smaps")"; then
            printf 'FAIL: anon_kb > rss_kb violation in %s\n' "$smaps" >&2
            fail=1
            continue
        fi

        read -r d_rss d_anon d_min d_samples <<< "$derived"
        d_out="$(wc -c < "$out" | awk '{print $1}')"

        s_rss="$(awk -F= '/^max_smaps_rss_kb=/ {print $2}' "$stats")"
        s_anon="$(awk -F= '/^max_smaps_anon_kb=/ {print $2}' "$stats")"
        s_min="$(awk -F= '/^min_mem_avail_kb=/ {print $2}' "$stats")"
        s_samples="$(awk -F= '/^samples=/ {print $2}' "$stats")"
        s_out="$(awk -F= '/^out_bytes=/ {print $2}' "$stats")"

        if [ "$d_rss" != "$s_rss" ] || [ "$d_anon" != "$s_anon" ] || [ "$d_min" != "$s_min" ] || \
           [ "$d_samples" != "$s_samples" ] || [ "$d_out" != "$s_out" ]; then
            printf 'FAIL: %s disagrees with raw smaps/out (derived rss=%s anon=%s min=%s n=%s out=%s vs stats %s %s %s %s %s)\n' \
                "$stats" "$d_rss" "$d_anon" "$d_min" "$d_samples" "$d_out" \
                "$s_rss" "$s_anon" "$s_min" "$s_samples" "$s_out" >&2
            fail=1
        fi
    done < <(find "$raw_dir" -maxdepth 1 -type f -name '*.stats' | sort)

    return "$fail"
}

format_mem_kb() {
    local kb="$1"
    awk -v k="$kb" 'BEGIN {
        if (k >= 1048576) {
            printf "%.2f GiB", k / 1048576.0
        } else {
            printf "%.2f MiB", k / 1024.0
        }
    }'
}

verify_summary_row() {
    local dir="$1"
    local table="$2"
    local row_pat="$3"
    local stats_name="$4"
    local receipt_md="$5"
    local stats="$dir/raw/${stats_name}.stats"
    local receipt="$dir/${receipt_md}"
    local row=""
    local s_rc=""
    local s_ms=""
    local s_rss=""
    local s_min=""
    local r_verdict=""
    local r_rc=""
    local exp_sec=""
    local exp_rss=""
    local exp_min=""

    [ -f "$stats" ] && [ -f "$receipt" ] || {
        printf 'FAIL: missing stats %s or receipt %s for summary cross-check\n' "$stats" "$receipt" >&2
        return 1
    }

    row="$(grep -F "$row_pat" "$table" | head -n 1 || true)"
    if [ -z "$row" ]; then
        printf 'FAIL: summary table %s missing expected row "%s"\n' "$table" "$row_pat" >&2
        return 1
    fi

    s_rc="$(awk -F= '/^exit_code=/ {print $2}' "$stats")"
    s_ms="$(awk -F= '/^elapsed_ms=/ {print $2}' "$stats")"
    s_rss="$(awk -F= '/^max_smaps_rss_kb=/ {print $2}' "$stats")"
    s_min="$(awk -F= '/^min_mem_avail_kb=/ {print $2}' "$stats")"

    r_verdict="$(awk '/^verdict:[[:space:]]*/ {sub(/^verdict:[[:space:]]*/, ""); print; exit}' "$receipt")"
    r_rc="$(awk '/^exit_code:[[:space:]]*/ {sub(/^exit_code:[[:space:]]*/, ""); print; exit}' "$receipt")"

    if [ "$s_rc" != "$r_rc" ]; then
        printf 'FAIL: %s exit_code=%s disagrees with %s exit_code=%s\n' "$stats" "$s_rc" "$receipt" "$r_rc" >&2
        return 1
    fi

    exp_sec="$(awk -v ms="$s_ms" 'BEGIN { printf "%.2f s", ms / 1000.0 }')"
    exp_rss="$(format_mem_kb "$s_rss")"
    exp_min="$(awk -v k="$s_min" 'BEGIN { printf "%.2f GiB", k / 1048576.0 }')"

    if ! grep -Fq "| \`$r_verdict\` | \`$r_rc\` | \`$exp_sec\` |" <<<"$row"; then
        printf 'FAIL: summary row "%s" verdict/rc/wall does not match (%s, rc=%s, %s)\n' "$row_pat" "$r_verdict" "$r_rc" "$exp_sec" >&2
        return 1
    fi
    if ! grep -Fq "$exp_rss" <<<"$row"; then
        printf 'FAIL: summary row "%s" RSS does not match derived %s\n' "$row_pat" "$exp_rss" >&2
        return 1
    fi
    if ! grep -Fq "\`$exp_min\`" <<<"$row"; then
        printf 'FAIL: summary row "%s" Min MemAvailable does not match derived %s\n' "$row_pat" "$exp_min" >&2
        return 1
    fi
}

verify_summary_table_derivation() {
    local dir="$1"
    local table="$dir/measured-summary-table.md"
    local fail=0

    [ -f "$table" ] && [ -d "$dir/raw" ] || return 0

    verify_summary_row "$dir" "$table" '`apr inspect "$Q4" --json`' "inspect-ud-q4km" "part2a-inspect-tensors-uma.md" || fail=1
    verify_summary_row "$dir" "$table" '`apr tensors "$Q4" --limit 20 --json`' "tensors-ud-q4km" "part2a-inspect-tensors-uma.md" || fail=1
    verify_summary_row "$dir" "$table" '`apr finetune --plan --method qlora --model-size 35B --vram 128`' "finetune-plan" "part2h-finetune-plan.md" || fail=1
    verify_summary_row "$dir" "$table" '`apr finetune --method qlora --data qlora-tiny.jsonl` (60s)' "finetune-exec" "part2h-finetune-exec.md" || fail=1
    verify_summary_row "$dir" "$table" '`apr quantize --plan --scheme q4k`' "quantize-plan" "part2i-quantize-plan.md" || fail=1
    verify_summary_row "$dir" "$table" '`apr quantize "$Q8" --scheme q4k` (180s)' "quantize-exec-q8" "part2i-quantize-exec-q8.md" || fail=1
    verify_summary_row "$dir" "$table" '`apr run --gpu` (`UD-Q4_K_M`)' "run-cuda" "part2b-run-cuda.md" || fail=1
    verify_summary_row "$dir" "$table" '`apr run --no-gpu` (`UD-Q4_K_M`, `Q8_0`, `--logprobs`)' "run-cpu" "part2b-run-cpu.md" || fail=1
    verify_summary_row "$dir" "$table" '`apr eval` (`UD-Q4_K_M` 2-shard)' "eval-cpu" "part2e-eval.md" || fail=1
    verify_summary_row "$dir" "$table" '`apr serve run` (`UD-Q4_K_M` 2-shard)' "serve-cpu" "part2f-serve-run.md" || fail=1
    verify_summary_row "$dir" "$table" '`apr bench --no-gpu` (`UD-Q4_K_M` 2-shard)' "bench-cpu" "part2g-bench.md" || fail=1

    return "$fail"
}

verify_redactions() {
    local repo_root="$1"
    local base_ref="$2"
    local pin="$3"
    local list="$repo_root/$REDACTIONS"
    local old="" new="" why="" rel="" base_hash="" cur_hash="" fail=0

    if [ -n "$pin" ] && ! printf '%s  %s\n' "$pin" "$list" | sha256sum -c --status - 2>/dev/null; then
        printf 'FAIL: %s is missing or is not the list pinned in this check\n' "$REDACTIONS" >&2
        return 1
    fi
    [ -f "$list" ] || return 0

    while read -r old new why rel; do
        case "$old" in "" | \#*) continue ;; esac
        cur_hash="$(sha256sum "$repo_root/$rel" 2>/dev/null | awk '{print $1}')"
        base_hash="$(git -C "$repo_root" show "${base_ref}:${rel}" 2>/dev/null | sha256sum | awk '{print $1}')"
        if [ "$why" != "redacted" ] || [ "$cur_hash" != "$new" ]; then
            printf 'FAIL: listed redaction no longer matches: %s\n' "$rel" >&2
            fail=1
        elif [ "$base_hash" != "$old" ] && [ "$base_hash" != "$new" ]; then
            printf 'FAIL: listed redaction names the wrong old digest: %s\n' "$rel" >&2
            fail=1
        fi
    done < "$list"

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
        printf 'FAIL: immutability base ref "%s" cannot be resolved in %s (fail-closed)\n' "$base_ref" "$repo_root" >&2
        return 1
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
        if [ "$base_hash" != "$cur_hash" ] &&
            ! grep -Fxq "$base_hash $cur_hash redacted $rel" "$repo_root/$REDACTIONS" 2>/dev/null; then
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
    local pin="${4:-}"
    local dirs=0
    local fail=0
    local current=0 version="" bin_sha=""
    local subdir=""
    local manifest=""

    if [ ! -d "$root" ]; then
        printf 'FAIL: receipts directory not found: %s\n' "$root" >&2
        return 1
    fi

    while IFS= read -r subdir; do
        [ -z "$subdir" ] && continue
        dirs=$((dirs + 1))
        manifest="$subdir/SHA256SUMS"
        if [ ! -f "$manifest" ]; then
            printf 'FAIL: unhashed receipt bundle directory (missing SHA256SUMS): %s\n' "$subdir" >&2
            fail=1
            continue
        fi
        if ! verify_manifest_bijection "$subdir" "$manifest"; then
            fail=1
        fi
        if ! version="$(version_of_bundle "$(basename "$subdir")")" || ! bin_sha="$(apr_bin_sha256_of "$version")"; then
            printf 'FAIL: receipt bundle %s names no release that this check pins\n' "$subdir" >&2
            fail=1
            continue
        fi
        if [ "$version" = "$CURRENT_VERSION" ]; then
            current=1
        fi
        if [ ! -f "$subdir/README.md" ]; then
            printf 'FAIL: missing provenance README.md in %s\n' "$subdir" >&2
            fail=1
        elif ! grep -Fq "$version" "$subdir/README.md"; then
            printf 'FAIL: receipt README.md in %s does not record apr %s\n' "$subdir" "$version" >&2
            fail=1
        fi
        if ! verify_version_anchor "$subdir" "$version"; then
            fail=1
        fi
        if ! verify_verdict_schema_dir "$subdir" "$bin_sha"; then
            fail=1
        fi
        if ! verify_raw_stats_derivation "$subdir"; then
            fail=1
        fi
        if ! verify_summary_table_derivation "$subdir"; then
            fail=1
        fi
    done < <(find "$root" -mindepth 1 -maxdepth 1 -type d | sort)

    if [ "$dirs" -eq 0 ]; then
        printf 'FAIL: anti-vacuity — zero receipt bundle directories found in %s\n' "$root" >&2
        return 1
    fi

    if [ "$current" -ne 1 ]; then
        printf 'FAIL: no receipt bundle for the release in APR_VERSION (%s)\n' "$CURRENT_VERSION" >&2
        fail=1
    fi

    if [ -n "$base_ref" ]; then
        if ! verify_legacy_immutability "$repo_root" "$base_ref"; then
            fail=1
        fi
        if ! verify_redactions "$repo_root" "$base_ref" "$pin"; then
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
    local zero_sha="0000000000000000000000000000000000000000000000000000000000000000"

    local PIN_VERSION="0.80.0" PIN_APR_BIN_SHA256="" CURRENT_VERSION="0.80.0"
    PIN_APR_BIN_SHA256="$(apr_bin_sha256_of "$PIN_VERSION")"
    tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/q4be-rcpt.XXXXXX")"

    # 1. Anti-vacuity: empty receipts dir rejected
    mkdir -p "$tmpdir/empty"
    if check_receipts "$tmpdir/empty" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: empty receipts dir was not rejected\n' >&2
        rc=1
    fi

    # 2. Tampered file rejected
    mkdir -p "$tmpdir/tampered/gx10-0.80.0"
    printf 'apr=apr %s (0c936fc7e)\n' "$PIN_VERSION" > "$tmpdir/tampered/gx10-0.80.0/README.md"
    printf 'original\n' > "$tmpdir/tampered/gx10-0.80.0/data.tsv"
    write_bundle_sums "$tmpdir/tampered/gx10-0.80.0"
    printf 'tampered\n' > "$tmpdir/tampered/gx10-0.80.0/data.tsv"
    if check_receipts "$tmpdir/tampered" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: tampered receipt was not rejected\n' >&2
        rc=1
    fi

    # 3. Bijection: unlisted file rejected
    mkdir -p "$tmpdir/unlisted/gx10-0.80.0"
    printf 'apr=apr %s (0c936fc7e)\n' "$PIN_VERSION" > "$tmpdir/unlisted/gx10-0.80.0/README.md"
    write_bundle_sums "$tmpdir/unlisted/gx10-0.80.0"
    printf 'sneaky\n' > "$tmpdir/unlisted/gx10-0.80.0/extra.txt"
    if check_receipts "$tmpdir/unlisted" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: unlisted file was not rejected\n' >&2
        rc=1
    fi

    # 4. Unhashed bundle dir rejected
    mkdir -p "$tmpdir/unhashed/fake-cuda"
    printf 'fake\n' > "$tmpdir/unhashed/fake-cuda/run.md"
    if check_receipts "$tmpdir/unhashed" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: unhashed bundle dir was not rejected\n' >&2
        rc=1
    fi

    # 5. Non--real bundle dir STILL subject to verdict schema
    mkdir -p "$tmpdir/nonreal/gx10-0.80.0-extra"
    printf 'apr=apr %s (0c936fc7e)\n' "$PIN_VERSION" > "$tmpdir/nonreal/gx10-0.80.0-extra/README.md"
    printf 'no front matter\n' > "$tmpdir/nonreal/gx10-0.80.0-extra/run.md"
    write_bundle_sums "$tmpdir/nonreal/gx10-0.80.0-extra"
    if check_receipts "$tmpdir/nonreal" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: non--real bundle dir bypassed verdict schema\n' >&2
        rc=1
    fi

    # 6. Verdict/exit-code contradiction rejected
    mkdir -p "$tmpdir/badpass/gx10-0.80.0-real"
    printf 'apr=apr %s (0c936fc7e)\n' "$PIN_VERSION" > "$tmpdir/badpass/gx10-0.80.0-real/README.md"
    printf 'verdict: PASS\nexit_code: 124\ndevice: cpu\napr_bin_sha256: %s\n' "$PIN_APR_BIN_SHA256" \
        > "$tmpdir/badpass/gx10-0.80.0-real/bad.md"
    write_bundle_sums "$tmpdir/badpass/gx10-0.80.0-real"
    if check_receipts "$tmpdir/badpass" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: verdict=PASS with exit_code=124 was not rejected\n' >&2
        rc=1
    fi

    # 7. Zeroed apr_bin_sha256 rejected
    mkdir -p "$tmpdir/badsha/gx10-0.80.0-real"
    printf 'apr=apr %s (0c936fc7e)\n' "$PIN_VERSION" > "$tmpdir/badsha/gx10-0.80.0-real/README.md"
    printf 'verdict: PASS\nexit_code: 0\ndevice: cpu\napr_bin_sha256: %s\n' "$zero_sha" \
        > "$tmpdir/badsha/gx10-0.80.0-real/bad.md"
    write_bundle_sums "$tmpdir/badsha/gx10-0.80.0-real"
    if check_receipts "$tmpdir/badsha" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: zeroed apr_bin_sha256 was not rejected\n' >&2
        rc=1
    fi

    # 8. Tampered raw/*.stats vs raw/*.smaps rejected (max_smaps_rss_kb=1)
    mkdir -p "$tmpdir/badstats/gx10-0.80.0-real/raw"
    printf 'apr=apr %s (0c936fc7e)\n' "$PIN_VERSION" > "$tmpdir/badstats/gx10-0.80.0-real/README.md"
    printf '10.0 rss_kb=1000 anon_kb=900 mem_avail_kb=50000\n' > "$tmpdir/badstats/gx10-0.80.0-real/raw/x.smaps"
    printf 'ok\n' > "$tmpdir/badstats/gx10-0.80.0-real/raw/x.out"
    printf 'max_smaps_rss_kb=1\nmax_smaps_anon_kb=900\nmin_mem_avail_kb=50000\nsamples=1\nout_bytes=3\n' \
        > "$tmpdir/badstats/gx10-0.80.0-real/raw/x.stats"
    write_bundle_sums "$tmpdir/badstats/gx10-0.80.0-real"
    if check_receipts "$tmpdir/badstats" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: tampered raw/*.stats was not rejected\n' >&2
        rc=1
    fi

    # 9. anon_kb > rss_kb in raw/*.smaps rejected
    mkdir -p "$tmpdir/badanon/gx10-0.80.0-real/raw"
    printf 'apr=apr %s (0c936fc7e)\n' "$PIN_VERSION" > "$tmpdir/badanon/gx10-0.80.0-real/README.md"
    printf '10.0 rss_kb=500 anon_kb=900 mem_avail_kb=50000\n' > "$tmpdir/badanon/gx10-0.80.0-real/raw/x.smaps"
    printf 'ok\n' > "$tmpdir/badanon/gx10-0.80.0-real/raw/x.out"
    printf 'max_smaps_rss_kb=500\nmax_smaps_anon_kb=900\nmin_mem_avail_kb=50000\nsamples=1\nout_bytes=3\n' \
        > "$tmpdir/badanon/gx10-0.80.0-real/raw/x.stats"
    write_bundle_sums "$tmpdir/badanon/gx10-0.80.0-real"
    if check_receipts "$tmpdir/badanon" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: anon_kb > rss_kb was not rejected\n' >&2
        rc=1
    fi

    # 10. Immutability + fail-closed missing ref
    mkdir -p "$tmpdir/immut/evidence/receipts/gx10-0.80.0"
    (
        cd "$tmpdir/immut"
        git init -q -b main
        git config user.email "test@paiml.com"
        git config user.name "Test"
        printf 'apr=apr %s (0c936fc7e)\n' "$PIN_VERSION" > evidence/receipts/gx10-0.80.0/README.md
        printf 'host=gb10-host\napr=apr %s (0c936fc7e)\n' "$PIN_VERSION" > evidence/receipts/gx10-0.80.0/host-and-shards.txt
        write_bundle_sums "$tmpdir/immut/evidence/receipts/gx10-0.80.0"
        git add .
        git commit --no-verify -q -m "base"
        git update-ref refs/remotes/origin/main HEAD
        printf 'host=gb10-host\napr=apr %s (0c936fc7e)\nedited\n' "$PIN_VERSION" > evidence/receipts/gx10-0.80.0/host-and-shards.txt
        write_bundle_sums "$tmpdir/immut/evidence/receipts/gx10-0.80.0"
    )
    if check_receipts "$tmpdir/immut/evidence/receipts" "$tmpdir/immut" "origin/main" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: edited+rehashed legacy receipt was not rejected\n' >&2
        rc=1
    fi
    if check_receipts "$tmpdir/immut/evidence/receipts" "$tmpdir/immut" "origin/does-not-exist" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: missing immutability base ref was not rejected fail-closed\n' >&2
        rc=1
    fi

    # 10b. The same edit passes once listed; a list off its pin and a stale pair are rejected
    local rel="evidence/receipts/gx10-0.80.0/host-and-shards.txt"
    local run=("$tmpdir/immut/evidence/receipts" "$tmpdir/immut" "origin/main")
    local old="" new="" pin=""
    old="$(git -C "$tmpdir/immut" show "origin/main:$rel" | sha256sum | awk '{print $1}')"
    new="$(sha256sum "$tmpdir/immut/$rel" | awk '{print $1}')"
    printf '%s %s redacted %s\n' "$old" "$new" "$rel" > "$tmpdir/immut/$REDACTIONS"
    pin="$(sha256sum "$tmpdir/immut/$REDACTIONS" | awk '{print $1}')"
    if ! check_receipts "${run[@]}" "$pin" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: listed redaction was rejected\n' >&2
        rc=1
    fi
    if check_receipts "${run[@]}" "$zero_sha" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: a list off its pinned digest was not rejected\n' >&2
        rc=1
    fi
    git -C "$tmpdir/immut" checkout -q origin/main -- evidence
    if check_receipts "${run[@]}" "$pin" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: a listed pair that no longer matches was not rejected\n' >&2
        rc=1
    fi

    # 11. Valid bundle with consistent raw stats/smaps/out accepted
    mkdir -p "$tmpdir/good/gx10-0.80.0-real/raw"
    printf 'apr=apr %s (0c936fc7e)\n' "$PIN_VERSION" > "$tmpdir/good/gx10-0.80.0-real/README.md"
    printf 'verdict: PASS\nexit_code: 0\ndevice: cpu\napr_bin_sha256: %s\n' "$PIN_APR_BIN_SHA256" \
        > "$tmpdir/good/gx10-0.80.0-real/cpu-run.md"
    printf '10.0 rss_kb=1000 anon_kb=900 mem_avail_kb=50000\n' > "$tmpdir/good/gx10-0.80.0-real/raw/x.smaps"
    printf 'ok\n' > "$tmpdir/good/gx10-0.80.0-real/raw/x.out"
    printf 'max_smaps_rss_kb=1000\nmax_smaps_anon_kb=900\nmin_mem_avail_kb=50000\nsamples=1\nout_bytes=3\n' \
        > "$tmpdir/good/gx10-0.80.0-real/raw/x.stats"
    write_bundle_sums "$tmpdir/good/gx10-0.80.0-real"
    if ! check_receipts "$tmpdir/good" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: valid receipt bundle was rejected\n' >&2
        rc=1
    fi

    # 12. No bundle for the release in APR_VERSION, or a release with no pinned binary
    CURRENT_VERSION="0.82.0"
    if check_receipts "$tmpdir/good" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: no bundle for the release in APR_VERSION was accepted\n' >&2
        rc=1
    fi
    CURRENT_VERSION="9.9.9"
    mkdir -p "$tmpdir/unpinned/apr-9.9.9"
    printf 'apr=apr 9.9.9 (x)\n' > "$tmpdir/unpinned/apr-9.9.9/README.md"
    write_bundle_sums "$tmpdir/unpinned/apr-9.9.9"
    if check_receipts "$tmpdir/unpinned" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: a release with no pinned binary was accepted\n' >&2
        rc=1
    fi

    # 13. A new bundle is held to its folder's release and that release's binary
    local cur="$tmpdir/cur/apr-0.82.0"
    local run_md='verdict: PASS\nexit_code: 0\ndevice: cpu\napr_bin_sha256: %s\n'
    CURRENT_VERSION="0.82.0"
    mkdir -p "$cur"
    printf 'apr=apr 0.82.0 (5073d36b5)\n' > "$cur/README.md"
    # shellcheck disable=SC2059
    printf "$run_md" "$(apr_bin_sha256_of 0.82.0)" > "$cur/run.md"
    write_bundle_sums "$cur"
    if ! check_receipts "$tmpdir/cur" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: a bundle of the current release was rejected\n' >&2
        rc=1
    fi
    # shellcheck disable=SC2059
    printf "$run_md" "$PIN_APR_BIN_SHA256" > "$cur/run.md"
    write_bundle_sums "$cur"
    if check_receipts "$tmpdir/cur" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: the binary of another release was accepted\n' >&2
        rc=1
    fi
    printf 'apr=apr %s (0c936fc7e)\n' "$PIN_VERSION" > "$cur/README.md"
    # shellcheck disable=SC2059
    printf "$run_md" "$(apr_bin_sha256_of 0.82.0)" > "$cur/run.md"
    write_bundle_sums "$cur"
    if check_receipts "$tmpdir/cur" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: an anchor naming another release than the folder was accepted\n' >&2
        rc=1
    fi

    # 14. One fault at a time, starting from the good bundle of case 13
    printf 'Receipts of apr 0.82.0.\napr=apr 0.80.0 (0c936fc7e)\n' > "$cur/README.md"
    # shellcheck disable=SC2059
    printf "$run_md" "$(apr_bin_sha256_of 0.82.0)" > "$cur/run.md"
    write_bundle_sums "$cur"
    if check_receipts "$tmpdir/cur" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: only the release in the anchor was wrong and it passed\n' >&2
        rc=1
    fi
    printf 'apr=apr 0.82.0 (5073d36b5)\n' > "$cur/README.md"
    printf 'verdict: PASS\nexit_code: 0\ndevice: cpu\n' > "$cur/run.md"
    write_bundle_sums "$cur"
    if check_receipts "$tmpdir/cur" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: a receipt without its apr_bin_sha256 line was accepted\n' >&2
        rc=1
    fi
    # shellcheck disable=SC2059
    printf "$run_md" "$(apr_bin_sha256_of 0.82.0)" > "$cur/run.md"
    write_bundle_sums "$cur"
    local next="$tmpdir/cur/apr-9.9.9"
    mkdir -p "$next"
    printf 'apr=apr 9.9.9 (x)\n' > "$next/README.md"
    write_bundle_sums "$next"
    if check_receipts "$tmpdir/cur" "" "" >/dev/null 2>&1; then
        printf 'SELF-TEST FAIL: a release with no digest line in this check was accepted\n' >&2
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
            CURRENT_VERSION="$(cat APR_VERSION)"
            check_receipts "evidence/receipts" "." "origin/main" "$REDACTIONS_SHA256"
            ;;
        *)
            printf 'Unknown option: %s\n' "$1" >&2
            return 2
            ;;
    esac
}

main "$@"
