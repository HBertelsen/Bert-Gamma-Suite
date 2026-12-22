# Minimal Chat 0.2.0: the health line

**Status:** approved by the owner 2026-12-22: under the chat, hidden when fully healed, without
ammo; layout 3 of the last drafts (a health bar, a stamina bar and small bars for the parts, all on
one line).

**Goal:** G.A.M.M.A.'s health panel stands where the chat is. Replace it with one line under the
chat, and hide that line when nothing is hurt.

## What the player sees

A health bar with a thin stamina bar under it, then six small bars: head, torso, left arm, right
arm, left leg, right leg. As wide as the chat. A part's name under its bar when it is hurt.
Radiation and psi as text after them when there is any.

- Grey above 70 %, amber above 30 %, red below. Radiation on G.A.M.M.A.'s own scale (its bar is
  full at 35 %). Health from medicine that wears off is the green part of a bar.
- Hovering a medicine in the inventory shows what it would heal, as G.A.M.M.A.'s panel does.
- Hidden when every part is full without temporary health, general health and psi are full and
  there is no radiation. Stamina then shows alone, when it is not full.
- Fire mode and ammo are off the screen while the line is on.
- MCM: the line on/off (off: G.A.M.M.A.'s panel is back at once), hide when healed on/off. Moves
  with the chat's own two sliders.

## Facts (G.A.M.M.A. and xray-monolith sources)

- The panel picks its set of statics and text or picture once, when a save is loaded.
- The engine shows fire mode and ammo again all the time, so they are moved below the screen; only
  up and down, since AmmoCheck (Mags Redux) hides the ammo by turning its x around.
- The panel is `zzz_player_injuries.script`: tables `health`, `maxhp`, `timedhp`, `preview` are
  global in it. It draws with custom statics (`ui_custom_msgs.xml`: `body_health_system`, `bhs_*`,
  suffix `_43` / `_1610` by screen shape). It makes a static that is missing and never shows one
  that is hidden, so `Show(false)` is enough. Its key (H) removes and makes them again.
- `StaticDrawableWrapper::Draw` skips a static that is not shown.
- Psi bar, fire mode and ammo are the engine's (`ActorMenu.get_maingame().m_ui_hud_states`); the
  engine shows and hides them but never moves them. The radiation bar is `ui_sidhud_mcm.HUD`.
- `GetPsyBar` has no value until `arszi_psy` sets it, a moment after a load.
- In the script the left arm is the left arm (bones 20-23). The labels in the panel's picture have
  left and right the other way round.
- With `TEXT_BASED_PATCH` on the panel is text the player chose: left alone.

## Files

- `bmc_health.script`: reads the values; hides and puts back G.A.M.M.A.'s parts.
- `ui_bmc_health.script` + `ui_bmc_health.xml` + `textures/ui/bmc_white.dds`: the line.
- `bmc_mcm.script`, `ui_st_bmc.xml`: options `health`, `health_hide`. `bmc_chat.script`: `corner(o)`
  and `guard(what, fn)` shared.
- Tests: `tests/minimal_chat/gamma_hud.lua` (the panel as G.A.M.M.A. makes it), `test_health.lua`.
