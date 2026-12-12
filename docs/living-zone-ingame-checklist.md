# Living Zone addons – in-game test checklist

The addons are unit-tested outside the game. This list is what to check in a real
G.A.M.M.A. game, in about an hour. Errors land in the log with a prefix: `!BZM` (Zone
Memory), `!BLW` (Last Words), `!BAC` (Acquaintances), `!BDR` (Dreams). Every callback is
guarded, so an error is logged once and the game carries on; please send the log lines.

Tip for faster testing: in MCM set Last Words *Chance of a note* to 100, Acquaintances
*Greeting chance* to 100, Dreams *Dream chance* to 100. Put them back afterwards.

## Install

- [ ] All four zips install in MO2 with `gamedata/` at the root, no conflicts shown.
- [ ] A new game starts with no errors in the log. Loading an existing save also works.
- [ ] MCM shows *The Zone Remembers*, *Last Words*, *Acquaintances* and *Dreams and Nightmares*
      with readable labels (no raw ids like `ui_mcm_...`).

## Last Words

- [ ] Kill a stalker (or find one killed by mutants nearby). With chance 100 the body has a
      *Crumpled note* with the letter icon.
- [ ] Right-click: *Read* opens the note window: a heading line, the text, a signature,
      *Put it away* closes it, Esc closes it.
- [ ] The text fits the death: a bloodsucker kill mentions a bloodsucker, a bandit kill
      mentions bandits, an emission death mentions the emission (not the victim's faction).
- [ ] Place names in notes read like the map ("Rookie Village"), never internal names like
      `esc_smart_terrain_2_12`.
- [ ] With *Notes with a stash* at 100: reading the note the first time adds a stash mark on
      the PDA map. Reading it again does not add another.
- [ ] Save, load, read the same note: same text.
- [ ] Story NPCs, traders and zombified stalkers never have a note.

## Acquaintances

- [ ] Talk to a stalker: a short PDA message *New contact: <name>, <faction>.*
- [ ] Trade with a trader: their contact shows *Days you traded: 1*.
- [ ] Recruit a companion: after about 10 seconds the contact shows *Travelled with you as a
      companion*.
- [ ] Help a wounded stalker up with a medkit through the dialog: the contact says they owe
      you their life. A wounded stalker healed by someone else does not count.
- [ ] Sleep or wait to the next day, walk up to someone you know (within 8 m): a PDA message
      from them with their portrait, greeting you by your first name. Only once that day.
- [ ] Two acquaintances side by side: only one greets, the second at least 45 seconds later.
- [ ] An acquaintance you met on two different days dies (or a companion): a PDA message
      from *PDA network* with cause and place. Someone met only once dies silently (still
      shown as fallen in Contacts; *Death notices for* in MCM changes this).
- [ ] After an emission, dead acquaintances are reported as killed by the emission, not by
      their own faction.
- [ ] Contacts: set the *Contacts window key* in MCM and press it. The list shows the living
      first, then the fallen; clicking a name shows portrait, relationship and details.
      Everyone / Alive / Fallen filter the list. Esc and the same key close it.
- [ ] The PDA has a *Contacts* tab with the same list (G.A.M.M.A. dynamic tabs).

## Dreams & Nightmares

- [ ] Sleep 6 hours in a bed, then in a sleeping bag or tent. After the wake-up fade has
      completely finished, a black screen with a title and a few lines appears; it never
      shows during the sleep screen or the wake-up animation.
- [ ] A key press or click in the first second and a half does nothing; after that it closes.
      Left alone, it closes after 30 seconds.
- [ ] Nearly die (health under 20 %) to a mutant, then sleep: usually a nightmare that
      mentions that mutant, and psy health drops a little after waking.
- [ ] Sleep through an emission in a shelter: one dream at most, after waking.
- [ ] A 2-hour nap: no dream.
- [ ] Set *Last dream key* in MCM: it shows the last dream again.
- [ ] Check that the dream screen is black, not grey. If it is grey, report it.

## Together (with The Zone Remembers installed)

- [ ] Read a note: the Journal shows it as *(found note)*.
- [ ] Wake from a dream: the Journal shows it as *(dream)*.
- [ ] An acquaintance dies: the Timeline shows *<name>, someone you knew, died in <level>.*
- [ ] An acquaintance dies near you: their body always has a note, and part of it is
      written to you by name.
- [ ] With a fallen character in Past Runs, sleep a few times: sooner or later a dream
      mentions that character's name (*Fallen characters* in MCM raises the chance).
- [ ] The Zone Remembers journal: day entries are headed *Day N* (no clock time); the timeline
      says *Killed a blind dog for the first time.*

## The Zone Remembers 0.2 (Invictus)

- [ ] New game on story mode, ironman, hardest gameplay and progression difficulty: the
      journal window's *Progress* tab says Invictus is standing and every condition holds.
- [ ] Same with an easier difficulty: Progress says it is not an Invictus run, and why.
- [ ] Change a difficulty setting mid-run (on a throwaway save): a message says Invictus is
      lost and why; Past Runs shows "Invictus: lost" on the run.
- [ ] Finish a Lost to the Zone task: a message names the storyline and the step; the
      Progress tab counts it (e.g. Operation Afterglow 1 / 10) and names the next task.
- [ ] Install on a save that is far into the story: the steps already done are counted at
      once, with one quiet timeline line, no flood of messages.
- [ ] After a few in-game days, Progress shows bar rows (rank, money, carried value, kills,
      story steps, walked) and "The road" with chapters and loadouts.
- [ ] With a dead former character in Past Runs: the Progress tab compares you with them on
      the same day; outliving them gives one message.
- [ ] Walk to where a former character died (same level): one message, never twice.
- [ ] Die on purpose (throwaway character): the Story tab of the dead run shows *The last
      minute* with the hits, heals and kills, and what medicine was left in the backpack.
- [ ] Past Runs, *Export text* also writes `..._card.txt`; paste it into Discord.
- [ ] Graveyard shows the memorial wall and "Furthest in the story".
- [ ] Open an archive from 0.1 (made before this update): every tab opens, new sections say
      "Not recorded".
