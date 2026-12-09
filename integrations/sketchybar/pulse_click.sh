#!/bin/zsh
# Clic sur l'item Pulse : ouvre (ou ferme) le panneau de Pulse juste sous
# l'item, via le lien pulse://show?x=<centre de l'item>&y=<bas de la barre>.

ITEM="${NAME:-pulse}"   # SketchyBar fournit le nom de l'item dans $NAME
RECT=$(sketchybar --query "$ITEM" | jq '.bounding_rects | to_entries[0].value')

if [ -z "$RECT" ] || [ "$RECT" = "null" ]; then
  open "pulse://show"   # position inconnue : sous l'icône de la barre des menus
  exit 0
fi

X=$(echo "$RECT" | jq '.origin[0] + .size[0] / 2 | floor')
Y=$(echo "$RECT" | jq '.origin[1] + .size[1] + 6 | floor')
open "pulse://show?x=$X&y=$Y"
