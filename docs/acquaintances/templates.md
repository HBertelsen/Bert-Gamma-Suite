# Acquaintances – text template catalog

File: `mods/acquaintances/gamedata/configs/text/eng/st_bac_lines.xml` (all `bac_*` ids).
Same XML/numbering rules as the other mods (ASCII, `_1.._N`, no gaps, no `%`, backslash,
`<>&`).

## Greetings

Spoken by an NPC who knows the player, when they meet again. Shown as a PDA message with
the NPC's portrait and name as the sender, so the line itself is just what they say (no
quotes needed). One or two short sentences, max ~150 characters, spoken language, can
address the player by name. No gendered pronouns for the player.

| Placeholder | Example | Meaning |
|---|---|---|
| `$you` | `Krot` | the player's name as the NPC uses it (short) |
| `$level` | `Garbage` | where they are now |
| `$met_level` | `Cordon` | where they first met |
| `$days` | `12` | days since they last met (>= 2) |
| `$times` | `4` | how many times they met before |

- `bac_greet_again` [10] – seen recently, plain friendly. `$you $level`
- `bac_greet_long` [8] – not seen for a while. `$you $days $met_level`
- `bac_greet_trader` [6] – they traded before. `$you`
- `bac_greet_comrade` [6] – walked/fought together as companions. `$you`
- `bac_greet_saved` [6] – the player helped them when wounded. `$you`
- `bac_greet_hostile` [6] – their faction is now hostile to the player; cold, threatening. `$you`
- `bac_greet_hurt` [6] – the player looks badly hurt. `$you`
- `bac_greet_night` [5] – it is night. `$you`
- `bac_greet_many` [5] – they met many times. `$you $times`
- Faction flavour, used instead of `again` sometimes [3 each]: `bac_greet_fac_stalker`,
  `bac_greet_fac_bandit`, `bac_greet_fac_dolg`, `bac_greet_fac_freedom`,
  `bac_greet_fac_csky`, `bac_greet_fac_ecolog`, `bac_greet_fac_killer`,
  `bac_greet_fac_army`, `bac_greet_fac_monolith`, `bac_greet_fac_renegade`,
  `bac_greet_fac_greh`, `bac_greet_fac_isg`. `$you`

## Death notices

Third person, PDA news style, short (max ~160 characters). Sender is "PDA network".

| Placeholder | Example |
|---|---|
| `$name` | `Vasya Gnoy` (the dead acquaintance) |
| `$killer` | `a bloodsucker` / `a Duty soldier` |
| `$level` | `Garbage` |
| `$met_level` | `Cordon` |

- `bac_dead_mutant` [5] – `$name $killer $level`
- `bac_dead_stalker` [5] – `$name $killer $level`
- `bac_dead_player` [3] – the player killed them (`$name $level`) – grim, guilty
- `bac_dead_unknown` [4] – `$name $level`
- `bac_dead_epitaph` [6] – one extra remembering line, `$name $met_level` (e.g. "You met
  in $met_level. Feels like yesterday.")
