# Wide Minimap – design

Approved by the owner on 2026-12-13 ("Create the minimap mod. I want a bigger rectangle in the
lower part of the screen. I want to be able to adjust the size and the transparency.").

## Why
In G.A.M.M.A. the minimap is small and its map is clipped to a circle inside SquareDOV's square
frame (G.A.M.M.A. Minimalist HUD's `zone_map_16.xml` has no `rounded="0"`, and the engine
defaults to round). The owner wants it bigger, rectangular, in the lower part of the screen,
shaped like the PDA, with size and transparency adjustable.

## Goals
- The HUD minimap is a rectangle (map not clipped to a circle), bigger than today.
- MCM: width, height, map opacity, position along the bottom edge, map turns with you or north
  up, small compass on or off.
- Works with whatever minimap files are installed (vanilla, SquareDOV, Minimalist HUD): only
  the nodes the engine reads are changed, nothing is replaced. Minimap Toggle keeps working.
- 4:3, 16:9 and 21:9: sizes and positions are fractions of the screen, worked out from the real
  screen size.

## Non-goals
- No zoom control (the engine ties zoom to the map's width; a per-level zoom needs game.ltx).
- No frame picture around the rectangle: the engine's frame is always square in pixels, so it
  is hidden; the map gets a clean edge.

## Approach (picked)
A DXML patch (`modxml_bwm_minimap.script`) on `ui\zone_map*.xml` when the game reads it,
like Modern PDA Chat. Considered: shipping replacement zone_map files (conflicts with
Minimalist HUD and SquareDOV, no MCM) and a runtime script (the engine gives Lua no access to
the minimap window). Requires modded exes (`ratio_mode` for a non-square map; G.A.M.M.A. has
them).

## Engine facts the patch relies on (xray-monolith `UIZoneMap.cpp`, `UIXmlInit.cpp`)
- `level_frame`: `alignment="c"` → x, y are the centre; with `ratio_mode="1"` and
  `rounded="0"`: pixel width = width × screen height, pixel height = height × screen height,
  pixel centre x = x × 0.75 × screen width, centre y = y × screen height.
- `rotate` (default on), `rounded` (default on), colour `a` = the map's opacity.
- `background` is always square in pixels (side = height × screen height), centred on the map;
  `compass`, `clock_wnd` and `static_counter` sit at `x, y` × the background's size from its
  top left corner.
- Settings are read when the HUD is built: changes apply after loading a save.

## Defaults
Width 22 % of the screen width, height 29 % of the screen height (about 420 × 310 px at
1080p, today ~165 × 165; changed from 24 % after review so the view ahead is no less than
G.A.M.M.A.'s round map: the engine zooms with the width), opacity 80 %, bottom right with a margin of 2 % of the screen height,
turns with you, compass on (40 px, top left corner inside the map), clock top right inside,
counter bottom left inside. MCM: width 10–45 %, height 10–45 %, opacity 20–100 %, position
bottom left / bottom centre / bottom right, north up, compass, and an off switch.

## Left to the builder
The exact margins and the compass size; a mockup for the mod page.
