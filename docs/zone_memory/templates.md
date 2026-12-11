# Zone Memory – text template catalog

Single source of truth for every translatable template the journal and obituary engines
request. Engines ask for `<base>_<n>` with n = 1, 2, 3 … and use only the variants that
exist (probing stops at the first missing number). Add variants freely; never skip numbers.

Files:
- `mods/zone_memory/gamedata/configs/text/eng/st_bzm_journal.xml` – all `bzm_j_*`
- `mods/zone_memory/gamedata/configs/text/eng/st_bzm_obituary.xml` – all `bzm_ob_*`, `bzm_hl_*`

XML format (Anomaly string table, ASCII only, no tabs inside text):

```xml
<?xml version="1.0" encoding="windows-1251"?>
<string_table>
	<string id="bzm_j_open_clear_1">
		<text>Clear sky over $level. Too clear. The Zone is never this quiet for free.</text>
	</string>
</string_table>
```

## Writing rules

- Voice: a stalker's private diary, first person ("I"), terse, tired, grim humour. Past
  tense for what happened today, present tense for feelings. Think S.T.A.L.K.E.R.: Rookie
  Village, vodka, anomalies, the Zone as something alive.
- One sentence (sometimes two short ones) per template, max ~180 characters.
- ASCII only: straight quotes, `-` or `--` for dashes, no ellipsis character (write `...`).
- No gendered pronouns for the writer or for the dead character in obituaries (use the
  name, "the stalker", "they" or rephrase). Other people may be "he/she" only if the
  template is about a specific named person – prefer the name.
- Use only the placeholders listed for each base. Placeholders start with `$` and are
  lowercase letters/underscores. Every variant of a base must make sense with the same
  placeholders (you may omit a placeholder, never invent one).
- No `%`, no `\n`, no XML special characters except `&amp;` if really needed (avoid).
- Variants must feel different from each other (structure and wording), not synonyms.

## Placeholder meanings

| Placeholder | Example | Meaning |
|---|---|---|
| `$level` | `Garbage` | current/relevant level name |
| `$levels` | `Cordon and Garbage` | joined list of levels visited today |
| `$target` | `a bandit` / `a bloodsucker` | singular noun with article |
| `$targets` | `bandits` / `bloodsuckers` | plural noun |
| `$count` | `3` | number (always >= 2 in `_many` bases) |
| `$item` | `Jellyfish` | item / artefact / achievement name |
| `$money` | `12 400` | roubles, already formatted |
| `$hours` | `7` | hours |
| `$giver` | `Sidorovich` | task giver name |
| `$faction` | `Duty` | faction name |
| `$companion` | `Petro Blind` | companion name |
| `$weapon` | `AK-74` | weapon name |
| `$dist` | `212` | metres |
| `$rank` | `Experienced` | rank name |
| `$attacker` | `a Monolith fanatic` / `a pseudodog` | who hurt me most (with article) |
| `$km` | `14.2` | kilometres walked |
| `$name` | `Sasha "Krot" Petrov` | the dead character's name (obituary only) |
| `$days` | `23` | days survived (obituary only) |
| `$killer` | `a bloodsucker` / `Vasya Gnoy of the Bandits` | killer description (obituary/headline) |
| `$place` | `in Agroprom, near the old tunnel` | death place description (obituary) |
| `$time` | `02:14` | time of death (obituary) |
| `$weather` | `in the rain` | weather phrase, may be empty (obituary) |

## Journal bases (`st_bzm_journal.xml`)

Minimum variants in brackets.

### Openers – first sentence of a day entry
- `bzm_j_open_clear` [6] – clear weather. `$level`
- `bzm_j_open_cloudy` [6] – overcast. `$level`
- `bzm_j_open_rain` [6] – rain. `$level`
- `bzm_j_open_storm` [5] – thunderstorm. `$level`
- `bzm_j_open_fog` [5] – fog/mist. `$level`
- `bzm_j_open_tired` [4] – used instead of a weather opener when exhausted (short). `$level`

### Event sentences
- `bzm_j_ev_newlevel` [5] – first time ever in a place. `$level`
- `bzm_j_ev_travel` [5] – moved through several places today. `$levels`
- `bzm_j_ev_kill_faction_one` [6] – killed one human. `$target`
- `bzm_j_ev_kill_faction_many` [6] – killed several humans of one faction. `$count $targets`
- `bzm_j_ev_kill_mutant_one` [6] – killed one mutant. `$target`
- `bzm_j_ev_kill_mutant_many` [6] – killed several mutants of one kind. `$count $targets`
- `bzm_j_ev_kill_boss` [5] – killed a dangerous mutant (bloodsucker, controller, chimera,
  pseudogiant, burer, psysucker). `$target`
- `bzm_j_ev_massacre` [4] – a very bloody day (6+ kills). `$count`
- `bzm_j_ev_neardeath` [6] – almost died today, attacker known. `$attacker`
- `bzm_j_ev_neardeath_unknown` [4] – almost died, cause unclear (anomaly, fall, radiation).
- `bzm_j_ev_hurt` [5] – took a beating but not near death. `$attacker`
- `bzm_j_ev_artefact_one` [5] – found an artefact. `$item`
- `bzm_j_ev_artefact_many` [4] – found several artefacts. `$count`
- `bzm_j_ev_stash` [4] – found a stash. `$count` (may be 1; write neutrally)
- `bzm_j_ev_task_one` [5] – finished a job for someone. `$giver $faction`
- `bzm_j_ev_task_many` [4] – finished several jobs. `$count`
- `bzm_j_ev_taskfail` [4] – failed a job.
- `bzm_j_ev_trade_sold` [4] – sold goods for money. `$money`
- `bzm_j_ev_trade_bought` [4] – spent money. `$money`
- `bzm_j_ev_emission` [5] – survived an emission (blowout).
- `bzm_j_ev_psistorm` [4] – survived a psi storm.
- `bzm_j_ev_slept` [4] – slept a while. `$hours`
- `bzm_j_ev_companion_lost` [4] – a companion died. `$companion`
- `bzm_j_ev_companion_new` [4] – someone joined me. `$companion`
- `bzm_j_ev_jam` [4] – my gun jammed (several times). `$weapon $count`
- `bzm_j_ev_longshot` [4] – a long kill shot. `$dist $target`
- `bzm_j_ev_headshots` [3] – several clean headshots. `$count`
- `bzm_j_ev_rankup` [3] – people call me by a new rank now. `$rank`
- `bzm_j_ev_achievement` [3] – a personal milestone. `$item`
- `bzm_j_ev_surrender` [3] – someone surrendered to me. `$count`
- `bzm_j_ev_helped` [3] – helped a wounded stalker. `$count`
- `bzm_j_ev_radiation` [4] – soaked up a lot of radiation.
- `bzm_j_ev_crafted` [3] – built or repaired gear at the bench. `$count`
- `bzm_j_ev_lifelost` [3] – (ironman extra life) I should be dead; I remember dying.
- `bzm_j_ev_walked` [3] – walked a long way. `$km`
- `bzm_j_ev_meds` [3] – used a lot of medicine. `$count`

### Mood lines – one per entry when a mood is active
- `bzm_j_mood_psy_low` [5] – whispers, losing grip, things that are not there.
- `bzm_j_mood_tired` [4] – exhausted, eyes closing.
- `bzm_j_mood_hurt` [4] – in pain, bleeding, limping.
- `bzm_j_mood_hungry` [3] – hungry.
- `bzm_j_mood_thirsty` [3] – thirsty.
- `bzm_j_mood_hardened` [4] – killing gets easier; worry about what that means.
- `bzm_j_mood_lonely` [4] – no one to talk to for days.
- `bzm_j_mood_rich` [3] – pockets full, feeling lucky (and paranoid).
- `bzm_j_mood_broke` [3] – almost no money.
- `bzm_j_mood_calm` [4] – a rare moment of peace.

### Psy interjections – inserted between sentences when psy is low
- `bzm_j_psy` [6] – short broken fragments, e.g. "They know my name now." Max ~60 chars.

### Closers – last sentence
- `bzm_j_close_generic` [8]
- `bzm_j_close_night` [5] – writing late at night.
- `bzm_j_close_plan` [5] – plans for tomorrow. `$level`
- `bzm_j_close_tired` [4] – falling asleep mid-thought.

### Quiet day
- `bzm_j_quiet` [6] – nothing worth writing about happened. `$level`

### Last entry – written at death, must end UNFINISHED (no final period, cut mid-word or
mid-sentence). One base per cause category:
- `bzm_j_last_mutant` [4], `bzm_j_last_stalker` [4], `bzm_j_last_anomaly` [3],
  `bzm_j_last_radiation` [3], `bzm_j_last_psy` [3], `bzm_j_last_emission` [3],
  `bzm_j_last_bleeding` [3], `bzm_j_last_fall` [2], `bzm_j_last_hunger` [2],
  `bzm_j_last_unknown` [4]

## Obituary bases (`st_bzm_obituary.xml`)

Third person, short, like a line in a stalker bar's memorial book. No gendered pronouns
for the dead character.

- `bzm_ob_intro` [5] – who. `$name $rank $faction`
- `bzm_ob_days_short` [4] – survived 1–3 days. `$days`
- `bzm_ob_days_mid` [4] – 4–14 days. `$days`
- `bzm_ob_days_long` [4] – 15–60 days. `$days`
- `bzm_ob_days_legend` [3] – more than 60 days. `$days`
- Cause, `$killer $place $time $weather` available in all:
  `bzm_ob_cause_stalker` [4], `bzm_ob_cause_mutant` [4], `bzm_ob_cause_anomaly` [3],
  `bzm_ob_cause_radiation` [3], `bzm_ob_cause_psy` [3], `bzm_ob_cause_emission` [3],
  `bzm_ob_cause_psi_storm` [2], `bzm_ob_cause_bleeding` [3], `bzm_ob_cause_fall` [3],
  `bzm_ob_cause_explosion` [3], `bzm_ob_cause_fire` [2], `bzm_ob_cause_hunger` [2],
  `bzm_ob_cause_thirst` [2], `bzm_ob_cause_self` [2], `bzm_ob_cause_unknown` [3],
  `bzm_ob_cause_retired` [3] (not dead: left the Zone / retired; `$place` = last place)
- Stat lines (engine picks 1–2):
  `bzm_ob_stat_kills` [3] (`$count $targets` – most killed faction),
  `bzm_ob_stat_mutants` [3] (`$count $targets` – most killed mutant kind),
  `bzm_ob_stat_employer` [3] (`$count $faction`), `bzm_ob_stat_artefacts` [3] (`$count`),
  `bzm_ob_stat_longshot` [2] (`$dist $weapon`), `bzm_ob_stat_pacifist` [2],
  `bzm_ob_stat_stashes` [2] (`$count`), `bzm_ob_stat_walked` [2] (`$km`)
- `bzm_ob_legacy_money` [3] – what was left behind. `$money $weapon`
- `bzm_ob_legacy_nothing` [2] – died with nothing.
- `bzm_ob_closing` [5] – a last line ("The Zone keeps what it takes.").

Headlines (one short line for lists, no final period):
- `bzm_hl_stalker`, `bzm_hl_mutant`, `bzm_hl_anomaly`, `bzm_hl_radiation`, `bzm_hl_psy`,
  `bzm_hl_emission`, `bzm_hl_psi_storm`, `bzm_hl_bleeding`, `bzm_hl_fall`,
  `bzm_hl_explosion`, `bzm_hl_fire`, `bzm_hl_hunger`, `bzm_hl_thirst`, `bzm_hl_self`,
  `bzm_hl_unknown`, `bzm_hl_retired`, `bzm_hl_alive` – exactly [1] variant each
  (`_1` only), using `$killer` and `$level`, e.g. `Killed by $killer, $level`.
