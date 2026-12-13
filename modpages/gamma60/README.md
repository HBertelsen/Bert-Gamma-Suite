![GAMMA 60%](img/banner.png)

# GAMMA 60%

*G.A.M.M.A. on a keyboard without F-keys, numpad or arrows. The Quick Action Wheel on the middle mouse button.*  
An addon for S.T.A.L.K.E.R. Anomaly 1.5.3 and G.A.M.M.A. by Bert. Version 0.1.0 ([version history](#version-history)).

A 60% keyboard has no F-row, numpad, arrows or Home/End/Insert/Delete, and G.A.M.M.A. puts several bindings there. GAMMA 60% moves them to keys you have, and puts the Quick Action Wheel on the middle mouse button, which the MCM key picker cannot capture.

## What it does

- **Quick Action Wheel on middle mouse.** Written straight into the wheel's MCM setting. Hold mode works: the game reports a held mouse button. Quick melee moves from the middle button to Z so the two never fire together.
- **Numpad and arrows moved.** Companion orders go to , . / ; ' and the HUD toggle to \. Hideout Furniture placement leaves the arrows for [ ] = -.
- **Never takes a key you use.** Only actions still on G.A.M.M.A.'s default key move. If the new key is in use, that move is skipped and you are told why. Your side buttons and anything else you bound stay yours.
- **Change anything, undo everything.** Every new key has a picker in MCM. Apply now, or Restore G.A.M.M.A. layout to put everything back.

![Where everything goes: the moved keys on a 60% keyboard, and the middle mouse button.](img/layout.png)  
*Where everything goes: the moved keys on a 60% keyboard, and the middle mouse button.*

## Screenshots

In-game screenshots are coming.

![The GAMMA 60% page in MCM](img/shot_mcm.png)  
*The GAMMA 60% page in MCM*

## Install

Install with Mod Organizer 2 like any addon (the archive has `gamedata/` at the root). It overrides no existing file, so the load order does not matter. Works on an existing save.

**Requirements**

- G.A.M.M.A. (Anomaly 1.5.3 with modded exes) and MCM
- Quick Action Wheel and Hideout Furniture are optional: without them those parts are skipped

## Options (MCM)

| Option | Default |
|---|---|
| Keep the 60% layout | on |
| Quick Action Wheel on middle mouse | on |
| Quick melee key | Z |
| Move the numpad bindings | on |
| Companion orders | , . / ; ' |
| HUD on/off | \ |
| Move Hideout Furniture placement keys | on |
| Furniture keys | [ ] = - |
| Apply now / Restore G.A.M.M.A. layout | buttons |

## Known limits

- Not yet tested in a running game. The PDA message and Options > Controls show what changed.
- Quick use 1-4, quick save and load, screenshot, pause, console and debugger stay on the Fn layer on purpose.

## Version history

**0.1.0 – 2026-12-12** (current)

First build: Quick Action Wheel on the middle mouse button, quick melee to Z, companion
orders and HUD toggle off the numpad, Hideout Furniture placement off the arrows; MCM
key pickers, apply on load, restore, PDA summary.

Technical details, uninstall and how it works: [mods/gamma60/README.md](../../mods/gamma60/README.md).
