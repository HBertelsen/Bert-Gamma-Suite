# Minimal Chat Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Status:** approved by the owner 2026-12-22: the sender on its own line, the clock right after it, the
text under them.

**Goal:** The game's messages as plain grey text in the lower left corner, in the run timer's font.

**Architecture:** The game keeps its own message list: it already stacks from the bottom, fades each
message and saves it in the PDA log. One script callback (`on_news_received`) restyles each message
as it arrives and moves the list to the corner. No XML, font or texture is changed.

**Tech Stack:** Anomaly 1.5.3 / modded-exes Lua (LuaJIT), tests with LuaJIT and `tests/lib/`.

**Spec:** the Design section below.

## Design

### What the player sees

- The sender with a small clock after it, and the text on the next line, wrapped at the width:

  ```
  Wolf, Rookie Village  14:31
  Bandits by the old mill. Stay off the road if you are heading
  north, they have a sniper on the roof.
  ```

- The clock is the game time the message came, one font size smaller (Letterica 16) and a darker grey
  (160, 160, 155; the 140 of the draft vanished on a bright ground). Other places considered: before the sender (reads as a log, the sender comes
  second) and at the right edge (stands alone without a panel).
- Font Letterica 18 and grey 205, 205, 200, as the run timer's defaults. The sender is the same grey, a
  little lighter (238, 238, 232). No picture, panel or other colour.
- The newest message is at the bottom, just above G.A.M.M.A.'s fire mode and ammo (y 725 of 768).
- Unchanged: how long a message stays, its sound, dialogs, hints and the PDA's message log, which
  still has the picture, time and full text.

### MCM options

| Option | Default |
|---|---|
| Minimal chat | on |
| Show the time | on |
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
- Sender (`caption`), clock (`time`) and text (`msg`) are three windows of the message and fade together.
  The fade replaces our own alpha, so the text may look slightly stronger than the timer's 215.
- Do not use `SetEllipsis` for a long sender: `GetElipsisText` (`UILines.cpp`) writes into a buffer of
  the text's own length, and cutting one wide letter for `..` needs one byte more. We shorten it in Lua.
- `SetText`, `SetFont` and `SetTextColor` mark the text for a new layout; `AdjustHeightToText` does it.
- G.A.M.M.A.'s HUD has a thin psi bar at x 17-88, y 642-647. A tall stack of messages can cross it.

## Global Constraints

- Folder `mods/minimal_chat/`, prefix `bmc_`, MCM path `minimal_chat/<key>`, log lines `!BMC `, version
  `0.1.0`, download `Bert_Minimal_Chat`.
- On engine windows only `Show`, `SetText`, `SetFont`, `SetTextColor`, `SetWndPos`, `SetWndSize`,
  `AdjustWidthToText`, `AdjustHeightToText` and getters. Never `SetEllipsis`. Never attach, detach, create or destroy one.
- Every callback in `pcall`; an error is logged and the message still shows.
- Scripts and XML ASCII; no `os.remove`, `os.rename`, `os.execute`, `os.exit`, `io.popen`.
- Works without MCM (defaults) and does nothing on an exe without `on_news_received`.

## Review Focus

1. A message longer than the list: it shows in full (Task 2 `test_long_message_grows_the_list`).
2. No sender, or no text ("stash found" has only a caption): no empty line and no stray gap (Task 2
   `test_no_sender`, `test_no_text`).
3. Colour codes from other addons, also named ones like `%c[ui_gray_2]`: none left as text (Task 1).
4. Switched off in MCM during play: the next message is the game's own, at its old place (Task 2
   `test_switched_off_puts_the_list_back`).
5. An engine window lacks a method: logged, no crash, the next message still handled (Task 2).

**Changed after the review (0.1.0):** the list always reaches from the top of the screen down to
the newest message (no `HEIGHT`, no growing), because room for only the newest message made the
game remove the ones above it. The colours are opaque: text 190, 190, 185 (what the timer's
see-through 205, 205, 200 looks like on the screen), sender 238, 238, 232, clock 160, 160, 155.
Tests: `long_message_stays_when_the_next_one_comes`, `many_messages_at_once_all_stay`,
`raised_chat_goes_back_after_a_long_message`, `colours_are_opaque`.

---

### Task 1: The text of a message

**Files:** create `mods/minimal_chat/gamedata/scripts/bmc_text.script`; test
`tests/minimal_chat/run_tests.lua`, `tests/minimal_chat/test_text.lua`

**Interfaces:** produces `sender(s) -> string`, `body(s, keep_colors) -> string`,
`shorten(s, fits) -> string` (`fits(s) -> boolean`). Pure Lua.

- [ ] Write the tests:
  - `sender("Item received:")` -> `Item received`; colour codes and spaces at the ends removed; nil -> `""`
  - `body("%c[default]Hi", false)` -> `Hi`; named codes like `%c[ui_gray_2]` removed too
  - `body(s, true)` keeps the codes
  - line breaks (`\n` as the game writes them) at the start of the text go, those inside stay
  - `shorten` returns the text itself when it fits, else the longest start that fits with `..` after it
- [ ] Run `luajit tests/minimal_chat/run_tests.lua` -> FAIL. Implement -> PASS. Commit.

### Task 2: The message and its place

**Files:** create `mods/minimal_chat/gamedata/scripts/bmc_chat.script`; test
`tests/minimal_chat/test_chat.lua` (window stand-ins from
`origin/claude/gifted-tesla-fnw906:tests/pda_chat/test_messages.lua`, with a list that measures and
drops items as `CUIGameLog::Update` does)

**Interfaces:** consumes `bmc_text`, `bmc_mcm.opts()`. Produces `X = 15`, `BOTTOM = 718`,
`HEIGHT = 270`, `GAP = 5`, `SIZES`, `GREY`, `SENDER`, `CLOCK`, `place(list, need_h, o)`, `style(item, time, caption, msg, icon, list, o)`,
`on_game_start()`.

- [ ] Write the tests: `test_picture_is_hidden`, `test_text_starts_under_the_sender`,
  `test_clock_right_after_the_sender` (small font, darker grey, both on the same foot line),
  `test_clock_off`, `test_long_sender_is_shortened_before_the_clock`, `test_no_sender` (the clock
  stands first), `test_no_text`,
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

**Interfaces:** produces `DEFAULTS`, `get(key)`, `opts()`, `on_mcm_load()`; keys `enabled`, `time`,
`size`, `width`, `x`, `y`, `colors`.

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
- [ ] The clock: clearly smaller than the sender, and on the same foot line?
- [ ] The psi bar: does a stack of messages cross it? If so, raise `BOTTOM` or move the chat in MCM.
- [ ] The grey next to the run timer's: same shade? If the text looks stronger, darken `GREY`.
- [ ] Bright sky and snow: still readable without a panel?
- [ ] Options change on the next message; switched off, the game's own look is back.

Publishing and merging to `main` wait for the owner's go-ahead.
