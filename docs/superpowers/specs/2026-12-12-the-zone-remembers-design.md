# The Zone Remembers (Zone Memory 0.2.0) – design

## Intent

An Invictus attempt in G.A.M.M.A. is one life of 100+ hours: story mode, ironman from day
1, hardest gameplay and economy difficulty never changed, all three *Lost to the Zone*
storylines, never die twice, no debug. When it ends, everything is gone. The Zone Remembers
makes that life count: it shows while you play whether the attempt still stands and how far
you are, keeps how the run grew day by day, and keeps every former life with its progress,
gear and last minute. Built on Zone Memory (same addon, renamed, data kept).

## Decisions (approved in conversation)

- Extend Zone Memory into **The Zone Remembers**, version 0.2.0. Same folder and script
  prefix (`bzm_`), same archive files: old runs keep working.
- **Pure memory, no gameplay effect.** Nothing from a former life is given back (no gear,
  no stash). The mod never gives or removes infos, never touches difficulty, ironman or
  debug: it cannot void Invictus. (Claude's call on the one open question; the user said
  "build" without choosing.)

## What it adds

1. **Invictus watch.** Live checklist of the achievement conditions, read the same way as
   G.A.M.M.A.'s `invictus_requirements` (`game_achievements.script`): story mode
   (`story_mode_disabled` absent), ironman on (`IsHardcoreMode`, `ironman_flag_off`
   absent), not died twice (`ironman_flag_died` absent), gameplay and economy difficulty
   type 3 (`game_difficulties.get_game_factor/get_eco_factor("type")`), difficulty never
   changed (`diff_gameplay_flag_change`, `diff_economy_flag_change` absent), no debug
   (`debug_mode_flag_on` absent). A run is an *Invictus attempt* if all hold when tracking
   starts. Status: *standing*, *broken* (first broken condition, day and time kept),
   *fallen* (died while standing), *achieved* (achievement unlocked). PDA message when it
   breaks.
2. **Story progress.** The three storylines as ordered steps, each done when its game info
   is given (from G.A.M.M.A.'s `tm_lostzone_ll/ms/oa.ltx`; faction variants share an info
   and count once): Living Legend 20, Mortal Sin 20, Operation Afterglow 10. Day of each
   step kept; current step named with the game's own task title. Readable at any time, so
   it is right after a mid-run install too.
3. **Growth over time.** One compact snapshot per in-game day (rank, reputation, money,
   carried value, kills, human kills, artefacts, levels seen, story steps, distance, near
   deaths). Shown as bar rows ("sparklines") per measure with first and last value.
4. **Chapters and loadouts.** The run is split into chapters at start, rank-ups, story
   steps, first visits to a level, an Invictus break and death. Chapters with a gear change
   keep the loadout (slots and belt). Shown as "The road": day, what happened, what you
   carried.
5. **Ghost of your best run.** Live comparison with the furthest former character at the
   same day ("Day 34: Ivan Krotov was a Veteran with 112 kills and Mortal Sin 9/20").
   PDA messages when you pass their last day or their story progress, once each.
6. **The Zone remembers where they fell.** Coming within 30 m of the place a former
   character died gives a one-time message ("You stand where Ivan Krotov died, on day 61
   of his run" – no pronouns in the real text). Rumours of the fallen stay as they are.
7. **Last minute (black box).** The final 120 seconds before death: hits (source, damage,
   body part), health, medicine used, kills. Plus what was still in the backpack
   ("You died with 3 medkits, 2 bandages"). Shown on the Story tab of a dead run.
8. **Memorial and records.** Graveyard gains a memorial wall (every fallen character with
   days, story progress, Invictus status, cause) and personal records with holder (longest
   life, furthest story, most kills, richest, most artefacts).
9. **Run card export.** Export writes, next to the full text, a short card formatted for
   Discord (bold name, status, Invictus, story progress, key numbers).
10. **Safer archive.** Each archive file keeps a `.bak` of its previous version; a
    damaged file falls back to it.

## Where it shows

- **Past Runs** (main menu, renamed *The Zone Remembers*): new **Progress** tab (Invictus,
  story, growth bars, the road); Story tab gets *Last minute*; Graveyard gets memorial and
  records; list rows show Invictus status.
- **Journal window / PDA tab:** new **Progress** tab for the live run: Invictus, story,
  ghost comparison, growth so far.

## Constraints

- Read-only towards the game (see decisions). Every callback and UI handler guarded.
- Bounded data: snapshots thinned past 365 days, ≤ 60 chapters (loadouts on ≤ 30), black
  box ≤ 80 events, graves ≤ 50 checked.
- Old archives (schema 1) open: missing new fields show "not recorded".
- ASCII text, strings in XML, MCM defaults in code.

## Approaches considered

- *New separate addon on top of Zone Memory*: duplicates tracking and archive, two mods to
  keep in step. Rejected.
- *Extend Zone Memory in place, renamed* (chosen): all tracking, archive and UI exist; old
  runs keep working.
- *In-world legacy (grave objects, inherited stash)*: rejected for Invictus fairness and
  engine risk; replaced by messages and map-free memory.

## Left to the builder

Exact bar-row look, string wording, chapter labels, thinning details, MCM option set.
