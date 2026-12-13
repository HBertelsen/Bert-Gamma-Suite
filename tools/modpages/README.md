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
   `index.html`.

Modern PDA Chat draws its banner and preview with its own font atlases:
`python3 tools/modpages/pda_chat_images.py` (after `tools/fontgen/make_font.py`).

Placeholders are named `shot_*.png`: save an in-game screenshot over the file and the pages
pick it up. Run step 3 again only if you want to redraw the other images (it overwrites the
placeholders too, so keep your screenshots elsewhere first or remove those lines from
`render.js`).
