# Invictus Practice – count your deaths and quickloads

*A G.A.M.M.A. / S.T.A.L.K.E.R. Anomaly 1.5.3 addon by Bert. Version 0.1.0.*

Practise for an Invictus run on a normal save, so a death does not mean starting over. The
addon keeps score: how many times the run would have ended, and how often you reloaded. Both
numbers are in the inventory, under your name and faction:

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
file in the game's `appdata` folder (the one that holds `savedgames`):
`invictus_practice_<id>.txt`, with its previous version as `.txt.bak` in case the game
crashes while writing it. `invictus_practice_older_saves.txt` remembers which count your saves
from before the install belong to.

To start a playthrough's count again, close the game (or go to the main menu), then delete its
`invictus_practice_<id>.txt` (the newest one is usually the run you play). The next load starts
the new count with 1 quickload.

## Lightweight

One script. It runs only when you die, load, save or open the inventory; nothing runs every
frame.

## Install

Mod Organizer 2: install the zip and enable it, anywhere in the load order. It overwrites no
game files. Safe to add mid-run: your saves from before the install share one count per
character, starting at 0. Safe to remove: the count files stay in `appdata` until you delete
them.

## Limits

- Laid out for G.A.M.M.A.'s inventory. On plain Anomaly in 4:3 the Quickloads number can
  overlap your money; in 16:9 it fits.
- Saves from before the install are matched by your character's name, so two playthroughs
  from before the install with the same name share a count.
- Deaths are counted in the modded exes' late callback tier, after the mods in the normal tier.
  A mod that prevents deaths in that same late tier and runs after this addon can make a
  prevented death count; on exes without that tier, any mod that prevents deaths can.
- Inventory mods that replace the player panel: the counting still runs, but nothing shows.

## Changes other UI sees

None: the addon only adds its own two lines to the inventory's player panel.
