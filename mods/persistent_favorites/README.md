# Persistent Favorites – favorites that survive a new run

*A G.A.M.M.A. / S.T.A.L.K.E.R. Anomaly 1.5.3 addon by Bert. Version 0.1.1.*

The favorites and junk marks you set in the inventory are kept in one list, shared by every
run and every save. Start a new character and they are already there.

- **One list for all runs.** Mark or unmark an item in any run and every run has it.
- **Saved at once.** Each change is written straight away, so a crash or a death loses nothing.
- **Nothing lost.** A save made before you installed the addon adds its marks to the list
  when you load it.

## Requirements

- **SortingPlus** (RavenAscendant), which gives the favorites and junk marks. G.A.M.M.A. has it.
- **MCM** for options (works with defaults without it).

## Install

Install with Mod Organizer 2 like any addon (the archive has `gamedata/` at the root). It
replaces no file. Works on an existing save.

## MCM options

| Option | Default |
|---|---|
| Keep favorites between runs | on |
| Keep junk marks between runs | on |
| Clear the saved list (tick, then Apply): removes every kept mark, in the list and in this run | off |

## How it works

The list lives in `bpf_favorites.txt` in the game's appdata folder, one line per item type
(`fav medkit`, `junk vodka`), with a `.bak` of the last good version. The addon wraps
SortingPlus's `set_favorite` and `set_junk`, which its key, its right-click menu and the
Indirect Parts Favoriter all use, and after a save loads or a new game starts it sets
SortingPlus's lists to the shared list. A save it has not lined up yet (made before you
installed it, or while a kind was switched off) first adds its marks to the list; the save
remembers this in its own data.

## Known limits

- Not yet tested in a running game.
- The list is shared: loading a save made with the addon brings its marks in line with the list.

## Uninstall

Remove the addon. Your saves keep the marks they had. To remove the list too, delete
`bpf_favorites.txt` and `bpf_favorites.txt.bak` from the appdata folder (the `.bak` alone would
bring the list back), and `bpf_favorites.txt.tmp` if 0.1.0 left one.
