#!/usr/bin/env bash
# Build the multi-line body used by SystemStatsNotifier.qml over KDE Connect.
# Usage: system-stats-payload.sh <cpu%> <gpu%> <ram%> <tempC|na>
set -u

cpu=${1:-0}
gpu=${2:-0}
ram=${3:-0}
temp=${4:-na}

bar() {
    local pct=$1 filled i out=""
    filled=$(( (pct * 10 + 50) / 100 ))
    (( filled < 0 )) && filled=0
    (( filled > 10 )) && filled=10
    for (( i = 0; i < 10; i++ )); do
        if (( i < filled )); then out+="█"; else out+="░"; fi
    done
    printf '%s' "$out"
}

human() {
    awk -v s="${1:-0}" 'BEGIN {
        if (s >= 3600) printf "%dh%dm", int(s/3600), int((s%3600)/60)
        else if (s >= 60) printf "%dm", int(s/60)
        else printf "%ds", int(s)
    }'
}

if [[ -z "$temp" || "$temp" == "na" || "$temp" == "0" ]]; then
    temp_text="N/A"
else
    temp_text="${temp}°C"
fi

printf 'CPU %s %s%%  GPU %s %s%%\n' "$(bar "$cpu")" "$cpu" "$(bar "$gpu")" "$gpu"
printf 'RAM %s %s%%  TEMP %s\n' "$(bar "$ram")" "$ram" "$temp_text"

printf '────────────────────\n'
printf 'TOP 5 RAM\n'
ps -eo comm=,rss= --sort=-rss 2>/dev/null | head -5 |
    awk '{ printf "%d  %-15s %5dM\n", NR, substr($1, 1, 15), int($2/1024) }'

api="http://127.0.0.1:5600/api/0"
buckets=$(curl -fsS --max-time 2 "$api/buckets" 2>/dev/null || true)

if [[ -n "$buckets" ]] && command -v jq >/dev/null 2>&1; then
    win_bucket=$(printf '%s' "$buckets" | jq -r 'to_entries[] | select(.value.type == "currentwindow") | .key' | head -1)
    afk_bucket=$(printf '%s' "$buckets" | jq -r 'to_entries[] | select(.value.type == "afkstatus") | .key' | head -1)
    in_bucket=$(printf '%s' "$buckets" | jq -r 'to_entries[] | select(.value.type == "os.hid.input") | .key' | head -1)

    printf '────────────────────\n'
    printf 'ACTIVITYWATCH\n'

    if [[ -n "$win_bucket" ]]; then
        win=$(curl -fsS --max-time 2 "$api/buckets/$win_bucket/events?limit=1" 2>/dev/null |
            jq -r '.[0] | "\(.data.app // "?") — \(.data.title // "") [\(.duration // 0 | floor)s]"' 2>/dev/null || true)
        [[ -n "$win" && "$win" != "null" ]] && printf 'NOW  %s\n' "$win"
    fi

    if [[ -n "$afk_bucket" ]]; then
        afk=$(curl -fsS --max-time 2 "$api/buckets/$afk_bucket/events?limit=1" 2>/dev/null |
            jq -r '.[0] | "\(.data.status // "?") \(.duration // 0 | floor)"' 2>/dev/null || true)
        if [[ -n "$afk" && "$afk" != "null" ]]; then
            status=${afk%% *}; secs=${afk##* }
            if [[ "$status" == "afk" ]]; then printf 'AWAY %s\n' "$(human "$secs")"
            else printf 'ACTIVE %s\n' "$(human "$secs")"; fi
        fi
    fi

    if [[ -n "$in_bucket" ]]; then
        since=$(date -u -d '-5 minutes' +%Y-%m-%dT%H:%M:%SZ)
        clicks=$(curl -fsS --max-time 2 "$api/buckets/$in_bucket/events?limit=500" 2>/dev/null |
            jq --arg since "$since" '[.[] | select(.timestamp[0:19] >= $since[0:19]) |
                ((.data.clicks // 0) + (.data.presses // 0))] | add // 0' 2>/dev/null || true)
        [[ -n "$clicks" ]] && printf 'INPUT %s clicks/keys (5m)\n' "$clicks"
    fi
else
    printf '────────────────────\n'
    printf 'ACTIVITYWATCH offline\n'
fi
