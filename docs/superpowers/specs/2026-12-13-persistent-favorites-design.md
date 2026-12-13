# Persistent Favorites – design

Approved by the owner on 2026-12-13 ("Also create the persistent favorites mod.") after this
proposal: one shared list, favorites and junk marks, saved outside the saves.

## Why
In G.A.M.M.A. inventory favorites (and junk marks) come from SortingPlus (RavenAscendant). They
are per item type and stored inside each save, so every new run starts with none. The owner
plays long runs (Invictus) and does not want to mark the same items again after each death.

## Goals
- One shared list of favorites and junk marks, kept in the game's appdata folder
  (`$app_data_root$`), shared by every run and every save.
- Marking or unmarking an item updates the file at once (a crash or a death loses nothing).
- Starting a new game or loading a save sets SortingPlus's lists to the shared list.
- The first load after installing fills the shared list from that save, so nothing already
  marked is lost.
- MCM: carry favorites (on), carry junk marks (on), clear the saved list (button).

## Non-goals
- No new favorite UI: marking stays SortingPlus's (right-click menu, its key, Indirect Parts
  Favoriter).
- No per-run lists.

## Approach (picked)
Wrap SortingPlus's public `set_favorite(sec, state)` and `set_junk(sec, state)` (module
functions in `zzz_rax_sortingplus_mcm`; its own key handler and the Indirect Parts Favoriter
call them through the module, so the wrapper sees every change) and keep a copy. On
`actor_on_first_update`, read the save's current lists from `alife_storage_manager.get_state()`
(`rax_favorite_itms`, `rax_junk_itms`, the tables SortingPlus loaded), unmark what is not in the
shared list and mark what is, through the original functions. Considered: patching
SortingPlus's file (conflicts with updates) and reading its private table with
`debug.getupvalue` (fragile).

## Rules
- Favorites and junk exclude each other (as in SortingPlus).
- With "carry favorites" off, favorites are neither saved nor applied; same for junk.
- Without SortingPlus the addon does nothing and says so once in the log.
- File: `bpf_favorites.txt`, one line per item (`fav <section>` / `junk <section>`), written to a
  `.tmp` and renamed, with a `.bak` of the last good file (as The Zone Remembers does).

## Left to the builder
Log messages, the MCM layout, the mod page mockup.
