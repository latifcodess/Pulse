#!/bin/zsh
# Pulse pour SketchyBar : affiche le % de l'IA la plus proche de sa limite,
# avec son logo. Lit ~/Library/Application Support/Pulse/usage.json, écrit
# par Pulse (option « Intégration SketchyBar »), qui déclenche ensuite
# l'événement pulse_update.
#
# Dépendance : jq.
#
# Surcharges possibles (variables d'environnement, voir sketchybarrc.example) :
#   PULSE_COLOR_LOW   couleur sous 50 %          (défaut : vert)
#   PULSE_COLOR_MID   couleur de 50 à 79 %       (défaut : jaune)
#   PULSE_COLOR_HIGH  couleur à partir de 80 %   (défaut : rouge)
#   PULSE_COLOR_EMPTY couleur sans données       (défaut : gris)
#   PULSE_ICON_STYLE  color (logo dans sa couleur, défaut) ou white (logo blanc)
#   PULSE_ICON_SCALE  taille du logo de 32 px    (défaut : 0.4, soit ~13 px)

ITEM="${NAME:-pulse}"   # SketchyBar fournit le nom de l'item dans $NAME
SUPPORT="$HOME/Library/Application Support/Pulse"
FILE="$SUPPORT/usage.json"
ICONS="$SUPPORT/icons"

LOW="${PULSE_COLOR_LOW:-0xffa6e3a1}"
MID="${PULSE_COLOR_MID:-0xfff9e2af}"
HIGH="${PULSE_COLOR_HIGH:-0xfff38ba8}"
EMPTY="${PULSE_COLOR_EMPTY:-0xff7f849c}"
STYLE="${PULSE_ICON_STYLE:-color}"
SCALE="${PULSE_ICON_SCALE:-0.4}"

# Le logo de l'IA <id> (variante blanche si demandée), sinon celui de Pulse,
# sinon rien. Pulse écrit ces fichiers à son lancement.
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

# Pas de jq, pas de fichier, fichier illisible ou aucune IA : « — ».
if ! command -v jq >/dev/null || ! jq -e '.providers | length > 0' "$FILE" >/dev/null 2>&1; then
  set_logo pulse
  sketchybar --set "$ITEM" label="—" label.color="$EMPTY"
  exit 0
fi

# L'IA la plus proche de sa limite : son id et son % (entier).
read -r ID PCT <<< "$(jq -r '.providers | max_by(.percent) | "\(.id) \(.percent | floor)"' "$FILE")"

if   [ "$PCT" -ge 80 ]; then COLOR="$HIGH"
elif [ "$PCT" -ge 50 ]; then COLOR="$MID"
else                         COLOR="$LOW"; fi

set_logo "$ID"
sketchybar --set "$ITEM" label="${PCT}%" label.color="$COLOR"
