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
    ("zone_memory", "Zone Memory", "your character's diary and every run you played"),
    ("last_words", "Last Words", "notes on the dead, written from what really happened"),
    ("acquaintances", "Acquaintances", "people remember you, and you hear when they die"),
    ("dreams", "Dreams & Nightmares", "the last few days follow you into sleep"),
]

zm_day = next(j for j in S["zm"]["journal"] if j["kind"] == "day")
zm_last = next((j for j in S["zm"]["journal"] if j["kind"] == "last"), None)

MODS = {
    "zone_memory": {
        "title": "Zone Memory",
        "version": "0.1.1",
        "tagline": "Your character keeps a diary of every day in the Zone. Every run you ever played stays in the main menu.",
        "pitch": "Ironman runs end, and with them everything you lived through. Zone Memory keeps it: a first-person journal written from what actually happened, and a Past Runs screen in the main menu with the story, the journal, a timeline and a page of nerd stats for every character you ever played.",
        "features": [
            ("A diary that writes itself", "Every in-game day your character writes an entry from what really happened: the bandits at the car park, the bloodsucker in the tunnel, the emission sat out in a cellar. Low psy makes it whisper, exhaustion makes it short. Read it in the PDA or on a hotkey, and add your own notes."),
            ("Past Runs in the main menu", "The fallen, the retired and the ones still out there. Each run has an obituary and your own epitaph, the full journal with the last unfinished entry, a timeline, the gear you died with, and a text export."),
            ("Nerd stats", "Per faction: killed, damage dealt and taken, jobs, money traded, goodwill. Per mutant and per weapon: kills, hit %, headshots, longest kill, jams. Body damage by type and body part, places, records."),
            ("A graveyard across runs", "What kills you most, the deadliest places, the average lifespan, a hall of fame. When a new character reaches the place a former one died, stalkers tell the story."),
            ("Built for ironman", "The run is archived before the game deletes your saves. Extra ironman lives become lost lives in the story. Normal runs can be retired by hand."),
        ],
        "quotes": [
            ("From a journal, " + zm_day["header"], zm_day["text"]),
            ("From the obituary", S["zm"]["obituary"]),
        ] + ([("The last entry, unfinished", zm_last["text"])] if zm_last else []),
        "images": [
            ("mock_journal.png", "The journal in the PDA or on a hotkey. Entries from the other Living Zone addons are marked (found note) and (dream)."),
            ("mock_past_runs.png", "Past Runs: every character, with the story of how each one ended."),
        ],
        "shots": [("shot_past_runs.png", "Past Runs in the main menu"), ("shot_nerd_stats.png", "Nerd stats of a long run")],
        "requirements": ["S.T.A.L.K.E.R. Anomaly 1.5.3 with modded exes (G.A.M.M.A. has them); DXML for the main-menu button", "MCM for options (defaults work without it)", "Dynamic PDA tabs for the Journal tab (G.A.M.M.A. has them); otherwise use the hotkey"],
        "options": [("Write a journal", "on"), ("Write quiet days too", "on"), ("Notify on new entry", "on"), ("Events per entry", "4"), ("Journal hotkey", "none"), ("Journal tab in the PDA", "on"), ("Count deaths in normal runs", "on"), ("Rumours of the fallen", "on"), ("Archive interval", "10 min")],
        "together": [
            ("Last Words", "notes you read are copied into your journal"),
            ("Acquaintances", "when someone you know dies, the timeline says so"),
            ("Dreams & Nightmares", "dreams go into the journal, and you may dream of your own fallen characters"),
        ],
        "limits": ["Not yet tested in a running game. Every callback is guarded; errors are logged once with !BZM and the game carries on.", "One UI layout for 4:3 and 16:9."],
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
            ("Zone Memory", "notes you read go into your journal"),
        ],
        "limits": ["Not yet tested in a running game. Errors are logged once with !BLW and the game carries on.", "Story characters, traders and zombified stalkers never carry notes.", "Stalkers killed by an anomaly carry no note: the game only reports deaths with a stalker or mutant as the killer."],
    },
    "acquaintances": {
        "title": "Acquaintances",
        "version": "0.1.0",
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
        "options": [("Greetings", "on"), ("Greeting chance", "75 %"), ("Greeting distance", "8 m"), ("They call you by", "first name"), ("New contact message", "on"), ("Death notices", "on"), ("Death notices for", "people met more than once"), ("Zone Memory timeline", "on"), ("Contacts window key", "none"), ("Contacts tab in the PDA", "on")],
        "together": [
            ("Last Words", "an acquaintance always leaves a note, and part of it is written to you"),
            ("Zone Memory", "deaths of acquaintances go into the timeline"),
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
            ("Your fallen characters", "With Zone Memory installed you may dream of a character you played before and lost, without knowing why the face is familiar. Dreams go into the journal."),
        ],
        "quotes": [(S["bdr"][k]["title"], S["bdr"][k]["text"]) for k in ("nightmare", "peace", "strange") if k in S["bdr"]],
        "images": [("mock_dream.png", "The dream appears on a black screen right after you wake, and closes on a click or a key.")],
        "shots": [("shot_dream.png", "A dream after waking in a shelter")],
        "requirements": ["S.T.A.L.K.E.R. Anomaly 1.5.3 (G.A.M.M.A. works); no DXML, no file overrides", "MCM for options (defaults work without it)"],
        "options": [("Dream chance", "60 %"), ("Minimum sleep", "3 h"), ("Nightmares cost psy health", "on"), ("Nightmare psy cost", "10 %"), ("Dream of fallen characters", "on"), ("Fallen characters", "30 %"), ("Write dreams in the journal", "on"), ("Last dream key", "none")],
        "together": [("Zone Memory", "dreams go into your journal, and you may dream of your own fallen characters")],
        "limits": ["Not yet tested in a running game. Errors are logged once with !BDR and the game carries on.", "The dream screen uses stock textures; report it if it looks grey rather than black."],
    },
}

THEME = {
    "zone_memory": {"band": "#3e5a4c", "bg": "#e6e7e0", "bgd": "#18201c", "ink": "#1e2833", "inkd": "#e3e6df", "acc": "#3e5a4c", "accd": "#9cc5ae", "quote": "'Marck Script',cursive", "qsize": "22px", "qcol": "#2b3f8c", "qcold": "#aab9ec", "qbg": "#eeede6", "qbgd": "#222b33"},
    "last_words": {"band": "#3b342c", "bg": "#ece6da", "bgd": "#1e1a16", "ink": "#2c2620", "inkd": "#ece4d4", "acc": "#7a2e22", "accd": "#dc9a87", "quote": "'Neucha',cursive", "qsize": "21px", "qcol": "#2f2d2a", "qcold": "#2f2d2a", "qbg": "#c4a77f", "qbgd": "#c4a77f"},
    "acquaintances": {"band": "#5f5f43", "bg": "#e8e8dc", "bgd": "#1d1e17", "ink": "#23261b", "inkd": "#eceadb", "acc": "#5f5f43", "accd": "#cfcf9e", "quote": "'PT Serif',Georgia,serif", "qsize": "18px", "qcol": "#1f271c", "qcold": "#1f271c", "qbg": "#b4bea3", "qbgd": "#b4bea3"},
    "dreams": {"band": "#11161c", "bg": "#11161c", "bgd": "#11161c", "ink": "#dfe3e6", "inkd": "#dfe3e6", "acc": "#8fb0c2", "accd": "#8fb0c2", "quote": "'PT Serif',Georgia,serif", "qsize": "19px", "qcol": "#c9d3d9", "qcold": "#c9d3d9", "qbg": "#000000", "qbgd": "#000000"},
}


def md(mod, c):
    L = []
    L.append(f"![{c['title']}](img/banner.png)\n")
    L.append(f"# {c['title']}\n")
    L.append(f"*{c['tagline']}*  \nAn addon for S.T.A.L.K.E.R. Anomaly 1.5.3 and G.A.M.M.A. by Bert. Version {c['version']}. Part of the Living Zone addons.\n")
    L.append(c["pitch"] + "\n")
    L.append("## What it does\n")
    for t, d in c["features"]:
        L.append(f"- **{t}.** {d}")
    L.append("")
    for img, cap in c["images"]:
        L.append(f"![{cap}](img/{img})  \n*{cap}*\n")
    L.append("## Real text from the addon\n")
    L.append("Generated by the addon's own code during a test run, not written for this page.\n")
    for who, text in c["quotes"]:
        L.append(f"**{who}**\n")
        L.append("> " + dash(text) + "\n")
    L.append("## How it works\n")
    L.append(f"![How {c['title']} works](img/how_it_works.png)\n")
    L.append("## Screenshots\n")
    L.append("In-game screenshots are coming. The images above are mockups made from real addon text; the in-game look differs.\n")
    for img, cap in c["shots"]:
        L.append(f"![{cap}](img/{img})  \n*{cap}*\n")
    L.append("## Install\n")
    L.append("Install with Mod Organizer 2 like any addon (the archive has `gamedata/` at the root). It overrides no existing file, so the load order does not matter. Works on an existing save.\n")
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
<p class="meta">An addon for S.T.A.L.K.E.R. Anomaly 1.5.3 and G.A.M.M.A. by Bert, version {e(c['version'])}. Part of the Living Zone addons.</p>
<p class="pitch">{e(c['pitch'])}</p>
<h2>What it does</h2>
<ul>{feats}</ul>
{figs}
<h2>Real text from the addon</h2>
<p class="note">Generated by the addon's own code during a test run, not written for this page.</p>
<div class="quotes">{quotes}</div>
<h2>How it works</h2>
<figure><img src="img/how_it_works.png" alt="How {e(c['title'])} works, step by step" loading="lazy"></figure>
<h2>Screenshots</h2>
<p class="note">In-game screenshots are coming. The images above are mockups made from real addon text; the in-game look differs.</p>
{shots}
<h2>Install</h2>
<p>Install with Mod Organizer 2 like any addon (the archive has gamedata at the root). It overrides no existing file, so the load order does not matter. Works on an existing save.</p>
<ul>{reqs}</ul>
<h2>Options</h2>
<table><tbody>{opts}</tbody></table>
<h2>Works with the other Living Zone addons</h2>
<p>All optional. Each part switches on only when the other addon is installed.</p>
<ul>{tog}</ul>
<p class="note">The family:</p>
<ul>{fam}</ul>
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
