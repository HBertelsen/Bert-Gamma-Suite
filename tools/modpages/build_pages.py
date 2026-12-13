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

THEME = {
    "zone_memory": {"band": "#3e5a4c", "bg": "#e6e7e0", "bgd": "#18201c", "ink": "#1e2833", "inkd": "#e3e6df", "acc": "#3e5a4c", "accd": "#9cc5ae", "quote": "'Marck Script',cursive", "qsize": "22px", "qcol": "#2b3f8c", "qcold": "#aab9ec", "qbg": "#eeede6", "qbgd": "#222b33"},
    "last_words": {"band": "#3b342c", "bg": "#ece6da", "bgd": "#1e1a16", "ink": "#2c2620", "inkd": "#ece4d4", "acc": "#7a2e22", "accd": "#dc9a87", "quote": "'Neucha',cursive", "qsize": "21px", "qcol": "#2f2d2a", "qcold": "#2f2d2a", "qbg": "#c4a77f", "qbgd": "#c4a77f"},
    "acquaintances": {"band": "#5f5f43", "bg": "#e8e8dc", "bgd": "#1d1e17", "ink": "#23261b", "inkd": "#eceadb", "acc": "#5f5f43", "accd": "#cfcf9e", "quote": "'PT Serif',Georgia,serif", "qsize": "18px", "qcol": "#1f271c", "qcold": "#1f271c", "qbg": "#b4bea3", "qbgd": "#b4bea3"},
    "gamma60": {"band": "#39403b", "bg": "#e6e8e4", "bgd": "#1b1f22", "ink": "#1d2124", "inkd": "#e9ecea", "acc": "#3d6d64", "accd": "#8fd0c3", "quote": "'PT Serif',Georgia,serif", "qsize": "18px", "qcol": "#1d2124", "qcold": "#e9ecea", "qbg": "#d9ddd8", "qbgd": "#24292c"},
    "pda_chat": {"band": "#232823", "bg": "#e6e7e3", "bgd": "#161a17", "ink": "#1c211d", "inkd": "#e6e8e3", "acc": "#9a6a1c", "accd": "#e8bc70", "quote": "'PT Serif',Georgia,serif", "qsize": "18px", "qcol": "#1c211d", "qcold": "#e6e8e3", "qbg": "#d9dcd6", "qbgd": "#222823"},
    "loot_popups": {"band": "#26241f", "bg": "#e9e6df", "bgd": "#1b1a17", "ink": "#25221d", "inkd": "#ece6da", "acc": "#8a5a1f", "accd": "#f0d9b6", "quote": "'PT Sans Narrow',sans-serif", "qsize": "20px", "qcol": "#ece6da", "qcold": "#ece6da", "qbg": "#2e2c26", "qbgd": "#2e2c26"},
    "dreams": {"band": "#11161c", "bg": "#11161c", "bgd": "#11161c", "ink": "#dfe3e6", "inkd": "#dfe3e6", "acc": "#8fb0c2", "accd": "#8fb0c2", "quote": "'PT Serif',Georgia,serif", "qsize": "19px", "qcol": "#c9d3d9", "qcold": "#c9d3d9", "qbg": "#000000", "qbgd": "#000000"},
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
h1{{font:700 clamp(36px,5vw,52px)/1.05 'PT Sans Narrow',sans-serif;margin:24px 0 8px}}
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
.back{{margin:18px 0 0;font:400 17px 'PT Sans Narrow',sans-serif}}
.vh{{max-width:760px}}
.vh-v{{margin:0 0 10px;background:color-mix(in srgb,var(--ink) 6%,transparent);border-left:3px solid var(--acc);padding:10px 18px}}
.vh-v summary{{cursor:pointer;display:flex;flex-wrap:wrap;gap:4px 12px;align-items:baseline;font:400 17px 'PT Sans Narrow',sans-serif}}
.vh-ver{{font-weight:700;font-size:20px}}.vh-date{{opacity:.7}}.vh-title{{font-style:italic}}
.vh-cur{{font-size:13px;text-transform:uppercase;letter-spacing:.06em;color:var(--acc);border:1px solid var(--acc);border-radius:2px;padding:0 6px}}
.vh-body{{font-size:16px}}.vh-body ul{{margin:8px 0}}.vh-body li{{margin:0 0 6px}}.vh-body p{{margin:8px 0}}
.vh-body code{{font-size:14px;background:color-mix(in srgb,var(--ink) 10%,transparent);padding:0 4px;border-radius:2px}}
.vh-nav{{display:flex;flex-wrap:wrap;gap:10px;align-items:center;margin:0 0 12px;font:400 17px 'PT Sans Narrow',sans-serif}}
.vh-nav[hidden]{{display:none}}
.vh-btn,.vh-pick select{{font:inherit;color:var(--ink);background:var(--bg);border:1px solid color-mix(in srgb,var(--ink) 35%,transparent);border-radius:2px;padding:4px 12px;min-height:36px}}
.vh-btn{{cursor:pointer}}.vh-btn:hover:not(:disabled){{border-color:var(--acc);color:var(--acc)}}.vh-btn:disabled{{opacity:.4;cursor:default}}
.vh-pos{{opacity:.7}}
.vh.js .vh-v summary{{cursor:default;list-style:none}}.vh.js .vh-v summary::-webkit-details-marker{{display:none}}
.vh.js .vh-v{{margin:0}}
</style></head>
<body>
<div class="hero"><img src="img/banner.png" alt="{e(c['title'])}: {e(c['tagline'])}"></div>
<main>
<p class="back"><a href="../index.html">&#8249; All mods</a></p>
<h1>{e(c['title'])}</h1>
<p class="meta">An addon for S.T.A.L.K.E.R. Anomaly 1.5.3 and G.A.M.M.A. by Bert, version <a href="#history">{e(c['version'])}</a>.{meta_tail}</p>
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
{history_html(c['history'])}
</main>
{HISTORY_JS}
</body></html>
"""


def images_of(c):
    imgs = ["banner.png"] + [i for i, _ in c["images"]] + [i for i, _ in c["shots"]]
    if c.get("diagram", "how_it_works.png"):
        imgs.append("how_it_works.png")
    return imgs


def hub():
    """modpages/index.html: every addon, its banner, version and a link to its page."""
    e = html.escape
    def card(mod):
        c = MODS[mod]
        return (f'<a class="card" href="{mod}/index.html"><img src="{mod}/img/banner.png" alt="" loading="lazy">'
                f'<span class="txt"><span class="name">{e(c["title"])}</span><span class="ver">{e(c["version"])}</span>'
                f'<span class="tag">{e(c["tagline"])}</span></span></a>')
    family = [m for m, _, _ in FAMILY]
    tools = [m for m in MODS if m not in family]
    search = ("Index of the mod pages of Bert-Gamma-Suite, addons for S.T.A.L.K.E.R. Anomaly and G.A.M.M.A.: "
              "a grid of cards with each addon's banner, version and one line on what it does, linking to its full "
              "page. Like a ModDB author page.")
    return f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<title>Bert-Gamma-Suite mod pages</title>
<meta name="claude:search" content="{e(search)}">
<meta name="viewport" content="width=device-width,initial-scale=1">
<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=PT+Sans+Narrow:wght@400;700&family=PT+Serif:ital,wght@0,400;1,400&display=swap" rel="stylesheet">
<style>
:root{{color-scheme:light dark;--bg:light-dark(#e7e5df,#181816);--ink:light-dark(#23211d,#ebe7de);--card:light-dark(#f3f1ec,#22211e);--acc:light-dark(#7a5420,#e9c98f)}}
:root[data-theme=light]{{color-scheme:light}}:root[data-theme=dark]{{color-scheme:dark}}
*{{box-sizing:border-box;min-width:0}}
body{{margin:0;background:var(--bg);color:var(--ink);font:17px/1.55 'PT Serif',Georgia,serif;overflow-x:clip}}
header{{background:#23221e;color:#efe9dd;padding:56px max(5vw,16px) 48px}}
header div{{max-width:1240px;margin:0 auto}}
h1{{font:700 clamp(36px,6vw,52px)/1.05 'PT Sans Narrow',sans-serif;margin:0 0 12px}}
header p{{font-style:italic;font-size:19px;margin:0;max-width:62ch;opacity:.9}}
main{{max-width:1240px;margin:0 auto;padding:8px max(5vw,16px) 64px}}
h2{{font:700 28px/1.1 'PT Sans Narrow',sans-serif;margin:44px 0 6px;color:var(--acc)}}
h2+p{{margin:0 0 18px;font:400 17px 'PT Sans Narrow',sans-serif;opacity:.8}}
.grid{{display:grid;grid-template-columns:repeat(auto-fill,minmax(min(100%,360px),1fr));gap:22px}}
.card{{display:flex;flex-direction:column;background:var(--card);color:inherit;text-decoration:none;border-radius:2px;overflow:hidden;box-shadow:0 1px 0 color-mix(in srgb,var(--ink) 15%,transparent)}}
.card img{{width:100%;aspect-ratio:1280/440;object-fit:cover;object-position:left center;display:block}}
.txt{{display:flex;flex-wrap:wrap;align-items:baseline;gap:2px 10px;padding:14px 18px 18px}}
.name{{font:700 23px/1.15 'PT Sans Narrow',sans-serif}}
.ver{{font:400 16px 'PT Sans Narrow',sans-serif;opacity:.65}}
.tag{{flex-basis:100%;font-size:16px;line-height:1.45}}
.card:hover .name,.card:focus-visible .name{{color:var(--acc)}}
:focus-visible{{outline:3px solid var(--acc);outline-offset:2px}}
</style></head>
<body>
<header><div><h1>Mods for G.A.M.M.A. by Bert</h1>
<p>Addons for S.T.A.L.K.E.R. Anomaly 1.5.3 and G.A.M.M.A. Every page has the addon's version history at the bottom.</p></div></header>
<main>
<h2>The Living Zone addons</h2>
<p>Immersion addons that make the Zone remember. Each works on its own; together they talk to each other.</p>
<div class="grid">{"".join(card(m) for m in family)}</div>
<h2>Tools</h2>
<p>Smaller addons that make G.A.M.M.A. easier to play.</p>
<div class="grid">{"".join(card(m) for m in tools)}</div>
</main>
</body></html>
"""


def build():
    """{path: text} for every page, after checking each addon against its page."""
    problems, files = [], {}
    addons = sorted(d for d in os.listdir(os.path.join(ROOT, "mods")) if os.path.isdir(os.path.join(ROOT, "mods", d)))
    for mod in addons:
        if mod not in MODS:
            problems.append(f"{mod}: no mod page (add it to MODS and THEME in tools/modpages/build_pages.py)")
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
