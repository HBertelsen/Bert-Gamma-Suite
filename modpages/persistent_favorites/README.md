![Persistent Favorites](img/banner.png)

# Persistent Favorites

Your inventory favorites and junk marks, kept for every run.

**[Download 0.1.1](https://github.com/HBertelsen/Bert-Gamma-Suite/releases/download/persistent_favorites-v0.1.1/Bert_Persistent_Favorites_0.1.1.zip)** (zip for Mod Organizer 2)

- **One list.** Shared by every run and every save.
- **Saved at once.** A crash or a death loses nothing.
- **Nothing lost.** Your current marks fill the list first.

Needs SortingPlus (G.A.M.M.A. has it). MCM optional. Install with Mod Organizer 2.

![Favorites and junk marks carried into a new run](img/mock_favorites.png)

<details>
<summary>Version history (0.1.1 – 2026-12-13 – crash fix)</summary>

**0.1.1 – 2026-12-13 – crash fix** (current)

- Fixed a crash on every save load (`bpf_store.script:63: attempt to call field 'remove'`).
  The game's scripts cannot rename or delete files; the list is now written without that.
  If you crashed with 0.1.0, update and load again: your marks are still in the save and the
  list fills from them.
- A list file that cannot be read or written is now logged (`!BPF`) and never stops a load.
- 0.1.0 may have left `bpf_favorites.txt.tmp` in the appdata folder; you can delete it.

**0.1.0 – 2026-12-13**

First build: one shared list of inventory favorites and junk marks for every run, saved at
once, filled from your save the first time, with MCM switches and a clear button.

</details>

[Details](../../mods/persistent_favorites/README.md)
