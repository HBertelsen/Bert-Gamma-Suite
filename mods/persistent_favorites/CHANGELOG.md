# Changelog

## 0.1.1 – 2026-12-13 – crash fix

- Fixed a crash on every save load (`bpf_store.script:63: attempt to call field 'remove'`).
  The game's scripts cannot rename or delete files; the list is now written without that.
  If you crashed with 0.1.0, update and load again: your marks are still in the save and the
  list fills from them.
- A list file that cannot be read or written is now logged (`!BPF`) and never stops a load.
- 0.1.0 may have left `bpf_favorites.txt.tmp` in the appdata folder; you can delete it.

## 0.1.0 – 2026-12-13

First build: one shared list of inventory favorites and junk marks for every run, saved at
once, filled from your save the first time, with MCM switches and a clear button.
