# Invictus Practice – count your deaths and quickloads

*A G.A.M.M.A. / S.T.A.L.K.E.R. Anomaly 1.5.3 addon by Bert. Version 0.1.0.*

Practise for an Invictus run on a normal save, so a death does not mean starting over. The
addon keeps score: how many times the run would have ended, and how often you reloaded. Both
numbers are in the inventory, under your name, faction and rank:

```
Deaths         3
Quickloads    14
```

## What counts

- **Deaths:** every time you die in this playthrough, counted the moment you die. A death
  another mod prevents (you live on) is not counted.
- **Quickloads:** every load of a save from this playthrough that does not follow a death:
  F9, from the menu, or after restarting the game.
- **Not counted:** the load right after a death (that is the death's reload), level changes
  (the game saves and loads by itself when you travel between areas), and starting a new game.
- Each playthrough has its own count. A new game starts at 0.

## Where it shows

In the player panel of the inventory, also when you loot or trade. Nothing else is added to
the screen, and there are no settings.

## Where the counts are kept

Not in your save: loading an older save would take them back. Each playthrough has a small
file in the game's `appdata` folder (in the Anomaly folder): `invictus_practice_<id>.txt`,
with the previous version as `.txt.bak`. To start a playthrough's count again, delete its
file; counting starts again from the next load.

## Lightweight

One script. It runs only when you die, load, save or open the inventory; nothing runs every
frame.

## Install

Mod Organizer 2: install the zip and enable it, anywhere in the load order. It overwrites no
game files. Safe to add mid-run (the count starts at 0 there) and to remove (the count files
stay in `appdata` until you delete them).

## Limits

- Laid out for G.A.M.M.A.'s inventory. On plain Anomaly the lines sit under your faction and
  can come close to your money when you carry a lot of it.
- Saves made before you installed the addon start their own count at 0.
- Deaths are counted after every other mod has had its say (the modded exes' late callback
  tier). On older exes without that tier, a death another mod prevents may still count.
- Inventory mods that replace the player panel: the counting still runs, but nothing shows.

## Changes other UI sees

None: the addon only adds its own two lines to the inventory's player panel.
