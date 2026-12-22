# Invictus Practice 0.2.0: best streak and death log – design

## Intent

The owner practises for an Invictus run (one life) on a normal save and wants the page to answer
two more questions: am I ready, and what stops me. Approved in the chat on 2026-12-22.

Goals: the longest play without dying or quickloading; when, where and by what every death came.
Non-goals: kills, mutants and stashes (the PDA's Statistics has them), first death as its own
number (it is the oldest line of the log), near deaths, a line of text under any number.
Anti-goals: a wrong killer; a streak that ends because the player went to bed.

## The page

    +--------------+----------------+--------------+
    |   Run time   | Real play time |   Replayed   |
    +--------------+----------------+--------------+
    |    Deaths    |   Quickloads   | Best streak  |
    +--------------+----------------+--------------+
      Deaths
      4:51:20     Garbage        Bandit
      2:10:44     Agroprom       Bloodsucker

Newest death first; a list that scrolls. No heading while there are no deaths.

## Rules

- **Streak:** real play time since the last death, quickload or start of the run. The best one is
  shown and never goes back. A level change goes on. A load in a newly started game goes on too:
  closing the game (or a crash) is not a retry. The game's process is told apart by its start
  time, `os.time() - os.clock()` (the game's C runtime counts `clock()` from the process start).
- **Log:** one line per counted death: the run time, the map's id, and a text id for the cause.
  Stored as ids, so the game translates them when they are shown.
- **Cause:** the last hit within a minute, remembered by the addon. The engine's own answer is not
  used: it blames the last hitter however long ago, and G.A.M.M.A.'s damage balancer cancels psy,
  fire, acid and electric hits and takes the health itself, so the engine never learns of them.
  Radiation hits are skipped, as they only add up. Without such a hit: an emission or psy-storm
  under way, then bleeding or radiation (the larger), then Unknown.
- Emissions and psy-storms hit in the player's own name, so an own hit during one is the storm's,
  unless it is a fall or an explosion.
- Names come from the game's texts (`st_faction_*`, `encyclopedia_mutants_*`), with a general one
  when a mod adds something without a name.

## Where

`bip_deaths.script` (new) finds the cause; `bip_invictus_practice.script` counts and stores
(`streak_ms`, `best_ms`, `session`, `death=` lines in the run's file); `ui_bip_stats.script` shows.
An error in finding the cause never stops the death from being counted.
