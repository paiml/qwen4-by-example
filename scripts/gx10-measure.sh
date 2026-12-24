#!/usr/bin/env bash
set -euo pipefail

# Single-read 1 Hz /proc/<pid>/smaps_rollup + /proc/meminfo harness for the GB10 box.
# Guarantees Rss and Anonymous come from the SAME atomic smaps_rollup read (Anonymous <= Rss).
# Usage: scripts/gx10-measure.sh <name> <timeout_s> <out_dir> -- <cmd> [args...]

if [ "$#" -lt 5 ] || [ "$4" != "--" ]; then
    printf 'Usage: %s <name> <timeout_s> <out_dir> -- <cmd> [args...]\n' "$0" >&2
    exit 2
fi

NAME="$1"
TIMEOUT_S="$2"
OUT_DIR="$3"
shift 4

case "$NAME" in
    *[!/a-zA-Z0-9._-]* | *..* | /* | "")
        printf 'REFUSED invalid measurement name: %s\n' "$NAME" >&2
        exit 2
        ;;
esac
case "$OUT_DIR" in
    *..* | "")
        printf 'REFUSED unsafe output directory: %s\n' "$OUT_DIR" >&2
        exit 2
        ;;
esac

# bashrs disable-line=SEC010
mkdir -p -- "$OUT_DIR"
LOG="$OUT_DIR/${NAME}.out"
STATS="$OUT_DIR/${NAME}.stats"
SAMPLER="$OUT_DIR/${NAME}.smaps"
SCOPE="q4be-${NAME}-$$.scope"

MEM_AVAIL_BEFORE="$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)"
T0_CS="$(awk '{split($1,a,"."); print a[1]*100 + a[2]}' /proc/uptime)"

set +e
systemd-run --user --scope --unit="$SCOPE" -p MemoryAccounting=yes \
    bash -c '
        timeout_s="$1"; log="$2"; sampler="$3"; shift 3
        timeout "${timeout_s}s" "$@" >"$log" 2>&1 &
        cpid=$!
        : > "$sampler"
        while kill -0 "$cpid" 2>/dev/null; do
            target="$(pgrep -P "$cpid" 2>/dev/null | head -n 1 || echo "$cpid")"
            if [ -r "/proc/${target}/smaps_rollup" ]; then
                avail="$(awk "/^MemAvailable:/ {print \$2}" /proc/meminfo 2>/dev/null || echo 0)"
                read -r ts _ < /proc/uptime
                awk -v ts="$ts" -v avail="$avail" "
                    /^Rss:/ { rss = \$2 }
                    /^Anonymous:/ { anon = \$2 }
                    END {
                        if (rss != \"\") {
                            printf \"%s rss_kb=%s anon_kb=%s mem_avail_kb=%s\\n\", ts, rss+0, anon+0, avail+0
                        }
                    }
                " "/proc/${target}/smaps_rollup" >> "$sampler" 2>/dev/null || true
            fi
            sleep 1
        done
        wait "$cpid"
    ' _ "$TIMEOUT_S" "$LOG" "$SAMPLER" "$@"
RC=$?
set -e

T1_CS="$(awk '{split($1,a,"."); print a[1]*100 + a[2]}' /proc/uptime)"
ELAPSED_MS="$(((T1_CS - T0_CS) * 10))"
MEM_AVAIL_AFTER="$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)"

MAX_RSS="$(awk '{for(i=1;i<=NF;i++) if($i~/^rss_kb=/){sub(/^rss_kb=/,"",$i); if($i+0>m) m=$i+0}} END{print m+0}' "$SAMPLER")"
MAX_ANON="$(awk '{for(i=1;i<=NF;i++) if($i~/^anon_kb=/){sub(/^anon_kb=/,"",$i); if($i+0>m) m=$i+0}} END{print m+0}' "$SAMPLER")"
MIN_AVAIL="$(awk 'BEGIN{m=999999999999} {for(i=1;i<=NF;i++) if($i~/^mem_avail_kb=/){sub(/^mem_avail_kb=/,"",$i); if($i+0<m) m=$i+0}} END{if(m==999999999999) print 0; else print m}' "$SAMPLER")"
SAMPLES="$(wc -l < "$SAMPLER" | awk '{print $1}')"
OUT_BYTES="$(wc -c < "$LOG" | awk '{print $1}')"

{
    printf 'name=%s\n' "$NAME"
    printf 'exit_code=%d\n' "$RC"
    printf 'elapsed_ms=%d\n' "$ELAPSED_MS"
    printf 'mem_avail_before_kb=%s\n' "$MEM_AVAIL_BEFORE"
    printf 'mem_avail_after_kb=%s\n' "$MEM_AVAIL_AFTER"
    printf 'min_mem_avail_kb=%s\n' "$MIN_AVAIL"
    printf 'max_smaps_rss_kb=%s\n' "$MAX_RSS"
    printf 'max_smaps_anon_kb=%s\n' "$MAX_ANON"
    printf 'samples=%s\n' "$SAMPLES"
    printf 'out_bytes=%s\n' "$OUT_BYTES"
} > "$STATS"

# bashrs disable-line=SEC010
cat -- "$STATS"
