#!/usr/bin/env python3
"""Builds the mod pages: modpages/<mod>/README.md (GitHub / ModDB), modpages/<mod>/index.html
(a download page) and modpages/index.html (every addon) from one content source.
Pages are short on purpose: one line, a download button, one picture, three points, what it
needs, and the version history behind a link. Details stay in mods/<mod>/README.md.
The version comes from mods/<mod>/README.md, the version history from mods/<mod>/CHANGELOG.md
and the download name from tools/package_all.sh, so a page is up to date once it is rebuilt.
Usage: python3 tools/modpages/build_pages.py [--check]
  --check: write nothing; list every page that is missing or out of date, and
           every addon in mods/ without a page (exit 1 if there is any)."""
import html
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))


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
    """All versions folded away behind one line (GitHub renders <details>)."""
    cur = hist[0]
    L = ["<details>", f"<summary>Version history ({version_label(cur)})</summary>\n"]
    for i, v in enumerate(hist):
        L.append(f"**{version_label(v)}**" + (" (current)" if i == 0 else "") + "\n")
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
    return f'<div class="vh" data-vh>{nav}{"".join(arts)}</div>'


HISTORY_JS = """<script>
document.querySelectorAll('[data-vh]').forEach(function (box) {
	var vs = [].slice.call(box.querySelectorAll('.vh-v'));
	var wrap = box.closest('details');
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
		if (h === 'history' && wrap) wrap.open = true;
		if (k >= 0) { if (wrap) wrap.open = true; show(k); box.scrollIntoView(); }
		return k;
	}
	window.addEventListener('hashchange', fromHash);
	if (fromHash() < 0) show(0);
});
</script>"""


# ---------------------------------------------------------------------------
# content: short on purpose. One line, three points, what it needs, one picture.
# Everything else lives in mods/<mod>/README.md ("Details").
# ---------------------------------------------------------------------------
REPO = "https://github.com/HBertelsen/Bert-Gamma-Suite"

FAMILY = ["zone_memory", "last_words", "acquaintances", "dreams"]  # the Living Zone addons

MODS = {
    "zone_memory": {
        "title": "The Zone Remembers",
        "short": "A run timer and diary for Invictus runs. Every run is kept.",
        "points": [("Run timer", "Play time on the HUD, with splits."),
                   ("Invictus watch", "A live check of every condition."),
                   ("Past runs", "Every character: how far, and how it ended.")],
        "needs": "Anomaly 1.5.3 with modded exes (G.A.M.M.A. has them). MCM optional.",
        "image": ("mock_timer.png", "The run timer on the HUD, and the run time with splits"),
    },
    "last_words": {
        "title": "Last Words",
        "short": "Some dead stalkers carry a note about how they died.",
        "points": [("Real notes", "Written from their squad, the place and the killer."),
                   ("Stashes", "One note in four marks a real stash."),
                   ("Notes to you", "People you knew write to you by name.")],
        "needs": "G.A.M.M.A. or Anomaly 1.5.3. MCM optional.",
        "image": ("mock_note.png", "A note found on a dead stalker"),
    },
    "acquaintances": {
        "title": "Acquaintances",
        "short": "Stalkers you meet remember you. You hear when they die.",
        "points": [("Greetings", "Old contacts greet you by name."),
                   ("Death notices", "A PDA message when one of them dies."),
                   ("Contacts", "Everyone you know, in a window and a PDA tab.")],
        "needs": "G.A.M.M.A. or Anomaly 1.5.3. MCM optional.",
        "image": ("mock_greetings.png", "Greetings and a death notice in the PDA feed"),
    },
    "dreams": {
        "title": "Dreams & Nightmares",
        "short": "Wake up remembering a dream made from your last three days.",
        "points": [("Your own days", "Kills, close calls and places become the dream."),
                   ("Nightmares", "After a near death. They cost a little psy."),
                   ("Kept", "Dreams go into The Zone Remembers' journal.")],
        "needs": "G.A.M.M.A. or Anomaly 1.5.3. MCM optional.",
        "image": ("mock_dream.png", "A dream on screen after waking"),
    },
    "gamma60": {
        "title": "GAMMA 60%",
        "short": "Play G.A.M.M.A. on a 60% keyboard.",
        "points": [("Wheel on mouse 3", "The Quick Action Wheel on the middle button."),
                   ("No numpad needed", "Companion and HUD keys move to keys you have."),
                   ("Safe", "Never takes a key you use. Undo in MCM.")],
        "needs": "G.A.M.M.A. and MCM.",
        "image": ("layout.png", "Where the moved keys go"),
    },
    "pda_chat": {
        "title": "Modern PDA Chat",
        "short": "A cleaner PDA message feed that is easier to read.",
        "points": [("Modern font", "Roboto Condensed, sharp from 720p to 4K."),
                   ("Less clutter", "Smaller pictures, tighter lines, a narrower column."),
                   ("Replaces nothing", "Works next to other UI addons.")],
        "needs": "Anomaly 1.5.3 with modded exes (G.A.M.M.A. has them). MCM optional.",
        "image": ("preview.png", "Messages in the new look"),
    },
    "loot_popups": {
        "title": "Lightweight Loot Popups",
        "short": "See what you looted, as a popup or a PDA message.",
        "points": [("Every loot", "Bodies, stashes, mutants and Autolooter."),
                   ("Two styles", "A short popup with icons, or one PDA message."),
                   ("Parts grouped", "Disassembled items show with their parts.")],
        "needs": "G.A.M.M.A. or Anomaly 1.5.3. MCM optional.",
        "image": ("mock_popup.png", "The popup after looting a body"),
    },
}


def zip_names():
    """Archive names, as tools/package_all.sh builds them (mod -> Name)."""
    src = open(os.path.join(ROOT, "tools", "package_all.sh"), encoding="utf-8").read()
    return dict(re.findall(r'"([a-z0-9_]+):([A-Za-z0-9_]+)"', src))


def download_url(mod, version, name):
    """The release asset tools/modpages/release.py uploads: tag <mod>-v<version>."""
    return f"{REPO}/releases/download/{mod}-v{version}/{name}_{version}.zip"


def md(mod, c):
    L = [f"![{c['title']}](img/banner.png)\n", f"# {c['title']}\n", c["short"] + "\n",
         f"**[Download {c['version']}]({c['download']})** (zip for Mod Organizer 2)\n"]
    L += [f"- **{t}.** {d}" for t, d in c["points"]]
    L += ["", f"Needs {c['needs']} Install with Mod Organizer 2.\n",
          f"![{c['image'][1]}](img/{c['image'][0]})\n",
          history_md(c["history"]),
          f"[Details](../../mods/{mod}/README.md)\n"]
    return "\n".join(L)


# ---------------------------------------------------------------------------
# the look: dark soot ground, parchment type, a serif display with an italic
# first letter, tiny capitals for the menu, mono for details, dotted columns
# ---------------------------------------------------------------------------
FONTS = ('<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>\n'
         '<link href="https://fonts.googleapis.com/css2?family=Instrument+Serif:ital@0;1&family=Instrument+Sans:wght@400..700&family=DM+Mono:wght@300;400&display=swap" rel="stylesheet">')

CSS = """:root{color-scheme:dark;--bg:#1b1a17;--ink:#e7dbc3;--mut:#8f8676;--rule:rgba(231,219,195,.16)}
*{box-sizing:border-box;min-width:0}
html{scroll-padding-top:16px}
body{margin:0;background:var(--bg);color:var(--ink);font:400 15px/1.5 'Instrument Sans',system-ui,sans-serif;overflow-x:clip;position:relative;min-height:100svh;display:flex;flex-direction:column}
main{flex:1}
h1,.short,.mod p,.points p{text-wrap:balance}
a{color:inherit;text-decoration:none}
img{max-width:100%;height:auto;display:block}
:focus-visible{outline:1px solid var(--ink);outline-offset:4px}
.sr{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}
.cols{position:absolute;inset:0;pointer-events:none;z-index:0;--dot:repeating-linear-gradient(180deg,var(--rule) 0 7px,transparent 7px 46px);
 background:var(--dot) 25% 0/1px 100% no-repeat,var(--dot) 50% 0/1px 100% no-repeat,var(--dot) 75% 0/1px 100% no-repeat}
.cols.c3{background:var(--dot) 33.333% 0/1px 100% no-repeat,var(--dot) 66.667% 0/1px 100% no-repeat}
.stack{display:grid;gap:2px;justify-items:end}
.p3 .nav,.p3 .foot{grid-template-columns:repeat(3,1fr)}.p3 .nav>*:nth-child(2),.p3 .foot>*:nth-child(2){justify-self:start;padding-left:6px}.p3 .stack{justify-items:start}
header,main,footer{position:relative;z-index:1}
.cap{font:600 10.5px/1.45 'Instrument Sans',sans-serif;text-transform:uppercase;letter-spacing:.06em}
.mono{font:300 12px/1.6 'DM Mono',ui-monospace,monospace;color:var(--mut);letter-spacing:.02em}
.nav{display:grid;grid-template-columns:repeat(4,1fr);align-items:start;padding:16px 18px}
.nav>*:nth-child(2){padding-left:6px}.nav>*:nth-child(n+3){justify-self:end}
.logo{font:italic 400 21px/1 'Instrument Serif',serif}
.nav a.cap:hover,.foot a:hover,.links a:hover{color:var(--mut)}
.serif{font-family:'Instrument Serif',serif;font-weight:400}
.serif i{font-style:italic}
.hero{min-height:min(78svh,760px);display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;padding:40px 18px}
h1{margin:0;font:400 clamp(46px,7.4vw,104px)/.95 'Instrument Serif',serif;letter-spacing:-.01em;max-width:14ch}
h1 i{font-style:italic}
.short{margin:18px 0 0;font:400 clamp(19px,1.9vw,24px)/1.3 'Instrument Serif',serif;max-width:30ch}
.btn{display:inline-flex;align-items:baseline;gap:12px;margin-top:30px;background:var(--ink);color:var(--bg);padding:15px 26px;border-radius:1px}
.btn .cap{font-size:12px}.btn .mono{color:var(--bg);opacity:.7}
.btn:hover{background:#fff6e4}
.needs{margin:16px 0 0}
.shot{margin:0 auto;padding:0 18px 64px;max-width:900px}
.shot img{width:100%;border-radius:1px}
.points{display:grid;grid-template-columns:repeat(3,1fr);padding:8px 0 64px;text-align:center}
.points>div{padding:0 18px}
.points h2{margin:0 0 6px}.points p{margin:0}
.hist{display:flex;justify-content:center;padding:0 18px 72px}
.hist>details{width:min(100%,640px)}
.hist>details>summary{cursor:pointer;list-style:none;text-align:center}.hist>details>summary::-webkit-details-marker{display:none}
.hist>details>summary:hover{color:var(--mut)}
.hist>details[open]>summary{margin-bottom:20px}
.vh-nav{display:flex;flex-wrap:wrap;gap:8px;align-items:center;justify-content:center;margin:0 0 16px}
.vh-nav[hidden]{display:none}
.vh-btn,.vh-pick select{font:300 12px 'DM Mono',monospace;color:var(--ink);background:transparent;border:1px solid var(--rule);border-radius:1px;padding:6px 12px;min-height:36px}
.vh-btn{cursor:pointer}.vh-btn:hover:not(:disabled){border-color:var(--ink)}.vh-btn:disabled{opacity:.3;cursor:default}
.vh-pick,.vh-pos{font:300 12px 'DM Mono',monospace;color:var(--mut);display:inline-flex;gap:8px;align-items:center}
.vh-v{border-top:1px solid var(--rule);padding:12px 0}
.vh-v summary{cursor:pointer;display:flex;flex-wrap:wrap;gap:4px 14px;align-items:baseline}
.vh-ver{font:400 26px/1 'Instrument Serif',serif}.vh-date{font:300 12px 'DM Mono',monospace;color:var(--mut)}.vh-title{font:italic 400 18px 'Instrument Serif',serif}
.vh-cur{font:600 10px 'Instrument Sans',sans-serif;text-transform:uppercase;letter-spacing:.06em;color:var(--mut)}
.vh-body{font-size:14px;color:var(--ink);opacity:.86;margin-top:6px}.vh-body p,.vh-body ul{margin:8px 0}.vh-body ul{padding-left:1.1em}.vh-body li{margin:0 0 5px}
.vh-body code{font:300 12.5px 'DM Mono',monospace;overflow-wrap:anywhere}
.vh.js .vh-v summary{cursor:default;list-style:none}.vh.js .vh-v summary::-webkit-details-marker{display:none}
.foot{display:grid;grid-template-columns:repeat(4,1fr);padding:16px 18px 20px;color:var(--mut)}
.foot>*:nth-child(2){padding-left:6px}.foot>*:nth-child(n+3){justify-self:end}
.mods{display:grid;grid-template-columns:repeat(4,1fr);row-gap:72px;padding:56px 0 80px}
.mod{padding:0 18px;text-align:center;display:flex;flex-direction:column;align-items:center;gap:6px}
.mod h2{margin:0 0 6px;font:400 clamp(30px,3.3vw,46px)/1 'Instrument Serif',serif}.mod h2 a:hover{color:var(--mut)}
.mod p{margin:0;max-width:26ch}
.links{display:flex;gap:16px;margin-top:4px}
.links a{text-decoration:underline;text-underline-offset:3px;text-decoration-color:var(--rule)}
.links a.cap{color:var(--ink)}
@media(max-width:820px){
.cols{display:none}
.nav,.p3 .nav{grid-template-columns:1fr auto}.nav>*:nth-child(2),.nav>*:nth-child(3){display:none}.p3 .nav>*:nth-child(3){display:block}
.p3 .foot{grid-template-columns:1fr 1fr}.p3 .foot>*:nth-child(2){justify-self:end;padding-left:0}.p3 .foot>*:nth-child(3){justify-self:start}
.foot{grid-template-columns:1fr 1fr;row-gap:8px}.foot>*:nth-child(n+3){justify-self:start}.foot>*:nth-child(even){justify-self:end;padding-left:0}
.hero{min-height:0;padding:72px 18px 56px}
.points{grid-template-columns:1fr;row-gap:24px}
.mods{grid-template-columns:1fr 1fr;row-gap:48px}}
@media(max-width:480px){.mods{grid-template-columns:1fr}}
"""


def serif_title(t):
    """The first letter in italic, as in the reference ("Commercial", "Social")."""
    e = html.escape
    return f"<i>{e(t[0])}</i>{e(t[1:])}"


def head(title, search):
    e = html.escape
    return f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<title>{e(title)}</title>
<meta name="claude:search" content="{e(search)}">
<meta name="viewport" content="width=device-width,initial-scale=1">
{FONTS}
<style>
{CSS}</style></head>"""


def page(mod, c):
    e = html.escape
    pts = "".join(f'<div><h2 class="cap">{e(t)}</h2><p class="mono">{e(d)}</p></div>' for t, d in c["points"])
    img, alt = c["image"]
    search = (f"Download page for {c['title']}, an addon for S.T.A.L.K.E.R. Anomaly and G.A.M.M.A.: a dark page with a large "
              "serif title, one line on what it does, a download button, one picture, three short points and the version "
              "history behind a link. Like a ModDB or itch.io download page.")
    return head(f"{c['title']}, download", search) + f"""
<body class="p3">
<div class="cols c3" aria-hidden="true"></div>
<header class="nav">
<a class="logo" href="../index.html">Bert-Gamma-Suite</a>
<div class="cap stack"><a href="../index.html">All mods</a><a href="#history">Version {e(c['version'])}</a><a href="{REPO}/blob/main/mods/{mod}/README.md">Details</a></div>
<a class="cap" href="{e(c['download'])}">+ Download</a>
</header>
<main>
<section class="hero">
<h1>{serif_title(c['title'])}</h1>
<p class="short">{e(c['short'])}</p>
<a class="btn" href="{e(c['download'])}"><span class="cap">Download</span><span class="mono">{e(c['version'])}, zip</span></a>
<p class="mono needs">Needs {e(c['needs'])} Install with Mod Organizer 2.</p>
</section>
<figure class="shot"><img src="img/{img}" alt="{e(alt)}"></figure>
<section class="points">{pts}</section>
<section class="hist"><details id="history"><summary class="cap">Version history</summary>{history_html(c['history'])}</details></section>
</main>
<footer class="foot cap"><span>&#169; 2026 Bert</span><span>S.T.A.L.K.E.R. G.A.M.M.A.</span><a href="../index.html">All mods</a></footer>
{HISTORY_JS}
</body></html>
"""


def hub():
    """modpages/index.html: every addon as a column: name, one line, download, page."""
    e = html.escape

    def col(mod):
        c = MODS[mod]
        return (f'<article class="mod"><h2><a href="{mod}/index.html">{serif_title(c["title"])}</a></h2>'
                f'<p class="mono">Version {e(c["version"])}</p><p>{e(c["short"])}</p>'
                f'<div class="links"><a class="cap" href="{e(c["download"])}">Download</a><a class="cap" href="{mod}/index.html">More</a></div></article>')
    tools = [m for m in MODS if m not in FAMILY]
    search = ("Bert's mods for S.T.A.L.K.E.R. G.A.M.M.A.: a dark page with each addon as a column, its name in a large serif, "
              "one line on what it does and a download link. Like a portfolio index or a ModDB author page.")
    return head("Bert-Gamma-Suite mods", search) + f"""
<body>
<div class="cols" aria-hidden="true"></div>
<header class="nav">
<span class="logo">Bert-Gamma-Suite</span>
<span class="cap">Mods for G.A.M.M.A.</span>
<div class="cap stack"><a href="#living-zone">Living Zone</a><a href="#tools">Tools</a></div>
<a class="cap" href="{REPO}">+ GitHub</a>
</header>
<main>
<h1 class="sr">Bert-Gamma-Suite: mods for S.T.A.L.K.E.R. G.A.M.M.A.</h1>
<section class="mods" id="living-zone" aria-label="The Living Zone addons">{"".join(col(m) for m in FAMILY)}</section>
<section class="mods" id="tools" aria-label="Tools" style="padding-top:0">{"".join(col(m) for m in tools)}</section>
</main>
<footer class="foot cap"><span>&#169; 2026 Bert</span><span>{len(MODS)} addons</span><span>Anomaly 1.5.3</span><a href="{REPO}">GitHub</a></footer>
</body></html>
"""


def images_of(c):
    return ["banner.png", c["image"][0]]


def build():
    """{path: text} for every page, after checking each addon against its page."""
    problems, files = [], {}
    names = zip_names()
    addons = sorted(d for d in os.listdir(os.path.join(ROOT, "mods")) if os.path.isdir(os.path.join(ROOT, "mods", d)))
    for mod in addons:
        if mod not in MODS:
            problems.append(f"{mod}: no mod page (add it to MODS in tools/modpages/build_pages.py)")
        if mod not in names:
            problems.append(f"{mod}: not in tools/package_all.sh, so it has no download")
    for mod, c in MODS.items():
        c["version"] = mod_version(mod)
        c["history"] = changelog(mod)
        c["download"] = download_url(mod, c["version"], names.get(mod, mod))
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
