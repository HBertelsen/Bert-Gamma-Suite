![Acquaintances](img/banner.png)

# Acquaintances

Stalkers you meet remember you. You hear when they die.

**[Download 0.1.1](https://github.com/HBertelsen/Bert-Gamma-Suite/releases/download/acquaintances-v0.1.1/Bert_Acquaintances_0.1.1.zip)** (zip for Mod Organizer 2)

- **Greetings.** Old contacts greet you by name.
- **Death notices.** A PDA message when one of them dies.
- **Contacts.** Everyone you know, in a window and a PDA tab.

Needs G.A.M.M.A. or Anomaly 1.5.3. MCM optional. Install with Mod Organizer 2.

![Greetings and a death notice in the PDA feed](img/mock_greetings.png)

<details>
<summary>Version history (0.1.1 – 2026-12-12 – crash fix)</summary>

**0.1.1 – 2026-12-12 – crash fix** (current)

- Fixed the same load crash as in The Zone Remembers 0.3.1: the Contacts tab in the PDA was
  added in `on_game_start`, before the PDA menu exists (access violation in
  `get_pda_menu`). It is now added in `actor_on_first_update`.

**0.1.0 – 2026-12-12**

First build: acquaintances from talk, trade, companions and helping the wounded; reunion
greetings by relationship and situation; death notices online and offline; Contacts window
and PDA tab; Zone Memory timeline and Last Words integration; MCM options.

</details>

[Details](../../mods/acquaintances/README.md)
