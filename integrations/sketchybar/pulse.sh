#!/bin/zsh
# Pulse for SketchyBar: shows the % of the AI closest to its limit, with its
# logo. Reads ~/Library/Application Support/Pulse/usage.json, written by
# Pulse (option "SketchyBar integration"), which then triggers the
# pulse_update event.
#
# Requires: jq.
#
# Overrides (environment variables, see sketchybarrc.example):
#   PULSE_COLOR_LOW   color below 50%           (default: green)
#   PULSE_COLOR_MID   color from 50 to 79%      (default: yellow)
#   PULSE_COLOR_HIGH  color from 80%            (default: red)
#   PULSE_COLOR_EMPTY color without data        (default: gray)
#   PULSE_ICON_STYLE  color (logo in its color, default) or white (white logo)
#   PULSE_ICON_SCALE  size of the 32 px logo    (default: 0.4, about 13 px)
#   PULSE_LIMIT       limit to show             (default: empty, the limit Pulse
#                     shows in its menu bar; or a limit id: five_hour, weekly…)

ITEM="${NAME:-pulse}"   # SketchyBar passes the item name in $NAME
SUPPORT="$HOME/Library/Application Support/Pulse"
FILE="$SUPPORT/usage.json"
ICONS="$SUPPORT/icons"

LOW="${PULSE_COLOR_LOW:-0xffa6e3a1}"
MID="${PULSE_COLOR_MID:-0xfff9e2af}"
HIGH="${PULSE_COLOR_HIGH:-0xfff38ba8}"
EMPTY="${PULSE_COLOR_EMPTY:-0xff7f849c}"
STYLE="${PULSE_ICON_STYLE:-color}"
SCALE="${PULSE_ICON_SCALE:-0.4}"
LIMIT="${PULSE_LIMIT:-}"

# The logo of AI <id> (white variant if requested), else Pulse's logo,
# else nothing. Pulse writes these files when it launches.
logo_for() {
  local CANDIDATES=("$ICONS/$1.png")
  [ "$STYLE" = "white" ] && CANDIDATES=("$ICONS/$1-white.png" "${CANDIDATES[@]}")
  for f in "${CANDIDATES[@]}" "$ICONS/pulse.png"; do
    [ -f "$f" ] && { echo "$f"; return; }
  done
}

set_logo() {
  local LOGO=$(logo_for "$1")
  if [ -n "$LOGO" ]; then
    sketchybar --set "$ITEM" icon.background.image="$LOGO" \
      icon.background.image.scale="$SCALE" icon.background.drawing=on
  else
    sketchybar --set "$ITEM" icon.background.drawing=off
  fi
}

# No jq, no file, unreadable file or no AI: "—".
if ! command -v jq >/dev/null || ! jq -e '.providers | length > 0' "$FILE" >/dev/null 2>&1; then
  set_logo pulse
  sketchybar --set "$ITEM" label="—" label.color="$EMPTY"
  exit 0
fi

# Each AI's %: the limit named by PULSE_LIMIT if it has one, else its main
# limit (percent, the one Pulse shows in its menu bar). Then the AI with the
# highest %: its id and its % (integer).
read -r ID PCT <<< "$(jq -r --arg limit "$LIMIT" '
  .providers
  | map(. + { value: ((if $limit == "" then empty else (.limits // [])[] | select(.id == $limit) | .percent end) // .percent) })
  | max_by(.value) | "\(.id) \(.value | floor)"' "$FILE")"

if   [ "$PCT" -ge 80 ]; then COLOR="$HIGH"
elif [ "$PCT" -ge 50 ]; then COLOR="$MID"
else                         COLOR="$LOW"; fi

set_logo "$ID"
sketchybar --set "$ITEM" label="${PCT}%" label.color="$COLOR"
