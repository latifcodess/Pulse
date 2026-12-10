[🇬🇧 English](README.md) · **🇫🇷 Français**

# Pulse pour SketchyBar

Affiche dans [SketchyBar](https://github.com/FelixKratz/SketchyBar) le logo et le % de l'IA la plus proche de sa limite (la même limite que dans la barre des menus de Pulse), en vert, jaune ou rouge. Un clic ouvre la fenêtre de Pulse juste sous l'icône.

## Prérequis

- Pulse, avec **Réglages › Général › Intégration SketchyBar** activé (c'est le cas par défaut si SketchyBar est installé).
- [`jq`](https://jqlang.org) : `brew install jq`.

## Installation

1. Copiez `pulse.sh` et `pulse_click.sh` dans un dossier de votre choix, par exemple `~/.config/sketchybar/plugins/`, et rendez-les exécutables :

   ```sh
   cp pulse.sh pulse_click.sh ~/.config/sketchybar/plugins/
   chmod +x ~/.config/sketchybar/plugins/pulse.sh ~/.config/sketchybar/plugins/pulse_click.sh
   ```

2. Collez le contenu de [`sketchybarrc.example`](sketchybarrc.example) dans votre `~/.config/sketchybar/sketchybarrc`, puis adaptez `PULSE_DIR` si vous avez choisi un autre dossier. Ses commentaires sont en anglais ; les réglages sont décrits ci-dessous.
3. Rechargez : `sketchybar --reload`.

L'item ne dépend de rien dans votre configuration : ni fichier de couleurs, ni police, ni bracket. Les couleurs par défaut sont définies dans `pulse.sh`.

## Réglages

À écrire devant `pulse.sh` dans `script=`, par exemple `script="PULSE_ICON_STYLE=white $PULSE_DIR/pulse.sh"`. Un `export` dans votre `sketchybarrc` ne suffit pas : SketchyBar lance le script sans lui.

| Variable | Défaut | Rôle |
|---|---|---|
| `PULSE_COLOR_LOW` / `PULSE_COLOR_MID` / `PULSE_COLOR_HIGH` | vert / jaune / rouge | Couleur du % sous 50 %, de 50 à 79 %, à partir de 80 % (`0xAARRGGBB`). |
| `PULSE_COLOR_EMPTY` | gris | Couleur de « — », sans données. |
| `PULSE_ICON_STYLE` | `color` | `color` : logo dans sa couleur ; `white` : logo blanc. |
| `PULSE_ICON_SCALE` | `0.4` | Taille du logo de 32 px (0.4 ≈ 13 px). Élargissez `icon.width` en même temps. |
| `PULSE_LIMIT` | vide | La limite à afficher. Vide : celle que Pulse affiche dans sa barre des menus. Sinon un identifiant de limite : `five_hour`, `weekly`, `chat`… (liste dans le [README principal](../../README.fr.md#le-contrat-entre-pulse-et-sketchybar)) ; une IA sans cette limite utilise sa limite principale. |

Le nom de l'item se règle une seule fois, dans `PULSE_ITEM=pulse` : les deux scripts le reçoivent de SketchyBar (`$NAME`).

## Ce que Pulse fournit

Le fichier `usage.json`, l'événement `pulse_update`, les logos de `icons/` et le lien `pulse://show` sont décrits dans le README principal : [Le contrat entre Pulse et SketchyBar](../../README.fr.md#le-contrat-entre-pulse-et-sketchybar).
