# Mod page tools

Builds the pages in `modpages/` (README.md for GitHub/ModDB, index.html as a web page) and
their images.

1. `luajit tools/modpages/sample_text.lua > tools/modpages/sample_text.json` – runs all four
   addons together in the test mock engine and records the text they write (journal,
   obituary, notes, greetings, death notices, dreams).
2. `tools/modpages/fetch_fonts.sh` – downloads the fonts (PT Sans Narrow, PT Serif, Marck
   Script, Neucha; all SIL Open Font License) into `tools/modpages/.fonts/`.
3. `node tools/modpages/render.js` – renders banners, UI mockups, diagrams and screenshot
   placeholders with Playwright into `modpages/<mod>/img/`.
4. `python3 tools/modpages/build_pages.py` – writes `modpages/<mod>/README.md` and
   `index.html`, and `modpages/index.html`: one page with every addon's banner, version and
   a link to its page (each page links back to it). All pages share one look (`CSS` in
   `build_pages.py`): sand ground, thin grid lines, a huge title, the tagline with a coral
   accent, and the addon's first mockup as the picture on the first screen. The version comes from `mods/<mod>/README.md` ("Version X.Y.Z") and the
   version history from `mods/<mod>/CHANGELOG.md` (headings `## X.Y.Z – YYYY-MM-DD[ – title]`,
   newest first). On the web page the history is a pager: one version at a time, Older /
   Newer and a version picker, links like `#v1.3.0` open that version; without JavaScript
   it is a list with only the newest open. On GitHub the older versions are folded away.
   `--check` writes nothing and fails if an addon in `mods/` has no page, a page is out of
   date, the README and changelog versions differ, or an image is missing (run by
   `tools/check_all.sh`).

Lightweight Loot Popups takes its text from the addon itself:
`luajit tools/modpages/llp_sample.lua > tools/modpages/llp_sample.json` (runs the addon in
its test engine through one looted body) before step 3.

Modern PDA Chat draws its banner and preview with its own font atlases:
`python3 tools/modpages/pda_chat_images.py` (after `tools/fontgen/make_font.py`).

Placeholders are named `shot_*.png`: save an in-game screenshot over the file and the pages
pick it up. Run step 3 again only if you want to redraw the other images (it overwrites the
placeholders too, so keep your screenshots elsewhere first or remove those lines from
`render.js`).
