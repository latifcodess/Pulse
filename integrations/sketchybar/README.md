**🇬🇧 English** · [🇫🇷 Français](README.fr.md)

# Pulse for SketchyBar

Shows in [SketchyBar](https://github.com/FelixKratz/SketchyBar) the logo and % of the AI closest to its limit (the same limit as in Pulse's menu bar), colored green, yellow or red. A click opens the Pulse window right under the icon.

## Requirements

- Pulse, with **Settings › General › SketchyBar integration** turned on (on by default if SketchyBar is installed).
- [`jq`](https://jqlang.org): `brew install jq`.

## Install

1. Copy `pulse.sh` and `pulse_click.sh` to a folder of your choice, for example `~/.config/sketchybar/plugins/`, and make them executable:

   ```sh
   cp pulse.sh pulse_click.sh ~/.config/sketchybar/plugins/
   chmod +x ~/.config/sketchybar/plugins/pulse.sh ~/.config/sketchybar/plugins/pulse_click.sh
   ```

2. Paste the content of [`sketchybarrc.example`](sketchybarrc.example) into your `~/.config/sketchybar/sketchybarrc`, then adjust `PULSE_DIR` if you used another folder.
3. Reload: `sketchybar --reload`.

The item needs nothing from your config: no colors file, no font, no bracket. Default colors are set in `pulse.sh`.

## Settings

Write them before `pulse.sh` in `script=`, for example `script="PULSE_ICON_STYLE=white $PULSE_DIR/pulse.sh"`. An `export` in your `sketchybarrc` isn't enough: SketchyBar runs the script without it.

| Variable | Default | Role |
|---|---|---|
| `PULSE_COLOR_LOW` / `PULSE_COLOR_MID` / `PULSE_COLOR_HIGH` | green / yellow / red | Color of the % below 50%, from 50 to 79%, from 80% (`0xAARRGGBB`). |
| `PULSE_COLOR_EMPTY` | gray | Color of "—", when there's no data. |
| `PULSE_ICON_STYLE` | `color` | `color`: logo in its color; `white`: white logo. |
| `PULSE_ICON_SCALE` | `0.4` | Size of the 32 px logo (0.4 ≈ 13 px). Widen `icon.width` along with it. |
| `PULSE_LIMIT` | empty | The limit to show. Empty: the one Pulse shows in its menu bar. Otherwise a limit id: `five_hour`, `weekly`, `chat`… (list in the [main README](../../README.md#the-contract-between-pulse-and-sketchybar)); an AI without that limit uses its main limit. |

The item name is set once, in `PULSE_ITEM=pulse`: both scripts get it from SketchyBar (`$NAME`).

## What Pulse provides

The file `usage.json`, the `pulse_update` event, the logos in `icons/` and the `pulse://show` link are documented in the main README: [The contract between Pulse and SketchyBar](../../README.md#the-contract-between-pulse-and-sketchybar).
