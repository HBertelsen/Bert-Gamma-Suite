#!/usr/bin/env python3
"""Builds the mod pages: modpages/<mod>/README.md (GitHub / ModDB) and
modpages/<mod>/index.html (a standalone web page) from one content source.
Quotes come from sample_text.json, written by the addons' own composers.
The version comes from mods/<mod>/README.md and the version history from
mods/<mod>/CHANGELOG.md, so a page is up to date as soon as it is rebuilt.
Usage: python3 tools/modpages/build_pages.py [--check]
  --check: write nothing; list every page that is missing or out of date, and
           every addon in mods/ without a page (exit 1 if there is any)."""
import html
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
S = json.load(open(os.path.join(HERE, "sample_text.json")))


def dash(s):
    return s.replace(" -- ", " – ").replace("--", "–")


# ---------------------------------------------------------------------------
# version and version history, read from the addon itself
# ---------------------------------------------------------------------------
def mod_version(mod):
    txt = open(os.path.join(ROOT, "mods", mod, "README.md"), encoding="utf-8").read()
    m = re.search(r"Version (\d+\.\d+\.\d+)", txt)
    if not m:
        raise SystemExit(f"{mod}: no 'Version X.Y.Z' in mods/{mod}/README.md")
    return m.group(1)


CL_HEAD = re.compile(r"^## (\d+\.\d+\.\d+)(?:\s+[–-]\s+(\d{4}-\d{2}-\d{2}))?(?:\s+[–-]\s+(.+?))?\s*$")


def changelog(mod):
    """[{version, date, title, body}] from mods/<mod>/CHANGELOG.md, newest first."""
    out, cur = [], None
    for line in open(os.path.join(ROOT, "mods", mod, "CHANGELOG.md"), encoding="utf-8").read().splitlines():
        if line.startswith("## "):
            m = CL_HEAD.match(line)
            if not m:
                raise SystemExit(f"{mod}: changelog heading not '## X.Y.Z – YYYY-MM-DD[ – title]': {line}")
            cur = {"version": m.group(1), "date": m.group(2) or "", "title": m.group(3) or "", "lines": []}
            out.append(cur)
        elif cur is not None:
            cur["lines"].append(line)
    for v in out:
        v["body"] = "\n".join(v.pop("lines")).strip()
    if not out:
        raise SystemExit(f"{mod}: no versions in mods/{mod}/CHANGELOG.md")
    return out


def md_inline(s):
    s = html.escape(dash(s), quote=False)
    s = re.sub(r"`([^`]+)`", r"<code>\1</code>", s)
    s = re.sub(r"\*\*([^*]+)\*\*", r"<b>\1</b>", s)
    s = re.sub(r"(?<![*\w])\*([^*\n]+)\*(?!\w)", r"<i>\1</i>", s)
    return s


def md_blocks(text):
    """The changelog's markdown (paragraphs and '- ' lists) as HTML."""
    out, para, items = [], [], []

    def flush_para():
        if para:
            out.append("<p>" + md_inline(" ".join(para)) + "</p>")
            para.clear()

    def flush_list():
        if items:
            out.append("<ul>" + "".join("<li>" + md_inline(" ".join(i)) + "</li>" for i in items) + "</ul>")
            items.clear()

    for raw in text.splitlines():
        line = raw.rstrip()
        if not line.strip():
            flush_para()
            continue
        if line.startswith("- "):
            flush_para()
            items.append([line[2:].strip()])
        elif items and line.startswith("  "):
            items[-1].append(line.strip())
        else:
            flush_list()
            para.append(line.strip())
    flush_para()
    flush_list()
    return "".join(out)


def version_label(v):
    return " – ".join(x for x in (v["version"], v["date"], v["title"]) if x)


def history_md(hist):
    L = ["## Version history\n"]
    cur = hist[0]
    L.append(f"**{version_label(cur)}** (current)\n")
    L.append(cur["body"] + "\n")
    older = hist[1:]
    if older:
        L.append("<details>")
        L.append(f"<summary>Older versions ({len(older)})</summary>\n")
        for v in older:
            L.append(f"**{version_label(v)}**\n")
            L.append(v["body"] + "\n")
        L.append("</details>\n")
    return "\n".join(L)


def history_html(hist):
    """One version at a time. Without JavaScript: a list of <details>, the newest
    open. With it: a pager (older / newer / pick a version), one version shown."""
    e = html.escape
    arts = []
    for i, v in enumerate(hist):
        cur = '<span class="vh-cur">current</span>' if i == 0 else ""
        title = f'<span class="vh-title">{e(v["title"])}</span>' if v["title"] else ""
        date = f'<span class="vh-date">{e(v["date"])}</span>' if v["date"] else ""
        arts.append(f'<details class="vh-v" id="v{e(v["version"])}"{" open" if i == 0 else ""}>'
                    f'<summary><span class="vh-ver">{e(v["version"])}</span>{date}{title}{cur}</summary>'
                    f'<div class="vh-body">{md_blocks(v["body"])}</div></details>')
    opts = "".join(f'<option value="{i}">{e(v["version"])}{" (current)" if i == 0 else ""}</option>' for i, v in enumerate(hist))
    nav = "" if len(hist) < 2 else (
        '<div class="vh-nav" hidden>'
        '<button type="button" class="vh-btn" data-step="1">&#8249; Older</button>'
        f'<label class="vh-pick">Version <select aria-label="Version">{opts}</select></label>'
        '<span class="vh-pos" aria-live="polite"></span>'
        '<button type="button" class="vh-btn" data-step="-1">Newer &#8250;</button></div>')
    return f'<h2 id="history">Version history</h2>\n<div class="vh" data-vh>{nav}{"".join(arts)}</div>'


HISTORY_JS = """<script>
document.querySelectorAll('[data-vh]').forEach(function (box) {
	var vs = [].slice.call(box.querySelectorAll('.vh-v'));
	var nav = box.querySelector('.vh-nav');
	if (!nav || vs.length < 2) return;
	var sel = nav.querySelector('select'), pos = nav.querySelector('.vh-pos');
	var older = nav.querySelector('[data-step="1"]'), newer = nav.querySelector('[data-step="-1"]');
	var i = 0;
	box.classList.add('js');
	nav.hidden = false;
	vs.forEach(function (v) {
		v.open = true;
		v.querySelector('summary').addEventListener('click', function (ev) { ev.preventDefault(); });
	});
	function show(n) {
		i = Math.max(0, Math.min(vs.length - 1, n));
		vs.forEach(function (v, k) { v.hidden = k !== i; });
		sel.value = String(i);
		older.disabled = i === vs.length - 1;
		newer.disabled = i === 0;
		pos.textContent = (i + 1) + ' of ' + vs.length;
	}
	older.addEventListener('click', function () { show(i + 1); });
	newer.addEventListener('click', function () { show(i - 1); });
	sel.addEventListener('change', function () { show(Number(sel.value)); });
	function fromHash() {
		var h = decodeURIComponent(location.hash.slice(1));
		var k = vs.findIndex(function (v) { return v.id === h; });
		if (k >= 0) { show(k); box.scrollIntoView(); }
		return k;
	}
	window.addEventListener('hashchange', fromHash);
	if (fromHash() < 0) show(0);
});
</script>"""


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

LLP = json.load(open(os.path.join(HERE, "llp_sample.json")))

MODS["loot_popups"] = {
    "title": "Lightweight Loot Popups",
    "standalone": True,
    "tagline": "See what you looted: a short popup with icons, or one message in the PDA chat.",
    "pitch": "Whatever you take from a body, a stash or a mutant shows up for a moment with its icon and count, so you know what you got without opening the inventory. Items that Autolooter takes apart or field strips show as the item with the parts under it. Pick how: a light popup on the screen, or one message in the PDA chat that looks like the game's own.",
    "features": [
        ("Every way of looting", "Picked up with the use key, taken in the loot window, grabbed with Autolooter's key, skinned from a mutant. Skinned pelts show their quality. What you buy from a trader is left out."),
        ("Groups for parts", "When Autolooter disassembles or field strips an item, you see the item with the parts you got listed under it, not a pile of loose parts."),
        ("Popup", "Short lines on the screen with the item's icon, one at a time, sliding in and fading out after a moment. Position, font, colour, icons, animation and timing are all in MCM. Quest rewards and money can show here too."),
        ("PDA chat (new in 1.3.0)", "One message for each loot, made exactly like the game's own Item received message: the same caption, the same picture, the same call. It looks like every other PDA message, gets the Modern PDA Chat look when that addon is installed, and stays in the PDA log. What you take in a loot window is sent as one message when the window closes."),
        ("Lightweight", "No per-frame work when nothing is shown: the popup is drawn only while it has something to say. Its hooks wrap the game's functions without changing them, and an error in the addon never reaches the game."),
    ],
    "quotes": [("PDA chat mode, after emptying a body: the message as the addon hands it to the game", LLP["pda"]["caption"] + " " + LLP["pda"]["text"].replace("\\n", " / "))],
    "diagram": None,
    "images": [
        ("mock_popup.png", "Popup mode after emptying a body: a walkie-talkie Autolooter took apart, then the rest. The text is the addon's real output; font, icons and scene are stand-ins."),
        ("mock_pda.png", "PDA chat mode: the game's own quest reward message, and the addon's message for the same body, in the same style."),
    ],
    "shots": [("shot_popup.png", "The popup in game"), ("shot_pda.png", "The loot message in the PDA chat")],
    "requirements": ["G.A.M.M.A., or S.T.A.L.K.E.R. Anomaly 1.5.3", "MCM for options (defaults work without it)", "Optional: Autolooter (its loot key counts as looting) and G.A.M.M.A.'s weapon field strip, for the part groups"],
    "options": [("Show loot popups", "on"), ("Show loot as", "Popup (or PDA chat)"), ("PDA chat: time on screen", "5 s"), ("PDA chat: message sound", "off"), ("Position X / Y", "50 % / 75 %"), ("Alignment, new lines grow", "center, upwards"), ("Font, text shadow, colour", "Graffiti 22, on, beige"), ("Item icons, icon size", "on, 100 %"), ("One line at a time, delay", "on, 120 ms"), ("Entry animation, time", "slide, 150 ms"), ("Display time, max lines", "2 s, 8"), ("Disassembly and field strip as groups", "on"), ("Quest items and money in popup", "on")],
    "together": [],
    "limits": ["The PDA chat mode (1.3.0) is not yet tested in a running game. Errors in a hook are logged once with [llp_loot_popups] and the game carries on.", "PDA messages cannot show item icons: the game's news pictures are fixed, so the message uses the game's own Item received picture.", "In PDA chat mode a message waits for the loot window, inventory, trade and dialogs to close, but not for the PDA itself."],
}


def md(mod, c):
    L = []
    L.append(f"![{c['title']}](img/banner.png)\n")
    L.append(f"# {c['title']}\n")
    L.append(f"*{c['tagline']}*  \nAn addon for S.T.A.L.K.E.R. Anomaly 1.5.3 and G.A.M.M.A. by Bert. Version {c['version']} ([version history](#version-history))." + ("" if c.get("standalone") else " Part of the Living Zone addons.") + "\n")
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
        L.append(history_md(c["history"]))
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
    L.append(history_md(c["history"]))
    L.append(f"Technical details, uninstall and notes for modders: [mods/{mod}/README.md](../../mods/{mod}/README.md).\n")
    return "\n".join(L)


FONTS = ('<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>\n'
         '<link href="https://fonts.googleapis.com/css2?family=Archivo:wdth,wght@75..100,400..600&display=swap" rel="stylesheet">')

# One look for every page: sand ground, hairline grid, small capital labels, one coral accent.
CSS = """:root{color-scheme:light dark;--bg:light-dark(#e6dccf,#1c1713);--ink:light-dark(#3b2f24,#ebe1d3);--mut:light-dark(#7d6f60,#a89a88);--line:light-dark(rgba(59,47,36,.2),rgba(235,225,211,.16));--acc:light-dark(#e8583a,#f27a5a);--soft:light-dark(#ece4d9,#231d18)}
:root[data-theme=light]{color-scheme:light}:root[data-theme=dark]{color-scheme:dark}
*{box-sizing:border-box;min-width:0}
html{scroll-padding-top:12px}
body{margin:0;background:var(--bg);color:var(--ink);font:400 16px/1.55 'Archivo',system-ui,sans-serif;overflow-x:clip}
a{color:inherit;text-underline-offset:3px}a:hover{color:var(--acc)}
img{max-width:100%;height:auto;display:block}
:focus-visible{outline:2px solid var(--acc);outline-offset:3px}
.lab{font-size:11.5px;line-height:1.4;font-weight:500;text-transform:uppercase;letter-spacing:.03em;margin:0}
a.lab,.lab a{text-decoration:none}
.hr{display:grid;grid-template-columns:34fr 14fr 52fr;border-bottom:1px solid var(--line)}
.hr>*{padding:14px 18px}.hr>*+*{border-left:1px solid var(--line)}
.hero{display:grid;grid-template-rows:auto 1fr auto auto;min-height:min(100svh,1000px)}
.top .end{display:flex;justify-content:space-between;gap:16px;flex-wrap:wrap}
.mid>*{display:flex;flex-direction:column;justify-content:flex-end;min-height:120px}
.pic>.fig{grid-column:1/3;padding:24px 18px}.pic>.fig+*{text-align:right}
.pic img{width:100%;border-radius:2px}
.ttl{border-bottom:0}.ttl>*{display:flex;flex-direction:column;justify-content:flex-end;padding-top:28px;padding-bottom:22px}
h1{grid-column:1/3;margin:0;font-weight:420;font-stretch:88%;font-size:var(--ts);line-height:.92;letter-spacing:-.035em}
.tag{margin:0;font-size:clamp(20px,2.2vw,30px);line-height:1.24;letter-spacing:-.01em;max-width:30ch}
.tag em{font-style:normal;color:var(--acc)}
.row{display:grid;grid-template-columns:34fr 66fr;border-top:1px solid var(--line)}
.side{padding:18px;border-right:1px solid var(--line)}.side p{margin:10px 0 0;font-size:15px;max-width:34ch}
.main{padding:24px 18px 44px;max-width:860px}
.lead{font-size:clamp(19px,1.7vw,23px);line-height:1.42;margin:0;max-width:44ch}
.cells{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,260px),1fr));border-top:1px solid var(--line);border-left:1px solid var(--line)}
.cells>div{padding:16px 18px 20px;border-right:1px solid var(--line);border-bottom:1px solid var(--line)}
.cells h3{margin:0 0 6px;font-size:18px;font-weight:550;line-height:1.25}.cells p{margin:0;font-size:15.5px}
figure{margin:0 0 30px}figure:last-child{margin-bottom:0}figcaption{font-size:14px;color:var(--mut);margin-top:9px;max-width:72ch}
figure img{border-radius:2px}
.q{margin:0 0 26px}.q blockquote{margin:0;font-size:20px;line-height:1.45;max-width:58ch}.q figcaption{margin-top:8px}
ul{margin:0;padding-left:1.1em;max-width:68ch}li{margin:0 0 8px}
.main p{max-width:68ch}
table{border-collapse:collapse;width:100%;max-width:700px}td{padding:9px 0;border-bottom:1px solid var(--line);vertical-align:top}td+td{text-align:right;color:var(--mut);padding-left:16px}
tr:first-child td{border-top:1px solid var(--line)}
.vh{max-width:720px}
.vh-nav{display:flex;flex-wrap:wrap;gap:8px;align-items:center;margin:0 0 14px}
.vh-nav[hidden]{display:none}
.vh-btn,.vh-pick select{font:inherit;font-size:13px;color:var(--ink);background:transparent;border:1px solid var(--line);border-radius:2px;padding:6px 12px;min-height:38px}
.vh-btn{cursor:pointer;text-transform:uppercase;letter-spacing:.03em;font-weight:500}
.vh-btn:hover:not(:disabled){border-color:var(--acc);color:var(--acc)}.vh-btn:disabled{opacity:.35;cursor:default}
.vh-pick{font-size:13px;color:var(--mut);display:flex;gap:8px;align-items:center}
.vh-pos{font-size:13px;color:var(--mut)}
.vh-v{border-top:1px solid var(--line);padding:12px 0}
.vh-v summary{cursor:pointer;display:flex;flex-wrap:wrap;gap:4px 14px;align-items:baseline}
.vh-ver{font-size:22px;font-weight:550;letter-spacing:-.01em}.vh-date{color:var(--mut);font-size:14px}.vh-title{font-size:15px}
.vh-cur{font-size:11px;font-weight:500;text-transform:uppercase;letter-spacing:.03em;color:var(--acc)}
.vh-body{font-size:15.5px;margin-top:8px}.vh-body p{margin:8px 0}.vh-body ul{margin:8px 0}
.vh-body code,.main code{font-size:.9em;background:var(--soft);padding:0 4px;border-radius:2px;overflow-wrap:anywhere}
.vh.js .vh-v summary{cursor:default;list-style:none}.vh.js .vh-v summary::-webkit-details-marker{display:none}
.foot{display:grid;grid-template-columns:34fr 66fr;border-top:1px solid var(--line)}
.foot>*{padding:18px 18px 28px}.foot>*+*{border-left:1px solid var(--line)}
.foot .big{font-size:clamp(30px,4vw,52px);font-weight:420;font-stretch:88%;letter-spacing:-.03em;line-height:1;text-decoration:none}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(min(100%,330px),1fr));margin-bottom:-1px}
.mod{display:flex;flex-direction:column;gap:10px;padding:18px 18px 22px;border-right:1px solid var(--line);border-bottom:1px solid var(--line);text-decoration:none}
.mod img{aspect-ratio:2/1;object-fit:cover;object-position:left top;border-radius:2px}
.mod .nm{font-size:26px;font-weight:450;font-stretch:90%;letter-spacing:-.02em;line-height:1.05}
.mod .tg{font-size:15.5px;color:var(--ink)}.mod:hover .nm{color:var(--acc)}
.ring{width:min(100%,300px);height:auto;color:var(--mut)}
@media(max-width:760px){
.hr,.row,.foot{grid-template-columns:1fr}.hr>*+*,.foot>*+*{border-left:0}
.top{display:flex;flex-wrap:wrap;gap:6px 18px;padding:14px 18px}.top>*{padding:0}.top .end{gap:18px}
.mid>*:empty{display:none}.mid>*{min-height:0}
.pic>.fig{grid-column:auto}.pic>.fig+*{display:none}
h1{grid-column:auto;font-size:var(--tsm)}
.side{border-right:0;border-bottom:1px solid var(--line);padding:12px 18px}
.hero{min-height:0}}
"""


def split_tag(t):
    """The tagline with its last part (last sentence, else what follows a colon) set apart
    for the accent colour, as in the reference: plain text first, accent at the end."""
    parts = re.split(r"(?<=[a-z0-9)]\.)\s+(?=[A-Z])", t)
    if len(parts) > 1:
        return " ".join(parts[:-1]) + " ", parts[-1]
    if ": " in t:
        a, b = t.split(": ", 1)
        return a + ": ", b
    return t, ""


def title_size(title, share, cap=9.5):
    """Title size so its longest word fits the share of the screen width it may use."""
    longest = max(len(w) for w in title.split())
    vw = min(cap, share / (max(longest, 6) * 0.5))
    return f"clamp(40px,{vw:.2f}vw,136px)"


def tag_html(t):
    e = html.escape
    plain, acc = split_tag(t)
    return f'<p class="tag">{e(plain)}<em>{e(acc)}</em></p>' if acc else f'<p class="tag">{e(t)}</p>'


def head(title, search, extra=""):
    e = html.escape
    return f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<title>{e(title)}</title>
<meta name="claude:search" content="{e(search)}">
<meta name="viewport" content="width=device-width,initial-scale=1">
{FONTS}
<style>
{CSS}{extra}</style></head>"""


def page(mod, c):
    e = html.escape
    first = c["images"][0]
    feats = "".join(f"<div><h3>{e(a)}</h3><p>{e(b)}</p></div>" for a, b in c["features"])
    figs = "".join(f'<figure><img src="img/{i}" alt="{e(cap)}" loading="lazy"><figcaption>{e(cap)}</figcaption></figure>' for i, cap in c["images"][1:])
    quotes = "".join(f'<figure class="q"><blockquote>{e(dash(txt))}</blockquote><figcaption>{e(who)}</figcaption></figure>' for who, txt in c["quotes"])
    shots = "".join(f'<figure><img src="img/{i}" alt="{e(cap)}" loading="lazy"><figcaption>{e(cap)}</figcaption></figure>' for i, cap in c["shots"])
    opts = "".join(f"<tr><td>{e(o)}</td><td>{e(d)}</td></tr>" for o, d in c["options"])
    reqs = "".join(f"<li>{e(r)}</li>" for r in c["requirements"])
    tog = "".join(f"<li><b>{e(a)}</b>: {e(b)}.</li>" for a, b in c["together"])
    lims = "".join(f"<li>{e(l)}</li>" for l in c["limits"])
    fam = "".join(f"<li>{'<b>' if m == mod else ''}<a href=\"../{m}/index.html\">{e(ti)}</a>{'</b>' if m == mod else ''}: {e(d)}</li>" for m, ti, d in FAMILY)
    standalone = c.get("standalone")
    mock_note = "In-game screenshots are coming." + ("" if standalone else " The pictures above are mockups made from real addon text; the in-game look differs.")
    rows = []

    def row(rid, label, body):
        rows.append(f'<section class="row" id="{rid}"><div class="side"><h2 class="lab">{e(label)}</h2></div><div class="main">{body}</div></section>')

    row("about", "What it is", f'<p class="lead">{e(c["pitch"])}</p>')
    row("features", "What it does", f'<div class="cells">{feats}</div>')
    if figs:
        row("looks", "How it looks", figs)
    if c["quotes"]:
        row("text", "Real text from the addon", '<p style="margin:0 0 18px;color:var(--mut);font-size:14px">Generated by the addon\'s own code during a test run, not written for this page.</p>' + quotes)
    if c.get("diagram", "how_it_works.png"):
        row("how", "How it works", f'<figure><img src="img/how_it_works.png" alt="How {e(c["title"])} works, step by step" loading="lazy"></figure>')
    row("shots", "Screenshots", f'<p style="margin:0 0 18px;color:var(--mut);font-size:14px">{e(mock_note)}</p>{shots}')
    row("install", "Install", '<p style="margin-top:0">Install with Mod Organizer 2 like any addon (the archive has gamedata at the root). It overrides no existing file, so the load order does not matter. Works on an existing save.</p>' + f"<ul>{reqs}</ul>")
    row("options", "Options in MCM", f"<table><tbody>{opts}</tbody></table>")
    if not standalone:
        row("together", "Works with the Living Zone addons", f'<p style="margin-top:0">All optional. Each part switches on only when the other addon is installed.</p><ul>{tog}</ul><p>The family:</p><ul>{fam}</ul>')
    row("limits", "Known limits", f"<ul>{lims}</ul>")
    row("history", "Version history", history_html(c["history"]).split("\n", 1)[1])
    search = (f"Mod page for {c['title']}, an addon for S.T.A.L.K.E.R. Anomaly and G.A.M.M.A.: a sand-coloured page "
              "ruled into a grid of thin lines, a huge title, a mockup of the addon in game, what it does, options, install "
              "steps and a version history you page through. Like a ModDB entry or a studio landing page.")
    extra = f":root{{--ts:{title_size(c['title'], 46)};--tsm:{title_size(c['title'], 88, 15)}}}\n"
    return head(f"{c['title']} mod page", search, extra) + f"""
<body>
<header class="hero">
<div class="hr top"><a class="lab" href="../index.html">Bert-Gamma-Suite</a><a class="lab" href="#features">What it does</a><div class="end lab"><a href="#options">Options</a><a href="#history">Version {e(c['version'])}</a></div></div>
<div class="hr mid"><p class="lab">An addon for G.A.M.M.A.<br>and Anomaly 1.5.3</p><div></div><div></div></div>
<div class="hr pic"><div class="fig"><img src="img/{first[0]}" alt="{e(first[1])}"></div><a class="lab" href="#about">Scroll down</a></div>
<div class="hr ttl"><h1>{e(c['title'])}</h1><div>{tag_html(c['tagline'])}</div></div>
</header>
<main>
{"".join(rows)}
</main>
<footer class="foot"><p class="lab">Bert-Gamma-Suite</p><div><a class="big" href="../index.html">All mods</a></div></footer>
{HISTORY_JS}
</body></html>
"""


def ring_svg():
    """An anomaly drawn as a ring of thin circles: coral on one side, dust on the other."""
    out = []
    for i in range(72):
        t = math.radians(i * 5)
        x = 150 + 78 * math.cos(t)
        y = 150 + 78 * math.sin(t)
        hot = 95 <= (i * 5) % 360 <= 250
        out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="44" stroke="{"var(--acc)" if hot else "currentColor"}" stroke-opacity="{0.75 if hot else 0.5}"/>')
    return ('<svg class="ring" viewBox="0 0 300 300" role="img" aria-label="A ring of thin lines, like an anomaly">'
            '<g fill="none" stroke-width=".7" transform="rotate(-24 150 150) translate(0 10) scale(1 .9)">' + "".join(out) + "</g></svg>")


def hub():
    """modpages/index.html: every addon with a picture, version and a link to its page."""
    e = html.escape

    def card(mod):
        c = MODS[mod]
        img = c["images"][0][0]
        return (f'<a class="mod" href="{mod}/index.html"><img src="{mod}/img/{img}" alt="" loading="lazy">'
                f'<span class="lab">Version {e(c["version"])}</span><span class="nm">{e(c["title"])}</span>'
                f'<span class="tg">{e(c["tagline"])}</span></a>')
    family = [m for m, _, _ in FAMILY]
    tools = [m for m in MODS if m not in family]
    search = ("Index of Bert's mod pages for S.T.A.L.K.E.R. Anomaly and G.A.M.M.A.: a sand-coloured page ruled into a grid "
              "of thin lines, a huge title, a ring drawn in thin lines, and a grid of addons with a picture, version and "
              "one line each, linking to their pages. Like a ModDB author page.")
    tag = "Addons for S.T.A.L.K.E.R. Anomaly and G.A.M.M.A. that make the Zone remember and make it easier to play. Each page ends with the addon's full version history."
    extra = f":root{{--ts:{title_size('Mods for G.A.M.M.A.', 46)};--tsm:{title_size('Mods for G.A.M.M.A.', 88, 15)}}}\n"
    return head("Bert-Gamma-Suite mod pages", search, extra) + f"""
<body>
<header class="hero">
<div class="hr top"><span class="lab">Bert-Gamma-Suite</span><a class="lab" href="#living-zone">The Living Zone</a><div class="end lab"><a href="#tools">Tools</a><span>{len(MODS)} addons</span></div></div>
<div class="hr mid"><p class="lab">Made for G.A.M.M.A.<br>and Anomaly 1.5.3</p><div></div><div></div></div>
<div class="hr pic"><div class="fig">{ring_svg()}</div><a class="lab" href="#living-zone">Scroll down</a></div>
<div class="hr ttl"><h1>Mods for G.A.M.M.A.</h1><div>{tag_html(tag)}</div></div>
</header>
<main>
<section class="row" id="living-zone"><div class="side"><h2 class="lab">The Living Zone</h2><p>Immersion addons. Each works on its own; installed together they talk to each other.</p></div><div class="grid">{"".join(card(m) for m in family)}</div></section>
<section class="row" id="tools"><div class="side"><h2 class="lab">Tools</h2><p>Smaller addons that make G.A.M.M.A. easier to play.</p></div><div class="grid">{"".join(card(m) for m in tools)}</div></section>
</main>
<footer class="foot"><p class="lab">Bert-Gamma-Suite</p><div><span class="lab" style="color:var(--mut)">Addons for S.T.A.L.K.E.R. G.A.M.M.A.</span></div></footer>
</body></html>
"""


def images_of(c):
    imgs = ["banner.png"] + [i for i, _ in c["images"]] + [i for i, _ in c["shots"]]
    if c.get("diagram", "how_it_works.png"):
        imgs.append("how_it_works.png")
    return imgs


def build():
    """{path: text} for every page, after checking each addon against its page."""
    problems, files = [], {}
    addons = sorted(d for d in os.listdir(os.path.join(ROOT, "mods")) if os.path.isdir(os.path.join(ROOT, "mods", d)))
    for mod in addons:
        if mod not in MODS:
            problems.append(f"{mod}: no mod page (add it to MODS in tools/modpages/build_pages.py)")
    for mod, c in MODS.items():
        c["version"] = mod_version(mod)
        c["history"] = changelog(mod)
        if c["history"][0]["version"] != c["version"]:
            problems.append(f"{mod}: README says {c['version']} but the newest changelog entry is {c['history'][0]['version']}")
        for img in images_of(c):
            if not os.path.isfile(os.path.join(ROOT, "modpages", mod, "img", img)):
                problems.append(f"{mod}: image missing: modpages/{mod}/img/{img} (node tools/modpages/render.js {mod})")
        d = os.path.join(ROOT, "modpages", mod)
        files[os.path.join(d, "README.md")] = md(mod, c)
        files[os.path.join(d, "index.html")] = page(mod, c)
    files[os.path.join(ROOT, "modpages", "index.html")] = hub()
    return problems, files


if __name__ == "__main__":
    check = "--check" in sys.argv[1:]
    problems, files = build()
    if check:
        for path, text in files.items():
            old = open(path, encoding="utf-8").read() if os.path.isfile(path) else None
            if old != text:
                problems.append(f"{os.path.relpath(path, ROOT)}: out of date (python3 tools/modpages/build_pages.py)")
        for p in problems:
            print(p)
        sys.exit(1 if problems else 0)
    for path, text in files.items():
        os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, "w", encoding="utf-8").write(text)
        print(os.path.relpath(path, ROOT))
    for p in problems:
        print("WARNING:", p)
