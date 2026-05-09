#!/usr/bin/env bash
# Claude Code status line script
# Reads JSON from stdin and outputs a formatted status line

input=$(cat)

# --- Model ---
model=$(echo "$input" | jq -r '.model.display_name // "Unknown"')

# --- Directory ---
cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // ""')
short_dir=$(basename "$cwd")

# --- Context window ---
used_pct=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
remaining_pct=$(echo "$input" | jq -r '.context_window.remaining_percentage // empty')
total_input=$(echo "$input" | jq -r '.context_window.total_input_tokens // empty')
total_output=$(echo "$input" | jq -r '.context_window.total_output_tokens // empty')
ctx_size=$(echo "$input" | jq -r '.context_window.context_window_size // empty')

# --- Rate limits ---
five_hr=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
seven_day=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')
five_hr_reset=$(echo "$input" | jq -r '.rate_limits.five_hour.resets_at // empty')

# --- Effort / Thinking ---
effort=$(echo "$input" | jq -r '.effort.level // empty')
thinking=$(echo "$input" | jq -r '.thinking.enabled // false')

# --- Vim mode ---
vim_mode=$(echo "$input" | jq -r '.vim.mode // empty')

# --- Build output ---

# Colors (ANSI, will appear dimmed in the status bar)
CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
RESET='\033[0m'

parts=()

# Directory + model
parts+=("$(printf "${CYAN}%s${RESET}" "$short_dir") $(printf "${BLUE}Model: %s${RESET}" "$model")")

# Context usage
if [ -n "$used_pct" ]; then
  used_int=$(printf '%.0f' "$used_pct")
  # Color-code by usage level
  if [ "$used_int" -ge 80 ]; then
    ctx_color="$RED"
  elif [ "$used_int" -ge 50 ]; then
    ctx_color="$YELLOW"
  else
    ctx_color="$GREEN"
  fi
  ctx_str="$(printf "${ctx_color}ctx:${used_int}%%${RESET}")"
  # Add token counts if available
  if [ -n "$total_input" ] && [ -n "$ctx_size" ]; then
    # Format as "123k/200k"
    used_k=$(echo "$total_input" | awk '{printf "%.0fk", $1/1000}')
    size_k=$(echo "$ctx_size" | awk '{printf "%.0fk", $1/1000}')
    ctx_str="$ctx_str $(printf "(${used_k}/${size_k})")"
  fi
  parts+=("$ctx_str")
fi

# Output tokens from last response
if [ -n "$total_output" ] && [ "$total_output" -gt 0 ]; then
  out_k=$(echo "$total_output" | awk '{if($1>=1000) printf "%.1fk", $1/1000; else printf "%d", $1}')
  parts+=("$(printf "Response:${out_k} Token")")
fi

# Rate limits
rate_str=""
if [ -n "$five_hr" ]; then
  five_int=$(printf '%.0f' "$five_hr")
  if [ "$five_int" -ge 80 ]; then rl_color="$RED"
  elif [ "$five_int" -ge 50 ]; then rl_color="$YELLOW"
  else rl_color="$GREEN"; fi
  rate_str="$(printf "${rl_color}5h:${five_int}%%${RESET}")"
fi
if [ -n "$seven_day" ]; then
  week_int=$(printf '%.0f' "$seven_day")
  if [ "$week_int" -ge 80 ]; then rl_color="$RED"
  elif [ "$week_int" -ge 50 ]; then rl_color="$YELLOW"
  else rl_color="$GREEN"; fi
  [ -n "$rate_str" ] && rate_str="$rate_str "
  rate_str="${rate_str}$(printf "${rl_color}7d:${week_int}%%${RESET}")"
fi
# Countdown to 5-hour window reset
if [ -n "$five_hr_reset" ]; then
  now=$(date +%s)
  secs_left=$(( five_hr_reset - now ))
  if [ "$secs_left" -gt 0 ]; then
    hrs=$(( secs_left / 3600 ))
    mins=$(( (secs_left % 3600) / 60 ))
    if [ "$hrs" -gt 0 ]; then
      reset_str="reset:${hrs}h${mins}m"
    else
      reset_str="reset:${mins}m"
    fi
    [ -n "$rate_str" ] && rate_str="$rate_str "
    rate_str="${rate_str}$(printf "${CYAN}%s${RESET}" "$reset_str")"
  fi
fi
[ -n "$rate_str" ] && parts+=("$rate_str")

# Effort level
if [ -n "$effort" ]; then
  parts+=("$(printf "${YELLOW}effort:%s${RESET}" "$effort")")
fi

# Thinking
if [ "$thinking" = "true" ]; then
  parts+=("$(printf "${YELLOW}thinking${RESET}")")
fi

# Vim mode
if [ -n "$vim_mode" ]; then
  parts+=("$(printf "${GREEN}[%s]${RESET}" "$vim_mode")")
fi

# Join parts with separator
output=""
for part in "${parts[@]}"; do
  if [ -z "$output" ]; then
    output="$part"
  else
    output="$output | $part"
  fi
done

printf "%b\n" "$output"
