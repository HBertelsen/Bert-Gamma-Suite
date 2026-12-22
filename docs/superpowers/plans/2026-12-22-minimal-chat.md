# Minimal Chat Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Status:** proposal. Nothing is built before the owner has approved it and picked look A or B.

**Goal:** The game's messages as plain grey text in the lower left corner, in the run timer's font.

**Architecture:** The game keeps its own message list: it already stacks from the bottom, fades each
message and saves it in the PDA log. One script callback (`on_news_received`) restyles each message
as it arrives and moves the list to the corner. No XML, font or texture is changed.

**Tech Stack:** Anomaly 1.5.3 / modded-exes Lua (LuaJIT), tests with LuaJIT and `tests/lib/`.

**Spec:** the Design section below.

## Design

### What the player sees

- Look A (recommended): `Wolf, Rookie Village: Bandits by the old mill.` Sender first, text right after,
  wrapped under it. Look B: the sender on its own line, the text under it.
- Font Letterica 18 and grey 205, 205, 200, as the run timer's defaults. The sender is the same grey, a
  little lighter (238, 238, 232). No picture, time, panel or other colour.
- The newest message is at the bottom, just above G.A.M.M.A.'s fire mode and ammo (y 725 of 768).
- Unchanged: how long a message stays, its sound, dialogs, hints and the PDA's message log, which
  still has the picture, time and full text.

### MCM options

| Option | Default |
|---|---|
| Minimal chat | on |
| Text size | medium (small, medium, large: the run timer's three fonts) |
| Width | 270 (200-450) |
| Move sideways / up and down | 0 / 0 |
| Keep colours in the text | off (on: for example Loot Popups' rarity colours) |

### Approaches considered

1. **Restyle the game's own messages in the callback (chosen).** Small, and works with every addon that
   sends messages. Cannot change how long a message stays or how it fades.
2. **Our own chat window, the game's list hidden.** Full control, but we would have to rebuild
   stacking, fading, delays and level changes.
3. **Bring back Modern PDA Chat with a minimal setting.** Keeps its own font files, which replaced
   Arial 14 everywhere and gave black text in 0.1.0, and moves engine windows to draw a panel.

### Facts from the engine (xray-monolith)

- `CUIMessagesWindow::AddIconedPdaMessage` lays a message out, then calls `on_news_received(item, time,
  caption, msg, icon, list, tags)`, then lets the list measure its items again. Changes made in the
  callback are therefore placed correctly.
- `sp_log_list` (`messages_window.xml`: x 15, y 365, 800 x 270, `inverse_dir="1"`) is aligned to its
  bottom edge. Moving the list is enough. It is made anew on every level load.
- `CUIGameLog::Update` removes a message that does not fit inside the list. A very long message would
  never show, so the list must grow for it.
- The fade sets the alpha of `msg`; text inside `%c[...]` takes the same alpha, so the sender fades too.
  It also replaces our own alpha, so the text may look slightly stronger than the timer's 215.
- `SetText`, `SetFont` and `SetTextColor` mark the text for a new layout; `AdjustHeightToText` does it.
- G.A.M.M.A.'s HUD has a thin psi bar at x 17-88, y 642-647. A tall stack of messages can cross it.

## Global Constraints

- Folder `mods/minimal_chat/`, prefix `bmc_`, MCM path `minimal_chat/<key>`, log lines `!BMC `, version
  `0.1.0`, download `Bert_Minimal_Chat`.
- On engine windows only `Show`, `SetText`, `SetFont`, `SetTextColor`, `SetWndPos`, `SetWndSize`,
  `AdjustHeightToText` and getters. Never attach, detach, create or destroy one.
- Every callback in `pcall`; an error is logged and the message still shows.
- Scripts and XML ASCII; no `os.remove`, `os.rename`, `os.execute`, `os.exit`, `io.popen`.
- Works without MCM (defaults) and does nothing on an exe without `on_news_received`.

## Review Focus

1. A message longer than the list: it shows in full (Task 2 `test_long_message_grows_the_list`).
2. No sender, or no text ("stash found" has only a caption): no stray colon (Task 1).
3. Colour codes from other addons, also named ones like `%c[ui_gray_2]`: none left as text (Task 1).
4. Switched off in MCM during play: the next message is the game's own, at its old place (Task 2
   `test_switched_off_puts_the_list_back`).
5. An engine window lacks a method: logged, no crash, the next message still handled (Task 2).

---

### Task 1: The text of a message

**Files:** create `mods/minimal_chat/gamedata/scripts/bmc_text.script`; test
`tests/minimal_chat/run_tests.lua`, `tests/minimal_chat/test_text.lua`

**Interfaces:** produces `line(sender, text, keep_colors) -> string`. Pure Lua.

- [ ] Write the tests:
  - `line("Wolf", "Hi", false)` -> `%c[255,238,238,232]Wolf:%c[default] Hi`
  - `"Item received:"` gives one colon, not two; a sender ending in `.`, `!` or `?` gets none
  - empty sender -> the text only; empty text -> the sender only, no colon; both empty -> `""`
  - `keep_colors == false` removes every `%c[...]`; `true` keeps those in the text
  - line breaks (`\n` as the game writes them) at the start of the text go, those inside stay
- [ ] Run `luajit tests/minimal_chat/run_tests.lua` -> FAIL. Implement -> PASS. Commit.

(Look B: the colon and space become a line break; the tests change accordingly.)

### Task 2: The message and its place

**Files:** create `mods/minimal_chat/gamedata/scripts/bmc_chat.script`; test
`tests/minimal_chat/test_chat.lua` (window stand-ins from
`origin/claude/gifted-tesla-fnw906:tests/pda_chat/test_messages.lua`, with a list that measures and
drops items as `CUIGameLog::Update` does)

**Interfaces:** consumes `bmc_text.line`, `bmc_mcm.opts()`. Produces `X = 15`, `BOTTOM = 718`,
`HEIGHT = 270`, `SIZES`, `GREY`, `place(list, need_h, o)`, `style(item, time, caption, msg, icon, list, o)`,
`on_game_start()`.

- [ ] Write the tests: `test_only_the_text_shows` (icon, time and caption hidden),
  `test_font_and_grey_of_the_run_timer` (equal to `ui_bip_timer.SIZES.medium` and `COLORS.grey` rgb),
  `test_text_wraps_at_the_width`, `test_item_is_as_high_as_its_text`,
  `test_list_ends_above_the_ammo`, `test_moved_by_the_options_but_kept_on_screen`,
  `test_long_message_grows_the_list`, `test_list_does_not_shrink_under_a_visible_message`,
  `test_switched_off_puts_the_list_back`, `test_new_level_starts_over`,
  `test_error_is_logged_and_the_next_message_works`, `test_exe_without_the_callback`,
  `test_no_engine_window_is_attached_or_detached`.
- [ ] Run -> FAIL. Implement -> PASS. Commit.

### Task 3: MCM

**Files:** create `mods/minimal_chat/gamedata/scripts/bmc_mcm.script`,
`mods/minimal_chat/gamedata/configs/text/eng/ui_st_bmc.xml`; test `tests/minimal_chat/test_mcm.lua`

**Interfaces:** produces `DEFAULTS`, `get(key)`, `opts()`, `on_mcm_load()`; keys `enabled`, `size`,
`width`, `x`, `y`, `colors`.

- [ ] Tests: defaults without MCM; every option has a title in the text file; an unknown value falls
  back to the default. Run -> FAIL. Implement -> PASS. Commit.

### Task 4: Page, package and checks

**Files:** create `mods/minimal_chat/README.md`, `CHANGELOG.md`, `modpages/minimal_chat/`; modify
`tools/check_all.sh`, `tools/package_all.sh`, `tools/modpages/build_pages.py`,
`tools/modpages/render.js`, root `README.md`

- [ ] README: options, limits (needs `on_news_received`), "remove Modern PDA Chat first: both restyle
  the same messages".
- [ ] Picture from the addon's real output, as for the other addons; build the pages.
- [ ] `tools/check_all.sh` -> all ok. `tools/package_all.sh` -> `dist/Bert_Minimal_Chat_0.1.0.zip`. Commit, push.

### Task 5: Test in the game (the owner)

- [ ] A short and a long message, an item received, a new task: grey, lower left, clear of the ammo.
- [ ] The psi bar: does a stack of messages cross it? If so, raise `BOTTOM` or lower the number of lines.
- [ ] The grey next to the run timer's: same shade? If the text looks stronger, darken `GREY`.
- [ ] Bright sky and snow: still readable without a panel?
- [ ] Options change on the next message; switched off, the game's own look is back.

Publishing and merging to `main` wait for the owner's go-ahead.
