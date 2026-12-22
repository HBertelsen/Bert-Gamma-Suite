# Invictus Practice – run timer, deaths and quickloads

*A G.A.M.M.A. / S.T.A.L.K.E.R. Anomaly 1.5.3 addon by Bert. Version 0.2.0.*

Practise for an Invictus run on a normal save, so a death does not mean starting over. The
addon keeps score: how long the run takes, how many times it would have ended and what ended
it, how often you reloaded, and how long you last without either.

## Where it shows

**On the HUD:** the run timer, `5:50:12`, top right in a muted grey. Hidden whenever the game
hides its own HUD (inventory, PDA, talking, scopes).

**In the PDA**, under the tab **Practice**:

```
                   Invictus Practice
+-----------------+-----------------+-----------------+
|    Run time     | Real play time  |    Replayed     |
|     5:50:12     |     9:14:37     |     3:24:25     |
+-----------------+-----------------+-----------------+
|     Deaths      |   Quickloads    |   Best streak   |
|        3        |       14        |     2:51:20     |
+-----------------+-----------------+-----------------+
                         Deaths
      4:51:20            Garbage           Bandit
      2:10:44           Agroprom         Bloodsucker
      0:37:02            Cordon            Anomaly
```

The list has every death, the newest first: the run time, the map and what killed you. It
scrolls when it is long.

**In the inventory:** deaths and quickloads under your name and faction, also when you loot or
trade.

## What counts

- **Run time:** your play time in this run. Loading a save takes it back to that save's time,
  as other run timers do.
- **Real play time:** all the time you have played in this playthrough, also what you lost by
  dying or loading. It never goes back.
- **Replayed:** the difference between the two.
- **Deaths:** every time you die in this playthrough, counted the moment you die. A death
  another mod prevents (you live on) is not counted.
- **Quickloads:** every load of a save from this playthrough that does not follow a death:
  F9, from the menu, or after restarting the game.
- **Best streak:** the longest you have played without dying or quickloading, in real play
  time. Changing level does not end it, and neither does closing the game (or a crash) and
  loading a save the next time you start it, although that load still counts as a quickload.
- **What killed you:** whoever or whatever hit you last within the minute before you died, so
  bleeding out from a bandit's bullet is the bandit's. Otherwise the emission or psy-storm, your
  bleeding or the radiation. Stalkers are shown by faction.
- **Not counted as quickloads:** the load right after a death (that is the death's reload),
  level changes (the game saves and loads by itself when you travel between areas), and starting
  a new game.
- **Not counted as time:** pause, the main menu, loading screens, and a freeze of more than 5
  seconds. The game does not pause in the inventory and the PDA, so time there counts.
- Each playthrough has its own numbers. A new game starts at 0.

## Options

In MCM, under **Invictus Practice**. Without MCM the defaults apply.

| Option | Default |
|---|---|
| Show the run timer | on |
| Hide or show the timer (hotkey) | none |
| Corner: top right, top left, bottom right, bottom left, top centre | top right |
| Nudge sideways / up or down | 0 |
| Size: small, medium, large | medium |
| Show seconds | on |
| Colour: grey, white, amber, green | grey |

The time counts also while the timer is hidden.

## Where the numbers are kept

The run time is in your save. The rest is not, as loading an older save would take it back:
each playthrough has a small file in the game's `appdata` folder (the one that holds
`savedgames`), `invictus_practice_<id>.txt`, with its previous version as `.txt.bak` in case the
game crashes while writing it. It is written when you save, die, load, change level or quit to
the menu. `invictus_practice_older_saves.txt` remembers which count your saves from before the
install belong to.

To start a playthrough's count again, close the game (or go to the main menu), then delete its
`invictus_practice_<id>.txt` (the newest one is usually the run you play). The next load starts
the new count with 1 quickload, and the real play time at that save's run time.

## Lightweight

Every frame the addon only adds the time since the last one. The timer's text is looked at five
times a second, the PDA page only while it is open. Everything else runs when you are hit, die,
load, save or open the inventory.

## Install

Mod Organizer 2: install the zip and enable it, anywhere in the load order. It overwrites no
game files. Safe to add mid-run: your saves from before the install share one count per
character, starting at 0. Safe to remove: the count files stay in `appdata` until you delete
them.

**Updating from 0.1.0:** your deaths and quickloads go on. The times and the best streak start
at 0, the list has only deaths from now on, and loading a save from before the update starts the
run time at 0 again.

## Limits

- The PDA page needs modded exes with dynamic PDA tabs, as in current G.A.M.M.A. Without them
  there is no page; the timer and the counts work.
- The page has one layout for 4:3 and 16:9.
- What killed you is the last hit, so it can be wrong when several things hurt you at once. It
  says Unknown for what the game does not tell, such as hunger, thirst and some scripted deaths.
- After a crash the real play time lacks the time since you last saved, died, loaded or changed
  level.
- The inventory lines are laid out for G.A.M.M.A.'s inventory. On plain Anomaly in 4:3 the
  Quickloads number can overlap your money; in 16:9 it fits.
- Saves from before the install are matched by your character's name, so two playthroughs
  from before the install with the same name share a count.
- Deaths are counted in the modded exes' late callback tier, after the mods in the normal tier.
  A mod that prevents deaths in that same late tier and runs after this addon can make a
  prevented death count; on exes without that tier, any mod that prevents deaths can.
- Inventory mods that replace the player panel: the counting still runs, but nothing shows there.
- The texts are in English only, except the names of factions, mutants and maps, which are the
  game's own.

## Changes other UI sees

None: the addon adds its own timer, its own PDA tab and its own two lines in the inventory's
player panel.
