# Lightweight Loot Popups: rarity colours – design

Approved by the owner on 2026-12-18 (option "price within its kind").

## Intent

Valuable loot should stand out at a glance, like loot colours in loot games, without making
ordinary junk noisier. Applies to both ways of showing loot: the popup and the PDA chat
message.

## Goals

- Every looted item gets one of five rarity tiers; tiers 2–5 colour its name.
- Works for every item in G.A.M.M.A. and any other mod with no hand-made lists.
- Common items look exactly as today.

## Non-goals / anti-goals

- No hand-kept rarity list per item (thousands of items, misses other mods' items).
- No change to how loot is detected, grouped or timed.
- Must not make junk noisier: tier 1 keeps the popup's own text colour.
- No noticeable stutter while playing (the ranking is built once, not per loot).

## Constraints

- The game has no rarity field. What every item has: its base price (`cost`) and its type
  (`kind`, or its engine `class`).
- I can't read G.A.M.M.A.'s item files from the development machine, so no thresholds can be
  tuned by hand against real prices. The ranking must tune itself.
- The PDA message is plain text handed to `give_game_news`; colour there has to go through
  the engine's in-text colour codes (`%c[a,r,g,b]` ... `%c[default]`). Not testable here;
  must be checked in game before release.
- Scripts and XML text ASCII, as everywhere in the suite.

## Approaches

1. **Price, one ladder for everything:** simplest, but every gun and suit would be "epic"
   and cheap but hard-to-find parts would stay white.
2. **Price within its kind (picked):** read every item once, rank each one against the
   others of the same kind. Tunes itself to G.A.M.M.A.'s prices and to other mods. Trade-off:
   "rare" means "expensive for its kind", not "seldom found".
3. **Hand-made list:** most precise, but thousands of items to maintain, and new items from
   other mods show white.

The owner picked 2.

## Design (as approved)

- **Five tiers:** common (keeps the popup's text colour), uncommon green, rare blue, epic
  purple, legendary orange, in muted tones that fit the beige look.
- **Split within each kind:** the cheaper half is common, then 25 % uncommon, 15 % rare,
  7 % epic and the top 3 % legendary.
- **Popup:** the item's name is coloured, its icon is unchanged. Parts under a disassembled
  item get their own colour and stay a little fainter, as today. Money and handed-in quest
  items keep the plain colour.
- **PDA chat:** each item name in the message is coloured; the rest of the text as before.
- **MCM:** "Rarity colours" on/off (on by default) and "Colour from" (uncommon, rare, epic;
  default uncommon). The preview shows one item from each coloured tier.
- **Release:** version 1.4.0 with changelog, README, mod page and a new coloured mockup.
  Not published until the owner says so.

## Left to the builder (my calls)

- **Ranking rule:** within a kind, an item's place is the share of items of that kind that
  are strictly cheaper (so equal prices share a tier): < 50 % common, < 75 % uncommon,
  < 90 % rare, < 97 % epic, else legendary.
- **What counts as an item:** a section with `inv_name`, a `class` and a `cost` above 0.
- **Kind:** the item's `kind` when it has one; otherwise a coarse group from its engine
  class (weapons, outfits, helmets, artefacts, ammo, grenades, ...), else the class itself.
- **When it is built:** once, at the first update after loading (inside the existing load
  guard, where a short hitch hides in the load), only while rarity colours are on, through
  `ini_sys:section_for_each` in pcall. If that fails, every item is common: the addon looks
  as it does today.
- **Colours:** uncommon (126,196,98), rare (98,160,232), epic (178,120,226),
  legendary (238,150,54). Tuned on the mockup; changeable later.
- **PDA:** the colour wraps the whole entry ("Bandage x3"); "+ N more" and the group's
  "- disassembled:" text stay plain.
- **Preview:** besides the current lines, one real item per coloured tier, taken from the
  ranking.
- **Mod page:** the third point "Parts grouped" becomes "Rarity colours" (parts stay in the
  README); the mockup shows the real output with colours.
