# Wide Minimap – a bigger, rectangular minimap

*A G.A.M.M.A. / S.T.A.L.K.E.R. Anomaly 1.5.3 addon by Bert. Version 0.1.0.*

The HUD minimap becomes a bigger rectangle along the bottom edge of the screen, shaped like the
PDA. You set its size, how see-through it is, and where it sits.

- **A rectangle, not a circle.** In G.A.M.M.A. the map is clipped to a circle inside a square
  frame; here it fills a rectangle.
- **Bigger.** 22 % of the screen wide and 29 % high by default (about 420 × 310 px at 1080p),
  showing as much ahead of you as G.A.M.M.A.'s round map.
- **Your settings.** Width, height, opacity, left, centre or right, north up or turning with
  you, and a small compass in the corner.

## Requirements

- G.A.M.M.A., or Anomaly 1.5.3 with **modded exes** (DXML, and `ratio_mode` for a non-square map).
- **MCM** for options (works with defaults without it).

## Install

Install with Mod Organizer 2 like any addon (the archive has `gamedata/` at the root). It
replaces no file: the minimap's layout is changed with DXML when the game reads it, so it works
with vanilla, SquareDOV and G.A.M.M.A.'s Minimalist HUD, and Minimap Toggle keeps working.
Works on an existing save.

## MCM options

Changes show after you load a save (the game builds the minimap then).

| Option | Default |
|---|---|
| Wide minimap | on |
| Width (% of the screen width) | 22 (10–45) |
| Height (% of the screen height) | 29 (10–45) |
| Map opacity (%) | 80 (20–100) |
| Position on the bottom edge | right (left, centre, right) |
| North up | off (the map turns with you) |
| Small compass in the corner | on |

## How it works

`modxml_bwm_minimap.script` changes `ui\zone_map*.xml` as the game reads it: the map window
gets `rounded="0"` and `ratio_mode="1"`, its size and centre from `bwm_geom.script`, worked out
from the real screen size; the square frame picture behind it is left out (the engine always
draws it square); the compass, clock and counter are moved inside the rectangle.

## Known limits

- Not yet tested in a running game.
- No zoom setting. The game zooms the map with its width, so the distance shown left to right
  stays the same: a wider map is bigger, not wider in area. A taller map shows more ahead.
- A big map in the bottom right may cover other HUD elements; move it in MCM.

## Uninstall

Remove the addon. Nothing is stored in your save.
