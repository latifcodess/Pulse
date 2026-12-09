#!/bin/zsh
# Click on the Pulse item: opens (or closes) the Pulse panel right under the
# item, with the link pulse://show?x=<center of the item>&y=<bottom of the bar>.

ITEM="${NAME:-pulse}"   # SketchyBar passes the item name in $NAME
RECT=$(sketchybar --query "$ITEM" | jq '.bounding_rects | to_entries[0].value')

if [ -z "$RECT" ] || [ "$RECT" = "null" ]; then
  open "pulse://show"   # unknown position: under the menu bar icon
  exit 0
fi

X=$(echo "$RECT" | jq '.origin[0] + .size[0] / 2 | floor')
Y=$(echo "$RECT" | jq '.origin[1] + .size[1] + 6 | floor')
open "pulse://show?x=$X&y=$Y"
