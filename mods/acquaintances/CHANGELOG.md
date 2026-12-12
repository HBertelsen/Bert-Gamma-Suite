# Changelog

## 0.1.1 – 2026-12-12 – crash fix

- Fixed the same load crash as in The Zone Remembers 0.3.1: the Contacts tab in the PDA was
  added in `on_game_start`, before the PDA menu exists (access violation in
  `get_pda_menu`). It is now added in `actor_on_first_update`.

## 0.1.0 – 2026-12-12

First build: acquaintances from talk, trade, companions and helping the wounded; reunion
greetings by relationship and situation; death notices online and offline; Contacts window
and PDA tab; Zone Memory timeline and Last Words integration; MCM options.
