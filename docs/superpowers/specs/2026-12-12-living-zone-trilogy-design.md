# Last Words, Acquaintances, Dreams & Nightmares – design

*2026-12-12. Bert gave free hands ("build what you think we need, oneshots, finish on
your own") and asked for a mod page with images for every mod. Zone Radio was dropped
after research: vanilla Anomaly's dynamic news already broadcasts SOS calls, squad activity
on other maps, nearby movement and zombie radio.*

All three are standalone GAMMA addons (Anomaly 1.5.3 + modded exes), Lua/LTX/XML only, no
new art, every callback guarded, English text in translatable XML (ASCII), MCM options with
defaults that work without MCM. Each has its own script prefix and its own copy of the
small util module, so they never depend on each other. When the others (or Zone Memory)
are installed they cooperate through feature detection.

## 1. Last Words (`blw_`)

**Why:** every corpse becomes a story instead of a loot box.

- When a human NPC dies near the player (online), there is a chance (MCM, default 20 %,
  higher for veterans; never for story NPCs, zombified or the player's companions unless
  they are acquaintances) that the body carries a **note**: a new readable item
  (`blw_note`, inherits only `identity_immunities`, letter icon/model, "Read" action).
- The note is written from what really happened to that NPC: name, faction, rank, squad
  mates (alive or lost earlier), where the squad came from and where it was heading
  (real smart terrain names), what killed them (mutant kind, faction, anomaly, emission,
  psi storm, bleeding), time and weather. The mod keeps a small memory per squad (last
  places, members lost) so notes can mention earlier events.
- Some notes (MCM, default 25 %) hold a **stash hint**: reading it the first time marks a
  real nearby stash (vanilla `treasure_manager.create_random_stash`, "Stash of <name>").
- Reading opens a paper-style window. If Zone Memory is installed, the note is copied into
  the journal. If Acquaintances is installed and the dead NPC knew you, the note is
  guaranteed and speaks to you.
- Note texts are stored per item id in the save; entries for items that no longer exist
  are pruned.

## 2. Acquaintances (`bac_`)

**Why:** NPCs you deal with should remember you, and their deaths should mean something.

- An NPC becomes an acquaintance when you talk to them (`npc_on_use`), trade with them,
  recruit them, or help them when wounded. Stored per NPC id: name, faction, rank, icon,
  where and when you met, times met, trades, helped, companion, last seen (day, place),
  status (alive/dead), death details.
- **Reunion greetings:** when you come close (≈ 8 m) to an acquaintance you have not seen
  for a while, they greet you by name with a line that fits your history (trader, comrade,
  the one you saved, long time no see, faction now hostile, you look half dead, night).
  Shown as a PDA message with their portrait. Throttled.
- **Death notices:** when an acquaintance dies anywhere (`squad_on_npc_death`, works
  offline too), you get a message with cause and place. The timeline in Zone Memory gets an
  entry if installed.
- **Contacts:** a window (hotkey) and PDA tab (dynamic tabs) listing acquaintances: alive
  or dead, relationship label ("Met once", "Trading partner", "Comrade", "Owes you
  their life", …), where met, times met, last seen, what you did together.

## 3. Dreams & Nightmares (`bdr_`)

**Why:** sleep is more than a time skip; the days follow you.

- After sleeping at least 3 hours (MCM), there is a chance (default 60 %) to remember a
  dream when you wake: a black screen with a few lines of text, closed by a click/key or
  after ~30 s.
- The dream is woven from recent days: mutants and people you killed, the near-death, a
  companion who died, places, emissions, an artefact, money, rain. Source: Zone Memory's
  live run if installed, otherwise the mod's own small 3-day memory.
- Mood: **nightmare** after a near-death, a dead companion, low psy, a bloody day, an
  emission/psi storm or a boss mutant; **peaceful** after quiet days; **strange** at random;
  otherwise a **memory** dream. With Zone Memory's archive, you can dream of your own fallen
  former characters.
- Nightmares may cost a little psy health (small telepathic hit, MCM, default on). The dream
  is added to Zone Memory's journal when installed.

## Zone Memory 0.1.1 (integration)

- New API `bzm_tracker.add_entry(kind, text)`; journal shows kinds `dream` and
  `found_note` with their own labels.
- Timeline label for `acquaintance_died`.

## Mod pages

One page per mod (Zone Memory, Last Words, Acquaintances, Dreams & Nightmares): banner,
what it does, feature list, screenshots, compatibility, install, MCM, FAQ. Images made here:
banners and UI mockups rendered from HTML (clearly labelled as mockups) and "how it works"
diagrams. Placeholders mark the in-game screenshots Bert has to take. Delivered as
Markdown in the repo (copy-ready for ModDB/GitHub) and as a private artifact page each.
