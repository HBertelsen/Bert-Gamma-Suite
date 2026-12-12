# Last Words – text template catalog

File: `mods/last_words/gamedata/configs/text/eng/st_blw_notes.xml` (all `blw_*` ids below).
Variants are numbered `<base>_1 .. _N`, no gaps; the engine probes until the first missing
number. Same XML format as Zone Memory (`<?xml version="1.0" encoding="windows-1251"?>`,
`<string_table>`, one tab indentation, ASCII only, no `%`, no backslash, no `<>&` in text).

## What a note is

A dead stalker's last written words, found on the body. The engine assembles:

1. **head** – what the note is written on (shown in italics above the text)
2. one **context** line – plan, earlier loss, companion, or being alone
3. optional **faction** flavour line
4. one **final** line – the moment the end came (by cause)
5. optional **stash** line, optional **to_you** line (if the dead knew the player)
6. **sign** – signature

The writer is the dead NPC, first person, in a hurry, scared or resigned. Not the player.
No gendered pronouns for the writer. Other named people: use the name, never he/she.
One or two short sentences per template, max ~170 characters.
Lines must read well in sequence. Vary structure, avoid starting most with "I".

## Placeholders

| Placeholder | Example | Meaning |
|---|---|---|
| `$name` | `Vasya Gnoy` | the writer (dead NPC) |
| `$faction` | `Duty` | writer's faction group name |
| `$rank` | `Veteran` | writer's rank |
| `$friend` | `Petro` | a squad mate still alive at the time |
| `$lost` | `Ivan Shpak` | a squad mate who died earlier |
| `$from` | `the Car Park` | where the squad came from (place name) |
| `$target` | `the Army Warehouses` | where the squad was heading (place name) |
| `$place` | `near the old tunnel` | where the writer is now (phrase) |
| `$level` | `Garbage` | map name |
| `$killer` | `a bloodsucker` / `bandits` / `the Emission` | what is killing them |
| `$time` | `02:14` | time of writing |
| `$you` | `Sasha Krot` | the player (only in `blw_to_you`) |

## Bases (minimum variants in brackets)

- `blw_head` [10] – medium, e.g. "Scrawled on the back of a map:". No placeholders.
- `blw_plan` [8] – heading somewhere. `$target $level $friend`
- `blw_lost` [7] – lost a squad mate earlier. `$lost $from $place`
- `blw_friend` [6] – a living squad mate is with them. `$friend`
- `blw_alone` [6] – alone. `$from $level`
- `blw_final_mutant` [6] – `$killer $place`
- `blw_final_stalker` [6] – `$killer $place`
- `blw_final_anomaly` [4] – `$killer $place`
- `blw_final_emission` [4] – `$place`
- `blw_final_psy` [4] – `$place` (voices, controller, psi storm)
- `blw_final_bleeding` [4] – `$place`
- `blw_final_unknown` [5] – `$place $time`
- Faction flavour (one line, optional) [3 each]: `blw_fac_stalker`, `blw_fac_bandit`,
  `blw_fac_dolg`, `blw_fac_freedom`, `blw_fac_csky`, `blw_fac_ecolog`, `blw_fac_killer`,
  `blw_fac_army`, `blw_fac_monolith` (a prayer), `blw_fac_renegade`, `blw_fac_greh`,
  `blw_fac_isg`. No placeholders except `$faction`.
- `blw_stash` [6] – points to a hidden stash; the real location is marked on the PDA when
  read, so keep the text vague ("the box I hid... check my PDA marks"). `$level`
- `blw_to_you` [6] – to the player, who the writer knew. `$you`
- `blw_sign` [8] – signature, e.g. "- $name". `$name $faction $rank $time`

Also write the item strings (exactly these ids, 1 each, no numbering):
- `blw_note_name` – inventory name, e.g. "Bloodstained note"
- `blw_note_descr` – inventory description (1–2 sentences)
