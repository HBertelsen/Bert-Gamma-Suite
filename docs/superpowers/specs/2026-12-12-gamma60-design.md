# GAMMA 60% – design

## Intent

Play G.A.M.M.A. on a 60% keyboard (no F-row, numpad, arrows or nav cluster) without the Fn
layer in a fight, and put the Quick Action Wheel on the middle mouse button, which MCM's key
picker cannot capture.

## Decisions (approved)

- An MCM page "GAMMA 60%". Applied automatically on every load while "active" is on; it is
  idempotent: an action is moved only while it still sits on G.A.M.M.A.'s default key.
- Quick Action Wheel (`haru_quick_action_wheel_mcm/controls/keybind`) → middle mouse
  (`DIK_keys.MOUSE_3`) via `ui_mcm.set`. Quick melee (`custom24`, G.A.M.M.A. default
  `mouse3`) → Z (MCM key picker).
- Numpad and arrows: companion orders `custom1..5` (numpad 1–5) → `, . / ; '`; HUD toggle
  `custom6` (numpad Enter) → `\`; Hideout Furniture placement (`aol_hf/bind_left/right/up/
  down`, arrows) → `[ ] = -`. Every target editable in MCM.
- Not touched: quick use F1–F4 (user does not use it), side mouse buttons (zoom, PDA), quick
  save/load, screenshot, pause, console, debugger (stay on the Fn layer), and anything the
  user has bound elsewhere.
- A target key already used by another action is skipped and reported; nothing is stolen.
- "Restore G.A.M.M.A. layout" puts every moved action back and turns "active" off.
- A PDA message lists what moved (only when something did).

## How

Engine binds through the console (`bind <action> <key>`, then `cfg_save`), read with
`bind_to_dik` / `dik_to_bind`; "not bound" is read once as `dik_to_bind(0)`. MCM values via
`ui_mcm.get/set`, then `on_option_change` so the wheel and Hideout Furniture reload.
Verified in the engine (xray-monolith): mouse presses reach `on_key_press` as `MOUSE_n`
(`Level_input.cpp` `IR_OnMousePress`), `key_state` handles mouse buttons (`Xr_input.cpp`
`iGetAsyncKeyState`), and `bind` frees the key from conflicting actions
(`xr_level_controller.cpp` `CCC_Bind`) – hence the in-use check before binding.

## Approaches considered

- Ship an edited `user.ltx`: would wipe every other setting. Rejected.
- Script-side modifier layer (hold a key + 1–4): complex, fights the engine. Not needed.
- MCM page that rebinds (chosen).
