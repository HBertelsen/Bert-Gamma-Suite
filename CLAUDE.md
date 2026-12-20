# Bert-Gamma-Suite – working rules

Addons for S.T.A.L.K.E.R. G.A.M.M.A. / Anomaly 1.5.3. One folder per addon in `mods/<mod>/`,
tests in `tests/<mod>/`, mod pages in `modpages/<mod>/`, tools in `tools/`.

## Every addon always has an up-to-date mod page with version history

This is a standing rule from the owner. It applies to every addon, new or changed.

- **New addon:** give it a mod page in the same change. Add its content to `MODS` in
  `tools/modpages/build_pages.py` (title, one short line, three points, what it needs, one
  picture), its images to `JOBS` in `tools/modpages/render.js` (banner for GitHub, a mockup
  from the addon's real output), and a row with a `[mod page](modpages/<mod>/README.md)`
  link in the root `README.md`. Also add it to `MODS` in `tools/check_all.sh` and to
  `tools/package_all.sh` (that name is the download's name; every download starts with
  `Bert_`, e.g. `Bert_Wide_Minimap`).
- **Any release of an addon:** bump `Version X.Y.Z` in `mods/<mod>/README.md`, add a
  `## X.Y.Z – YYYY-MM-DD[ – title]` entry at the top of `mods/<mod>/CHANGELOG.md`, update
  the page content (features, options, limits, images) when behaviour changed, then run
  `python3 tools/modpages/build_pages.py`. Update the version in the root `README.md` too.
  After pushing, and with the owner's go-ahead, publish the download:
  `python3 tools/release.py --publish <mod>` (GitHub release `<mod>-v<version>`, which the
  page's Download button points to). Without `--publish` it only shows what it would do.
  Cloud sessions may not create releases (GitHub answers 403): there the owner publishes with
  the **Publish downloads** workflow (Actions → Run workflow on `main`,
  `.github/workflows/release.yml`), which runs `check_all.sh` first.
- **Version history:** comes from `CHANGELOG.md`, so write the changelog for players.
  On the page it is a browsable module that shows one version at a time; never put the full
  history open on the page (the owner finds that cluttered).
- `tools/check_all.sh` fails when an addon has no page, a page is out of date, the README
  and changelog versions differ, or an image is missing. Run it before every commit.

- **Short pages:** the goal is to reach the player fast and get a download. A page has the
  title, one line on what the addon does, the Download button, what it needs, one picture,
  three points of under ten words, and the version history folded behind one link. No long
  descriptions, option tables or limits on the page: those stay in `mods/<mod>/README.md`
  (the page's Details link). Write tight, plain English.
- **Look:** the site is called "Berts Gamma Suite". The index (`hub()`) opens with the
  campfire picture (`modpages/img/hero.webp`) full screen, the name in heavy white Geist,
  the line "A collection of mods for Stalker Anomaly and Gamma" and a scroll arrow at the
  bottom centre; then every addon in a plain list: name, version, one line, an orange
  Download button (the fire's colour) and More. The mod pages (`page()`) share the dark
  look: soot ground, parchment text, Instrument Serif titles with the first letter in
  italic, tiny capitals for the menu, DM Mono details, faint dotted column lines. It lives in
  `CSS`, `HOME_CSS`, `page()` and `hub()` in `build_pages.py`; keep new pages in it.

`modpages/index.html` lists every addon and is rebuilt with the pages. See
`tools/modpages/README.md` for how pages and images are built.

## Game Lua – standing rules (from the load crash on 2026-12-13)

The game's Lua is not stock Lua, and our tests ran in stock LuaJIT: Persistent Favorites 0.1.0
crashed on every load (`os.remove` is nil in the game), and The Zone Remembers silently lost
its backups the same way. Follow these every time:

- **Only what the game has.** The modded exes remove `os.execute`, `os.rename`, `os.remove`,
  `os.exit` and `io.popen` (xray-monolith `src/xrServerEntities/script_storage.cpp`,
  `disable_os_funcs`). Never use them: `tools/check_engine_lua.py` (in `check_all.sh`) fails
  if you do. Any other library function or engine method: find it in the exe's bindings
  (xray-monolith source, `lua_help.script`) before using it; if an exe may lack it, check it
  exists and fall back.
- **Files with `io.open` only.** Keep the previous version by reading the old file and writing
  `<file>.bak`, then write the file itself. No `.tmp` files (nothing can remove them). To
  "delete" a file, empty it; readers treat an empty file as missing, so valid data is never an
  empty file (write a header line).
- **Loading never throws.** Code that runs while a save loads (`on_game_start`,
  `actor_on_first_update`, `on_game_load`, `load_state`, `on_xml_read`) and every file read or
  write runs in `pcall`, logs `!<PREFIX> ...` and carries on without the feature.
- **Tests see the game's Lua.** Both test harnesses load game scripts with
  `tests/lib/engine_lua.lua`. When you find another way the game differs from stock Lua, add
  it there first and watch a test fail, then fix the code.
- **Engine-owned windows.** Never `DetachChild`, destroy or keep a window the engine owns unless
  the exe says it keeps owning it (`IsAutoDelete()` is false); otherwise skip the feature.
- **Textures the game tints are 32-bit with white colour** (font atlases, UI pieces), never
  alpha-only (A8): another mod may draw them with a shader that uses the texture's colour
  (G.A.M.M.A.'s Tactical Fonts does for the Arial 14 slot), and A8 then draws black.
  `tools/fontgen/check_font.py` (in `check_all.sh`) enforces it for font atlases.
- **Global side effects are documented.** A change other UI also sees (a font slot, a texture,
  an ltx value) is named in the addon's README with how to undo it.
- **A crash report** gets: the cause fixed, a test that reproduces it under the game's
  conditions, a rule here when the cause is a kind of mistake, and a release with a
  `– crash fix` changelog entry.

## Other conventions

- Scripts and XML text are ASCII; XML is `windows-1251` encoded like the game's.
- Tests run with LuaJIT and the mock engine in `tests/lib/`:
  `luajit tests/<mod>/run_tests.lua`. Some tests need a local xray-monolith checkout
  (`MONOLITH_SCRIPTS`, default `/home/user/themrdemonized/xray-monolith/gamedata/scripts`).
- `tools/package_all.sh` builds the MO2 zips in `dist/` (not committed).
