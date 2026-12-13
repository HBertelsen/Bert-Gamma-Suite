#!/usr/bin/env python3
"""Builds the mod pages: modpages/<mod>/README.md (GitHub / ModDB) and
modpages/<mod>/index.html (a standalone web page) from one content source.
Quotes come from sample_text.json, written by the addons' own composers.
Usage: python3 tools/modpages/build_pages.py"""
import html
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
S = json.load(open(os.path.join(HERE, "sample_text.json")))


def dash(s):
    return s.replace(" -- ", " – ").replace("--", "–")


FAMILY = [
    ("zone_memory", "The Zone Remembers", "a former life is never forgotten; built for Invictus"),
    ("last_words", "Last Words", "notes on the dead, written from what really happened"),
    ("acquaintances", "Acquaintances", "people remember you, and you hear when they die"),
    ("dreams", "Dreams & Nightmares", "the last few days follow you into sleep"),
]

zm_day = next(j for j in S["zm"]["journal"] if j["kind"] == "day")
zm_last = next((j for j in S["zm"]["journal"] if j["kind"] == "last"), None)

MODS = {
    "zone_memory": {
        "title": "The Zone Remembers",
        "version": "0.3.1",
        "tagline": "A former life is never forgotten. Built for Invictus: every run, how far it got, and how it ended.",
        "pitch": "An Invictus attempt is one life of a hundred hours or more, and when it ends, everything is gone. The Zone Remembers keeps it: a clean run timer, a diary written from what actually happened, a live check of every Invictus condition, your progress through the three Lost to the Zone storylines, how the run grew day by day, what you carried, and the last minute before it ended. Formerly Zone Memory.",
        "features": [
            ("A clean run timer", "Your run's play time in a corner of the HUD, 47:12:09, muted and without a box. It counts only real play (not menus, pause, loading or sleep), the hours go past 24, it never resets, and it lives in your save. Nothing else on screen unless you turn it on: thirteen optional lines (day, session, kills, accuracy, money, storyline steps and more), all off by default. Past Runs shows the run time, sessions, saves and the splits: the run time at every step of the road."),
            ("Invictus watch", "A live checklist of G.A.M.M.A.'s Invictus conditions: story mode, ironman from day 1, never died twice, hardest gameplay and progression difficulty, never changed, no debug. The moment one is lost you are told why, and the day is written down. Read-only: it cannot cost you the achievement."),
            ("Lost to the Zone progress", "Living Legend, Mortal Sin and Operation Afterglow step by step (20, 20 and 10 steps), with the day of each step and the game's own title for the next one. Right even when installed mid-run."),
            ("Growth and the road", "A snapshot of every day shown as bar rows: rank, money, carried value, kills, story steps, distance. The run split into chapters at rank-ups, story steps and first visits, with the loadout you carried."),
            ("The ghost of your best run", "Your furthest former character on the same day, side by side with you. A message when you outlive them, and when you get further in the story."),
            ("Where they fell, and the last minute", "Stand where a former character died and the Zone reminds you. A dead run keeps its final two minutes: every hit, heal and kill, and the medkits still in the backpack."),
            ("A diary that writes itself", "Every in-game day your character writes an entry from what really happened, in a mood that fits it. Read it in the PDA or on a hotkey, and add your own notes."),
            ("Past Runs, memorial and records", "Every character you played, with obituary, epitaph, journal, timeline, nerd stats per faction, mutant and weapon, gear, an Invictus badge, a memorial wall and personal records. Export a full text or a short card for Discord."),
        ],
        "quotes": [
            ("Invictus, on the Progress tab", next((i["text"] for i in S["zm"].get("progress_live", []) if i.get("style") == "body"), "")),
            ("The ghost of the best run", " ".join(i.get("text") or "" for i in S["zm"].get("ghost", []) if i.get("style") in ("body", "muted"))),
            ("From a journal, " + zm_day["header"], zm_day["text"]),
            ("From the obituary", S["zm"]["obituary"]),
        ] + ([("The last entry, unfinished", zm_last["text"])] if zm_last else []),
        "images": [
            ("mock_timer.png", "The run timer on the HUD, and the Run time with splits in Past Runs. Numbers from a simulated run over three evenings."),
            ("mock_progress.png", "The Progress tab: Invictus, the three storylines, growth, the road, and the ghost of your best run."),
            ("mock_last_minute.png", "A dead run keeps its last minute and what was left in the backpack."),
            ("mock_journal.png", "The journal in the PDA or on a hotkey. Entries from the other Living Zone addons are marked (found note) and (dream)."),
            ("mock_past_runs.png", "Past Runs in the main menu: every character, with the story of how each one ended."),
        ],
        "shots": [("shot_progress.png", "The Progress tab of a long Invictus run"), ("shot_past_runs.png", "Past Runs in the main menu"), ("shot_nerd_stats.png", "Nerd stats of a long run")],
        "requirements": ["S.T.A.L.K.E.R. Anomaly 1.5.3 with modded exes (G.A.M.M.A. has them); DXML for the main-menu button", "MCM for options (defaults work without it)", "Dynamic PDA tabs for the Journal tab (G.A.M.M.A. has them); otherwise use the hotkey", "Updating from Zone Memory 0.1: replace it; your archive and saves carry over"],
        "options": [("Write a journal", "on"), ("Write quiet days too", "on"), ("Notify on new entry", "on"), ("Events per entry", "4"), ("Journal hotkey", "none"), ("Journal tab in the PDA", "on"), ("Count deaths in normal runs", "on"), ("Rumours of the fallen", "on"), ("Archive interval", "10 min"), ("Invictus watch", "on"), ("Ghost of your best run", "on"), ("Where they fell", "on"), ("Last minute", "on"), ("Show the run timer", "on"), ("Timer hotkey", "none"), ("Timer corner", "top right"), ("Timer size / colour", "medium / grey"), ("Show seconds", "on"), ("Lines under the timer (13)", "all off")],
        "together": [
            ("Last Words", "notes you read are copied into your journal"),
            ("Acquaintances", "when someone you know dies, the timeline says so"),
            ("Dreams & Nightmares", "dreams go into the journal, and you may dream of your own fallen characters"),
        ],
        "limits": ["Not yet tested in a running game. Every callback is guarded; errors are logged once with !BZM and the game carries on.", "One UI layout for 4:3 and 16:9.", "Runs archived before 0.2 have no day-by-day record: their Progress tab says so.", "The run timer counts from the moment the addon first saw the run; runs archived before 0.3 have no splits."],
    },
    "last_words": {
        "title": "Last Words",
        "version": "0.1.0",
        "tagline": "Some of the dead carry a note. It was written by them, about what really happened to them.",
        "pitch": "A dead stalker may have a crumpled note on them. It is not a random line from a list: it knows their faction and rank, the mates still alive in the squad and the ones they lost, where they were heading, the place, the hour, and what killed them.",
        "features": [
            ("Written from the facts", "Faction, rank, squad mates alive and lost, where the squad came from and where it was going, place, time, weather and the real cause of death: a bloodsucker, a Duty patrol, an Electro, the emission, a psi storm, bleeding out."),
            ("Many voices", "About 200 hand-written lines. Duty reports to headquarters, Monolith prays, Sin talks about the Zone as a mouth, bandits curse, loners joke. Written on whatever was at hand: a vodka label, the back of a map, a cigarette packet."),
            ("Some notes lead somewhere", "A quarter of the notes point to a real stash, marked on your PDA when you read them."),
            ("Notes to you", "With Acquaintances installed, a stalker who knew you always leaves a note, and part of it is written to you by name."),
        ],
        "quotes": [
            ("Found on " + S["lw"]["friend_note"]["name"] + ", who knew the player", S["lw"]["friend_note"]["head"] + " " + S["lw"]["friend_note"]["body"] + " " + S["lw"]["friend_note"]["sign"]),
            ("Found on " + S["lw"]["stranger_note"]["name"] + ", a stranger", S["lw"]["stranger_note"]["head"] + " " + S["lw"]["stranger_note"]["body"] + " " + S["lw"]["stranger_note"]["sign"]),
        ],
        "images": [("mock_note.png", "Reading a note. The text is kept in your save, so it stays the same.")],
        "shots": [("shot_note_in_corpse.png", "The note in a body's inventory"), ("shot_note_window.png", "The note window in game")],
        "requirements": ["S.T.A.L.K.E.R. Anomaly 1.5.3 (G.A.M.M.A. works); no DXML, no file overrides", "MCM for options (defaults work without it)"],
        "options": [("Chance of a note", "20 %"), ("Veterans write more", "on"), ("Notes with a stash", "25 %"), ("Copy notes to the journal", "on")],
        "together": [
            ("Acquaintances", "people who knew you always leave a note, partly written to you"),
            ("The Zone Remembers", "notes you read go into your journal"),
        ],
        "limits": ["Not yet tested in a running game. Errors are logged once with !BLW and the game carries on.", "Story characters, traders and zombified stalkers never carry notes.", "Stalkers killed by an anomaly carry no note: the game only reports deaths with a stalker or mutant as the killer."],
    },
    "acquaintances": {
        "title": "Acquaintances",
        "version": "0.1.1",
        "tagline": "People you talk to, trade with and fight beside remember you. When one of them dies, you hear about it.",
        "pitch": "The Zone is full of people you meet once and never think about again. Acquaintances makes them stay: they remember how you met and what you did together, greet you by name when you meet again, and when one of them dies, anywhere in the Zone, the PDA tells you.",
        "features": [
            ("You become someone to them", "Talk to a stalker, trade, walk together as companions, or get a wounded one back on their feet. They remember where and when, how often, and what you did."),
            ("Reunions", "On another day they greet you by name, in a way that fits: the trader, the comrade, the one you saved, someone you have not seen for weeks, a faction that has turned on you. They notice when you look half dead, or when it is the middle of the night. Once a day at most."),
            ("Death notices", "When an acquaintance dies, even on another level, a PDA message tells you how and where, and remembers where you met. By default only for people you met more than once."),
            ("Contacts", "A window on a hotkey and a PDA tab: everyone you know, alive or fallen, with relationship, first meeting, last sighting and what you did together."),
        ],
        "quotes": [(g["name"] + ", " + g["faction"], g["text"]) for g in S["bac"]["greetings"]] + [("PDA network", S["bac"]["death_notice"])],
        "images": [
            ("mock_greetings.png", "Greetings and a death notice arrive as PDA messages with the stalker's portrait."),
            ("mock_contacts.png", "The Contacts window. The same list is a tab in the PDA."),
        ],
        "shots": [("shot_greeting.png", "A greeting in a base"), ("shot_contacts_pda.png", "The Contacts tab in the PDA")],
        "requirements": ["S.T.A.L.K.E.R. Anomaly 1.5.3 (G.A.M.M.A. works); no DXML, no file overrides", "MCM for options (defaults work without it)", "Dynamic PDA tabs for the Contacts tab (G.A.M.M.A. has them); otherwise use the hotkey"],
        "options": [("Greetings", "on"), ("Greeting chance", "75 %"), ("Greeting distance", "8 m"), ("They call you by", "first name"), ("New contact message", "on"), ("Death notices", "on"), ("Death notices for", "people met more than once"), ("The Zone Remembers timeline", "on"), ("Contacts window key", "none"), ("Contacts tab in the PDA", "on")],
        "together": [
            ("Last Words", "an acquaintance always leaves a note, and part of it is written to you"),
            ("The Zone Remembers", "deaths of acquaintances go into the timeline"),
        ],
        "limits": ["Not yet tested in a running game. Errors are logged once with !BAC and the game carries on.", "Greetings are PDA messages; NPCs do not speak them aloud.", "At most 300 people are kept; the least important go first."],
    },
    "dreams": {
        "title": "Dreams & Nightmares",
        "version": "0.1.0",
        "tagline": "Sleep is more than a time skip. The last few days follow you into it.",
        "pitch": "After a real sleep you may wake up remembering a dream. It is woven from your last three days: what you killed, what nearly killed you, who died, where you were. A near-death brings a nightmare, quiet days a quiet dream, and now and then the Zone sends something strange.",
        "features": [
            ("From what happened", "Mutants and people you killed, the thing that nearly got you, a companion who died, places, an emission, an artefact, money, rain. Each becomes an image in the dream."),
            ("Four moods", "Nightmare after a near-death, a lost companion, low psy, a bloody day, an emission or a boss mutant. A quiet dream after quiet days. A memory most nights. A strange one when the Zone feels like it."),
            ("Nightmares cost something", "Waking from one takes a little psy health. You can turn it off."),
            ("Your fallen characters", "With The Zone Remembers installed you may dream of a character you played before and lost, without knowing why the face is familiar. Dreams go into the journal."),
        ],
        "quotes": [(S["bdr"][k]["title"], S["bdr"][k]["text"]) for k in ("nightmare", "peace", "strange") if k in S["bdr"]],
        "images": [("mock_dream.png", "The dream appears on a black screen right after you wake, and closes on a click or a key.")],
        "shots": [("shot_dream.png", "A dream after waking in a shelter")],
        "requirements": ["S.T.A.L.K.E.R. Anomaly 1.5.3 (G.A.M.M.A. works); no DXML, no file overrides", "MCM for options (defaults work without it)"],
        "options": [("Dream chance", "60 %"), ("Minimum sleep", "3 h"), ("Nightmares cost psy health", "on"), ("Nightmare psy cost", "10 %"), ("Dream of fallen characters", "on"), ("Fallen characters", "30 %"), ("Write dreams in the journal", "on"), ("Last dream key", "none")],
        "together": [("The Zone Remembers", "dreams go into your journal, and you may dream of your own fallen characters")],
        "limits": ["Not yet tested in a running game. Errors are logged once with !BDR and the game carries on.", "The dream screen uses stock textures; report it if it looks grey rather than black."],
    },
}

MODS["gamma60"] = {
    "title": "GAMMA 60%",
    "version": "0.1.0",
    "standalone": True,
    "tagline": "G.A.M.M.A. on a keyboard without F-keys, numpad or arrows. The Quick Action Wheel on the middle mouse button.",
    "pitch": "A 60% keyboard has no F-row, numpad, arrows or Home/End/Insert/Delete, and G.A.M.M.A. puts several bindings there. GAMMA 60% moves them to keys you have, and puts the Quick Action Wheel on the middle mouse button, which the MCM key picker cannot capture.",
    "features": [
        ("Quick Action Wheel on middle mouse", "Written straight into the wheel's MCM setting. Hold mode works: the game reports a held mouse button. Quick melee moves from the middle button to Z so the two never fire together."),
        ("Numpad and arrows moved", "Companion orders go to , . / ; ' and the HUD toggle to \\. Hideout Furniture placement leaves the arrows for [ ] = -."),
        ("Never takes a key you use", "Only actions still on G.A.M.M.A.'s default key move. If the new key is in use, that move is skipped and you are told why. Your side buttons and anything else you bound stay yours."),
        ("Change anything, undo everything", "Every new key has a picker in MCM. Apply now, or Restore G.A.M.M.A. layout to put everything back."),
    ],
    "quotes": [],
    "diagram": None,
    "images": [("layout.png", "Where everything goes: the moved keys on a 60% keyboard, and the middle mouse button.")],
    "shots": [("shot_mcm.png", "The GAMMA 60% page in MCM")],
    "requirements": ["G.A.M.M.A. (Anomaly 1.5.3 with modded exes) and MCM", "Quick Action Wheel and Hideout Furniture are optional: without them those parts are skipped"],
    "options": [("Keep the 60% layout", "on"), ("Quick Action Wheel on middle mouse", "on"), ("Quick melee key", "Z"), ("Move the numpad bindings", "on"), ("Companion orders", ", . / ; '"), ("HUD on/off", "\\"), ("Move Hideout Furniture placement keys", "on"), ("Furniture keys", "[ ] = -"), ("Apply now / Restore G.A.M.M.A. layout", "buttons")],
    "together": [],
    "limits": ["Not yet tested in a running game. The PDA message and Options > Controls show what changed.", "Quick use 1-4, quick save and load, screenshot, pause, console and debugger stay on the Fn layer on purpose."],
}

MODS["pda_chat"] = {
    "title": "Modern PDA Chat",
    "version": "0.1.0",
    "standalone": True,
    "tagline": "A cleaner PDA message feed: a modern font, less room, easier to read.",
    "pitch": "Everything that pops up in the PDA message feed (news, stalker chatter, task updates, traders, other addons) gets a modern font, takes less room and is easier to read on any scene. The PDA's own message log gets the same look.",
    "features": [
        ("A modern font", "Roboto Condensed, compact and clear, made for the game in one size per screen height from 720p to 4K, so it is sharp and the same size everywhere. Latin and Cyrillic, with proper quotes and dashes."),
        ("Less room", "Smaller pictures, tighter lines, a column about two thirds as wide as the game's, and a little air between messages."),
        ("Easier to read", "The sender on the left in an accent colour, the time on the right in a muted grey, the text below in soft white. A dark, see-through panel with a thin coloured bar behind each message, fading out with it."),
        ("No files replaced", "The layout is changed with DXML as the game loads it and the font is added with DLTX, so other UI addons keep working and the load order does not matter."),
    ],
    "quotes": [],
    "diagram": None,
    "images": [("preview.png", "Four messages as the mod draws them, at 1920 x 1080 and 1:1 pixels: the default look, and teal with a dark panel, small pictures and no time. The pictures and the scene are stand-ins.")],
    "shots": [("shot_feed.png", "The message feed in game")],
    "requirements": ["G.A.M.M.A., or Anomaly 1.5.3 with modded exes (DXML, DLTX, and the on_news_received callback for the panel and the sender/time layout)", "MCM for options (defaults work without it)"],
    "options": [("New look for PDA messages", "on"), ("Modern font", "on"), ("Panel behind each message", "light"), ("Accent colour", "amber"), ("Column width", "normal"), ("Pictures", "normal"), ("Show the time", "on"), ("Same look in the PDA's message log", "on")],
    "together": [],
    "limits": ["Not yet tested in a running game. Errors are logged once per message with !BPC and the game carries on.", "The modern font takes the place of Arial 14, which the game also uses for item counts, some hints and a few option labels.", "One font weight and no kerning: the game's font format has neither."],
}

THEME = {
    "zone_memory": {"band": "#3e5a4c", "bg": "#e6e7e0", "bgd": "#18201c", "ink": "#1e2833", "inkd": "#e3e6df", "acc": "#3e5a4c", "accd": "#9cc5ae", "quote": "'Marck Script',cursive", "qsize": "22px", "qcol": "#2b3f8c", "qcold": "#aab9ec", "qbg": "#eeede6", "qbgd": "#222b33"},
    "last_words": {"band": "#3b342c", "bg": "#ece6da", "bgd": "#1e1a16", "ink": "#2c2620", "inkd": "#ece4d4", "acc": "#7a2e22", "accd": "#dc9a87", "quote": "'Neucha',cursive", "qsize": "21px", "qcol": "#2f2d2a", "qcold": "#2f2d2a", "qbg": "#c4a77f", "qbgd": "#c4a77f"},
    "acquaintances": {"band": "#5f5f43", "bg": "#e8e8dc", "bgd": "#1d1e17", "ink": "#23261b", "inkd": "#eceadb", "acc": "#5f5f43", "accd": "#cfcf9e", "quote": "'PT Serif',Georgia,serif", "qsize": "18px", "qcol": "#1f271c", "qcold": "#1f271c", "qbg": "#b4bea3", "qbgd": "#b4bea3"},
    "gamma60": {"band": "#39403b", "bg": "#e6e8e4", "bgd": "#1b1f22", "ink": "#1d2124", "inkd": "#e9ecea", "acc": "#3d6d64", "accd": "#8fd0c3", "quote": "'PT Serif',Georgia,serif", "qsize": "18px", "qcol": "#1d2124", "qcold": "#e9ecea", "qbg": "#d9ddd8", "qbgd": "#24292c"},
    "pda_chat": {"band": "#232823", "bg": "#e6e7e3", "bgd": "#161a17", "ink": "#1c211d", "inkd": "#e6e8e3", "acc": "#9a6a1c", "accd": "#e8bc70", "quote": "'PT Serif',Georgia,serif", "qsize": "18px", "qcol": "#1c211d", "qcold": "#e6e8e3", "qbg": "#d9dcd6", "qbgd": "#222823"},
    "dreams": {"band": "#11161c", "bg": "#11161c", "bgd": "#11161c", "ink": "#dfe3e6", "inkd": "#dfe3e6", "acc": "#8fb0c2", "accd": "#8fb0c2", "quote": "'PT Serif',Georgia,serif", "qsize": "19px", "qcol": "#c9d3d9", "qcold": "#c9d3d9", "qbg": "#000000", "qbgd": "#000000"},
}


def md(mod, c):
    L = []
    L.append(f"![{c['title']}](img/banner.png)\n")
    L.append(f"# {c['title']}\n")
    L.append(f"*{c['tagline']}*  \nAn addon for S.T.A.L.K.E.R. Anomaly 1.5.3 and G.A.M.M.A. by Bert. Version {c['version']}." + ("" if c.get("standalone") else " Part of the Living Zone addons.") + "\n")
    L.append(c["pitch"] + "\n")
    L.append("## What it does\n")
    for t, d in c["features"]:
        L.append(f"- **{t}.** {d}")
    L.append("")
    for img, cap in c["images"]:
        L.append(f"![{cap}](img/{img})  \n*{cap}*\n")
    if c["quotes"]:
        L.append("## Real text from the addon\n")
        L.append("Generated by the addon's own code during a test run, not written for this page.\n")
        for who, text in c["quotes"]:
            L.append(f"**{who}**\n")
            L.append("> " + dash(text) + "\n")
    if c.get("diagram", "how_it_works.png"):
        L.append("## How it works\n")
        L.append(f"![How {c['title']} works](img/how_it_works.png)\n")
    L.append("## Screenshots\n")
    L.append("In-game screenshots are coming." + ("" if c.get("standalone") else " The images above are mockups made from real addon text; the in-game look differs.") + "\n")
    for img, cap in c["shots"]:
        L.append(f"![{cap}](img/{img})  \n*{cap}*\n")
    L.append("## Install\n")
    L.append("Install with Mod Organizer 2 like any addon (the archive has `gamedata/` at the root). It overrides no existing file, so the load order does not matter. Works on an existing save.\n")
    if c.get("standalone"):
        L.append("**Requirements**\n")
        for r in c["requirements"]:
            L.append(f"- {r}")
        L.append("")
        L.append("## Options (MCM)\n")
        L.append("| Option | Default |\n|---|---|")
        for o, d in c["options"]:
            L.append(f"| {o} | {d} |")
        L.append("")
        L.append("## Known limits\n")
        for l in c["limits"]:
            L.append(f"- {l}")
        L.append("")
        L.append(f"Technical details, uninstall and how it works: [mods/{mod}/README.md](../../mods/{mod}/README.md).\n")
        return "\n".join(L)
    L.append("**Requirements**\n")
    for r in c["requirements"]:
        L.append(f"- {r}")
    L.append("")
    L.append("## Options (MCM)\n")
    L.append("| Option | Default |\n|---|---|")
    for o, d in c["options"]:
        L.append(f"| {o} | {d} |")
    L.append("")
    L.append("## Works with the other Living Zone addons\n")
    L.append("All optional. Each part switches on only when the other addon is installed.\n")
    for t, d in c["together"]:
        L.append(f"- **{t}**: {d}.")
    L.append("")
    L.append("The family:\n")
    for m, t, d in FAMILY:
        L.append(f"- [{t}](../{m}/README.md): {d}" + (" (this page)" if m == mod else ""))
    L.append("")
    L.append("## Known limits\n")
    for l in c["limits"]:
        L.append(f"- {l}")
    L.append("")
    L.append(f"Technical details, uninstall and notes for modders: [mods/{mod}/README.md](../../mods/{mod}/README.md).\n")
    return "\n".join(L)


def page(mod, c):
    t = THEME[mod]
    e = html.escape
    night = mod == "dreams"
    feats = "".join(f"<li><b>{e(a)}.</b> {e(b)}</li>" for a, b in c["features"])
    figs = "".join(f'<figure><img src="img/{i}" alt="{e(cap)}" loading="lazy"><figcaption>{e(cap)}</figcaption></figure>' for i, cap in c["images"])
    quotes = "".join(f'<figure class="q"><blockquote>{e(dash(txt))}</blockquote><figcaption>{e(who)}</figcaption></figure>' for who, txt in c["quotes"])
    shots = "".join(f'<figure><img src="img/{i}" alt="{e(cap)}" loading="lazy"><figcaption>{e(cap)}</figcaption></figure>' for i, cap in c["shots"])
    opts = "".join(f"<tr><td>{e(o)}</td><td>{e(d)}</td></tr>" for o, d in c["options"])
    reqs = "".join(f"<li>{e(r)}</li>" for r in c["requirements"])
    tog = "".join(f"<li><b>{e(a)}</b>: {e(b)}.</li>" for a, b in c["together"])
    lims = "".join(f"<li>{e(l)}</li>" for l in c["limits"])
    fam = "".join(f"<li>{'<b>' if m == mod else ''}{e(ti)}{'</b>' if m == mod else ''}: {e(d)}</li>" for m, ti, d in FAMILY)
    standalone = c.get("standalone")
    quotes_block = "" if not c["quotes"] else f"""<h2>Real text from the addon</h2>
<p class="note">Generated by the addon's own code during a test run, not written for this page.</p>
<div class="quotes">{quotes}</div>"""
    diagram_block = "" if not c.get("diagram", "how_it_works.png") else f"""<h2>How it works</h2>
<figure><img src="img/how_it_works.png" alt="How {e(c['title'])} works, step by step" loading="lazy"></figure>"""
    family_block = "" if standalone else f"""<h2>Works with the other Living Zone addons</h2>
<p>All optional. Each part switches on only when the other addon is installed.</p>
<ul>{tog}</ul>
<p class="note">The family:</p>
<ul>{fam}</ul>"""
    meta_tail = "" if standalone else " Part of the Living Zone addons."
    shots_note = "In-game screenshots are coming." + ("" if standalone else " The images above are mockups made from real addon text; the in-game look differs.")
    scheme = "dark" if night else "light dark"
    def ld(a, b):
        return a if night else f"light-dark({a},{b})"
    search = f"Mod page for {c['title']}, an immersion addon for S.T.A.L.K.E.R. Anomaly and G.A.M.M.A. It describes what the addon does with a banner, in-game UI mockups made from real generated text, a how-it-works diagram, install steps and options. A game mod showcase page like a ModDB entry."
    return f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<title>{e(c['title'])} mod page</title>
<meta name="claude:search" content="{e(search)}">
<meta name="viewport" content="width=device-width,initial-scale=1">
<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=PT+Sans+Narrow:wght@400;700&family=PT+Serif:ital,wght@0,400;0,700;1,400&family=Marck+Script&family=Neucha&display=swap" rel="stylesheet">
<style>
:root{{color-scheme:{scheme};--bg:{ld(t['bg'], t['bgd'])};--ink:{ld(t['ink'], t['inkd'])};--acc:{ld(t['acc'], t['accd'])};--qc:{ld(t['qcol'], t['qcold'])};--qb:{ld(t['qbg'], t['qbgd'])}}}
:root[data-theme=light]{{color-scheme:{'dark' if night else 'light'}}}:root[data-theme=dark]{{color-scheme:dark}}
*{{box-sizing:border-box;min-width:0}}
html{{scroll-padding-top:24px}}
body{{margin:0;background:var(--bg);color:var(--ink);font:17px/1.6 'PT Serif',Georgia,serif;overflow-x:clip}}
img{{max-width:100%;height:auto;display:block}}
.hero{{background:{t['band']}}}
.hero img{{width:100%;max-width:1280px;margin:0 auto}}
main{{max-width:1040px;margin:0 auto;padding:0 max(5vw,16px) 64px}}
h1{{font:700 clamp(36px,5vw,52px)/1.05 'PT Sans Narrow',sans-serif;margin:40px 0 8px}}
h2{{font:700 30px/1.1 'PT Sans Narrow',sans-serif;margin:56px 0 16px;color:var(--acc)}}
.tag{{font-style:italic;font-size:20px;margin:0 0 6px}}
.meta{{font:400 16px 'PT Sans Narrow',sans-serif;opacity:.75;margin:0 0 22px}}
.pitch{{font-size:19px;max-width:68ch}}
ul{{padding-left:1.2em;max-width:72ch}}li{{margin:0 0 10px}}
figure{{margin:28px 0}}figcaption{{font:400 16px 'PT Sans Narrow',sans-serif;opacity:.8;margin-top:8px}}
figure img{{border-radius:2px}}
.quotes{{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,420px),1fr));gap:22px}}
.q{{margin:0;background:var(--qb);padding:22px 24px;{'border:1px solid #2b3440;' if night else ''}}}
.q blockquote{{margin:0;font:400 {t['qsize']}/1.45 {t['quote']};color:var(--qc)}}
.q figcaption{{color:var(--qc)}}
table{{border-collapse:collapse;width:100%;max-width:640px}}td{{padding:8px 10px;border-bottom:1px solid color-mix(in srgb,var(--ink) 20%,transparent)}}td:last-child{{text-align:right;font-family:'PT Sans Narrow',sans-serif;font-size:18px}}
.note{{font:400 16px 'PT Sans Narrow',sans-serif;opacity:.8}}
a{{color:var(--acc)}}
:focus-visible{{outline:3px solid var(--acc);outline-offset:2px}}
</style></head>
<body>
<div class="hero"><img src="img/banner.png" alt="{e(c['title'])}: {e(c['tagline'])}"></div>
<main>
<h1>{e(c['title'])}</h1>
<p class="meta">An addon for S.T.A.L.K.E.R. Anomaly 1.5.3 and G.A.M.M.A. by Bert, version {e(c['version'])}.{meta_tail}</p>
<p class="pitch">{e(c['pitch'])}</p>
<h2>What it does</h2>
<ul>{feats}</ul>
{figs}
{quotes_block}
{diagram_block}
<h2>Screenshots</h2>
<p class="note">{shots_note}</p>
{shots}
<h2>Install</h2>
<p>Install with Mod Organizer 2 like any addon (the archive has gamedata at the root). It overrides no existing file, so the load order does not matter. Works on an existing save.</p>
<ul>{reqs}</ul>
<h2>Options</h2>
<table><tbody>{opts}</tbody></table>
{family_block}
<h2>Known limits</h2>
<ul>{lims}</ul>
</main>
</body></html>
"""


for mod, c in MODS.items():
    d = os.path.join(ROOT, "modpages", mod)
    os.makedirs(d, exist_ok=True)
    open(os.path.join(d, "README.md"), "w").write(md(mod, c))
    open(os.path.join(d, "index.html"), "w").write(page(mod, c))
    print(mod, "ok")
