# Modern PDA Chat - plan

Spec: `docs/superpowers/specs/2026-12-12-modern-pda-chat-design.md`.

1. **Font atlases** - `tools/fontgen/make_font.py` (Roboto Condensed, weight 500, em 1.39 % of
   the screen height, Windows-1251, A8 DDS + ini per screen height) and `check_font.py` (reads
   them as the engine does, draws text). Panels and bar: `make_panels.py`.
2. **Style** - `bpc_style.script`: layout for any x scale, PDA log layout, colours. Tests first.
3. **DXML** - `modxml_bpc_messages.script` on fixture XMLs through the real `dxml_core`
   (`tests/lib/dxml_env.lua`).
4. **News hook** - `bpc_messages.script` with window stubs: header, colours, panel under the
   text via `AttachChildKeepOwner`, height, options, older exes, registration.
5. **MCM, strings, DLTX, XML** - every option has its text (test).
6. **Ship** - README, CHANGELOG, mod page (images from the real atlas), check_all, package,
   review, push.
