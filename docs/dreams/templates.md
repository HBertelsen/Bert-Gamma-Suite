# Dreams & Nightmares – text template catalog

File: `mods/dreams/gamedata/configs/text/eng/st_bdr_dreams.xml` (all `bdr_*` ids).
Same XML/numbering rules as the other mods (ASCII, `_1.._N`, no gaps, no `%`, backslash,
`<>&`).

## What a dream is

Shown on a black screen when the player wakes up. Second person, present tense ("You are
standing in..."), dream logic, images that blend the Zone with memory. Three to five
sentences built from: one **open** line (by mood), one to three **motif** lines (from what
really happened recently), one **close** line (waking, by mood). Each template one or two
sentences, max ~200 characters. Poetic but concrete; never explain the dream. No gendered
pronouns for anyone named.

Moods: `nightmare`, `memory` (neutral replay), `peace` (rare calm, the world outside,
warmth), `strange` (surreal, absurd, the Zone being the Zone).

## Placeholders

| Placeholder | Example | Meaning |
|---|---|---|
| `$target` | `a bloodsucker` | a mutant or human type the player killed/fought (with article) |
| `$targets` | `bloodsuckers` | plural form |
| `$attacker` | `a pseudodog` | what almost killed the player |
| `$name` | `Petro` | a person (dead companion, or a fallen former character) |
| `$level` | `Garbage` | a place the player was |
| `$item` | `Jellyfish` | an artefact found |
| `$money` | `12 400` | roubles |

## Bases (minimum variants in brackets)

- `bdr_open_nightmare` [6], `bdr_open_memory` [6], `bdr_open_peace` [5], `bdr_open_strange` [5]
- Motifs, each must work in any mood unless marked:
  - `bdr_m_kill_mutant` [5] – `$target $targets`
  - `bdr_m_kill_human` [5] – `$target $targets` (guilt creeps in)
  - `bdr_m_neardeath` [6] – `$attacker`
  - `bdr_m_companion` [5] – a companion who died. `$name`
  - `bdr_m_fallen` [5] – a former character of the player who died (the player does not
    know why the face is familiar). `$name $level`
  - `bdr_m_place` [6] – `$level`
  - `bdr_m_emission` [4]
  - `bdr_m_artefact` [4] – `$item`
  - `bdr_m_money` [3] – `$money`
  - `bdr_m_rain` [3]
  - `bdr_m_home` [6] – the world outside the Zone, family, a kitchen, summer (peace/memory)
  - `bdr_m_zone` [6] – the Zone itself: the Monolith, the Wish Granter, the hum, Pripyat
    (strange/nightmare)
  - `bdr_m_controller` [3] – a controller's gaze, voices (nightmare)
- `bdr_close_nightmare` [6], `bdr_close_memory` [5], `bdr_close_peace` [5], `bdr_close_strange` [5]
  – the moment of waking.
- `bdr_title_nightmare` [1], `bdr_title_memory` [1], `bdr_title_peace` [1],
  `bdr_title_strange` [1] – a 1–3 word heading shown above the dream (e.g. "Nightmare").
