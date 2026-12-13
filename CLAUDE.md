# Bert-Gamma-Suite – working rules

Addons for S.T.A.L.K.E.R. G.A.M.M.A. / Anomaly 1.5.3. One folder per addon in `mods/<mod>/`,
tests in `tests/<mod>/`, mod pages in `modpages/<mod>/`, tools in `tools/`.

## Every addon always has an up-to-date mod page with version history

This is a standing rule from the owner. It applies to every addon, new or changed.

- **New addon:** give it a mod page in the same change. Add its content to `MODS` in
  `tools/modpages/build_pages.py`, its images to `JOBS` in
  `tools/modpages/render.js` (banner, mockups from the addon's real output, `shot_*.png`
  screenshot placeholders), and a row with a `[mod page](modpages/<mod>/README.md)` link in
  the root `README.md`. Also add it to `MODS` in `tools/check_all.sh` and to
  `tools/package_all.sh`.
- **Any release of an addon:** bump `Version X.Y.Z` in `mods/<mod>/README.md`, add a
  `## X.Y.Z – YYYY-MM-DD[ – title]` entry at the top of `mods/<mod>/CHANGELOG.md`, update
  the page content (features, options, limits, images) when behaviour changed, then run
  `python3 tools/modpages/build_pages.py`. Update the version in the root `README.md` too.
- **Version history:** comes from `CHANGELOG.md`, so write the changelog for players.
  On the page it is a browsable module that shows one version at a time; never put the full
  history open on the page (the owner finds that cluttered).
- `tools/check_all.sh` fails when an addon has no page, a page is out of date, the README
  and changelog versions differ, or an image is missing. Run it before every commit.

- **Look:** every page and the index share one design, the owner's choice: sand ground, a
  grid of thin lines, small capital labels and menu, a huge title bottom left with the
  tagline bottom right (its last part in the coral accent), one picture in a grid cell
  (the addon's first mockup). It lives in `CSS`, `page()` and `hub()` in `build_pages.py`;
  keep new pages in it.

`modpages/index.html` lists every addon and is rebuilt with the pages. See
`tools/modpages/README.md` for how pages and images are built.

## Other conventions

- Scripts and XML text are ASCII; XML is `windows-1251` encoded like the game's.
- Tests run with LuaJIT and the mock engine in `tests/lib/`:
  `luajit tests/<mod>/run_tests.lua`. Some tests need a local xray-monolith checkout
  (`MONOLITH_SCRIPTS`, default `/home/user/themrdemonized/xray-monolith/gamedata/scripts`).
- `tools/package_all.sh` builds the MO2 zips in `dist/` (not committed).
