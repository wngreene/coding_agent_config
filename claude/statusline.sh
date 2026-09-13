#!/bin/bash
# Claude Code status line script.
# Receives JSON on stdin with session metadata.
# Usage leads the line: context-window bar/pct/tokens, then Claude.ai
# rate-limit usage (5h/7d/spend) when reported.
# Displays: <context bar> <pct>% (<used>k/<window>k) [usage] | <branch> | <model> | $<cost>

set -euo pipefail

json=$(cat)

dir=$(echo "$json" | jq -r '.workspace.current_dir // .cwd // ""')
branch=$(git -C "${dir:-$PWD}" --no-optional-locks rev-parse --abbrev-ref HEAD 2>/dev/null || basename "${dir:-$PWD}")

model=$(echo "$json" | jq -r '.model.display_name // "?"')
pct=$(echo "$json" | jq -r '.context_window.used_percentage // 0')
input_tokens=$(echo "$json" | jq -r '.context_window.total_input_tokens // empty')
window_size=$(echo "$json" | jq -r '.context_window.context_window_size // empty')
cost=$(echo "$json" | jq -r '.cost.total_cost_usd // 0')

five_hour=$(echo "$json" | jq -r '.rate_limits.five_hour.used_percentage // empty')
seven_day=$(echo "$json" | jq -r '.rate_limits.seven_day.used_percentage // empty')
spend=$(echo "$json" | jq -r '.rate_limits.spend_limit.used_percentage // empty')

# Build progress bar (10 chars wide) for context-window usage.
pct_int=$(printf '%.0f' "$pct")
filled=$(( pct_int / 10 ))
[ "$filled" -gt 10 ] && filled=10
[ "$filled" -lt 0 ] && filled=0
empty=$(( 10 - filled ))
bar=""
for ((i = 0; i < filled; i++)); do bar+="█"; done
for ((i = 0; i < empty; i++)); do bar+="░"; done

# Raw token count alongside the percentage, e.g. " (108k/200k)".
tokens_fmt=""
if [ -n "$input_tokens" ] && [ -n "$window_size" ]; then
  tokens_fmt=$(printf ' (%sk/%sk)' "$((input_tokens / 1000))" "$((window_size / 1000))")
fi

# Claude.ai subscription / gateway rate-limit usage, when the API reports it.
rate_parts=""
[ -n "$five_hour" ] && rate_parts="${rate_parts}5h:$(printf '%.0f' "$five_hour")% "
[ -n "$seven_day" ] && rate_parts="${rate_parts}7d:$(printf '%.0f' "$seven_day")% "
[ -n "$spend" ] && rate_parts="${rate_parts}spend:$(printf '%.0f' "$spend")% "
rate_segment=""
[ -n "$rate_parts" ] && rate_segment="  |  ${rate_parts% }"

# Format cost
cost_fmt=$(printf '$%.2f' "$cost")

echo "Context $bar ${pct_int}%${tokens_fmt}${rate_segment}  |  $branch  |  $model  |  $cost_fmt"
