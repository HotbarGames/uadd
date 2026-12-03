# Lessons index

Full lessons: 1-11, "Before a new addon":
`docs/LESSONS.md`; 12-27, 28-39, 40-47, 48+67, 49-57, 58-66, 68-72 and +: `LESSONS2.md` to `LESSONS9.md`.
Lesson 18: `awk '/^## /{p=/^## 18\./}p' docs/LESSONS*.md`; `+` (more cases):
`grep -n -A14 'Lesson 18 again' docs/LESSONS*.md`.

**Must read.** Before writing/reviewing module Lua (`UADD*/`): all nine files in full (again
after compaction). Harness and flows: 2, 18, 21, 32, 45. Words: 4, 5, 7, 9. Else: its group's `*` and `+`.
A: checked in all modules; P: some or once; N: none.

New problem kind: lesson (newest file with room), check, line here; fix's commit.

## Fonts and drawing
- 2*+ P Read font back from text, not SetFont's return. Cover later windows (scan on open), nameless pages, `L.` copies.
- 5+ P Button, column, shared row: no longer than English; shorten words, not font or scale. Measure.
- 18*+ A Old font back only by U.SaveFont/U.FontBack (the object); by path only for hand-set U.CyrOnOwn label, never game tooltip line.
- 32*+ A Our label: UADD's font, kept over SetFont(Object); button: U.ButtonCyr. No save while ours on. Held: U.FontsKept (tips too); off: U.FontsForced; on: U.FontOursOn.
- 33* P Game menu checkbox, dropdown: add our initializer setting button.fontString. Test what's drawn.
- 38*+ P Game menu row (MenuUtil): SetFont/CreateFontString throws. U.Locked, U.CyrOnLocked, read back; else its object, English.
- 44* P Label with hand-set font: our font object, else U.CyrOnOwn (its size), read back. Text box: hint only, never typed text. Line "- Name": keep.
- 45*+ A Cyrillic: always Cyrillic font. Back: English first, then old font (U.CyrFix/CyrUnfix), by addon's setter. Check sees only flows.
- 46*+ A Button state fonts (hover, press, grey): Cyrillic in all (U.ButtonCyr/ButtonBack) or none; protected: English. BoxGuard: U.BoxGiveUp.
- 47* A Saved font object: back only by U.SetFontObject (U.SafeFontObject); edit box's record loops.
- 51+ A Mark our file lacks (· • ×) in our font: U.Glue swaps it where drawn, exact text back on off; we join with « — ». Check: boxes.lua.
- 54+ P Our file drawn by anyone (family's Cyrillic member): U.Glue.Watch even if "already Cyrillic"; new rows: same frame.
- 70 P Another addon's frames: game family + Cyrillic = our file (U.Glue); core guards frames, tip (Glue.Once).

## Hooks and game-wide state
- 12*+ A Hook on all chat, tips, frames: cheap test first. Per-frame hook: keep last English, Ukrainian.
- 53+ A Refilled tooltip: keep answers by text (U.TextMemo) or EXEMPT why.
- 16 A Never CreateFrame an EditBox, variable kind, or shown throwaway: UADD.WidgetMethods(kind).
- 19*+ A Hooks under U.Safe (5 errors: off); game-wide state only by core helpers. English-back hook, or after off: pcall, U.ReportError, U.Fault, ns.On().
- 21 A New module: chaos_mods.py recipe, same commit; survives odd values, off/on x100, combat, own errors. Never call geterrorhandler().
- 22+ A No two `.-`/`.*` over a line: find(s, mark, 1, true). "Wait": cheap, uncached. Clock.py time limits. Reader: step budget.
- 23*+ P Off: English back only while text is ours. Text drawn once keeps its key: two keys may share a Ukrainian.
- 26* P Addon's SetText may draw, then throw: read back, U.Fault each error; setter fails: English to its string.
- 28* P Another UA addon hooks text: held, addon's last English, whole, in their call. UADD off: leave their line.
- 35* A Chat U.ChatHook, print U.PrintHook, frames U.OnNewFrame/OnNewFontString. U.Plain first; U.GameMade: leave. No combat scan. Gate by hash. Off in instances.
- 36 P Redraw, walk, popups: never in combat; core Tell or U.AfterCombat, once, last state.
- 37+ P Install only if ns.On(); test: off restores its function.
- 39+ P Box/dead-key guards: always, on or off; an error: addon's output. Beware code taking Cyrillic first byte.
- 48+ P Hidden pages fill 4000-frame walk: skip, walk on OnShow.
- 49+ P Frame a library lends (LibQTip): never HookScript; hook the library call, look next frame. Post-hooks in U.SafeCall.
- 57 P Secure child protects its window (2nd return false): walk it; skip by U.WalkFrames.Protected.
- 59 P ScrollBox row method in closure: hook before first show; missed rows: GetElementData; swap in pcall.
- 61 P List with nil holes: no `#`, keep a count.
- 66 P Leatrix "F"+16 root: only if its files made it (U.OnNewFrame at load) or by title; never a sibling's.
- 67 P Hold/on-off redraw: words; refresh shown tabs.
- 71 P Page built while held: on release fix its frames and items (tips), read font back; format keys stay.
- 72 P ModifyMenu runs in client order: post-hook Menu.PopulateDescription by root tag, one initializer a row, stop at divider.

## Finding and matching texts
- 1*+ P List all English shown: scan_addon.py. Never write a global; swap only English on its frames. Popups: U.Popups.Register, SushiPopups.
- 6*+ P Glued line: ask each part; one unknown = whole English. Flow per template, real glued line. New joiner: tooltip gate too. Never ship "•".
- 7*+ P Free slot: one name; never a colour code, number, clock or glue-only template. New joiner: SEPS, wider first. Whole-line module: glue=True in halves_mods.
- 13*+ P Player's text stays as typed, lists and labels too; know it by source, not words.
- 14*+ P Word the addon saves or compares stays English (STAY). Saved and shown: wrap saving call for English.
- 15*+ P Words set once: redo on on/off/hold/rebuild. Slot filled with English: whole line English unless ours. Our word via game global: only while Cyrillic. Updates: new `..` around L.
- 27*+ P Our word glued into a line that may stay English: its English back first, off and held too.
- 30 P Settings sub-pages: by subcategories/parentCategory links, not name; rename only while ours or its English.
- 31* P Cell of our word + player name, note, money, age: a reader per cell kind swaps only ours; one missing = whole English.
- 34*+ P Map/quest API English is a game name: U.Place/UADD.UALL.Quest, only for waypoint/map chain, tracked quest. Never keep "wait".
- 50+ P One data in forms: a reader, a flow each. Game name in a sentence: n slot, sources' case. Wrapping box: measure all.
- 52 P Slot with a name of the addon's own set (spec, scale): not free; sources' word, else whole English.
- 55 P Word in another sense, right one later: SENSE + glossary word. "<set> (<spec>)": both or English.
- 56 P Item name alone in a row: read by row data, Item route; collect what pages draw; gate lets new shapes in.

## Words and game names
- 3 N Each version read UALLF's Settings.lua, *Hooks.lua: skip its parts, use its words. Grep both sources before naming; note versions.
- 4 A Word decided against: BANNED in test_banned_words.py, right word in glossary, same commit.
- 8 P Owner's word: same turn glossary (owner, date), GLOSSARY.md row if needed, ban the old.
- 9*+ P Never write a game name (item, spell, NPC, zone, quest): runtime ClassicUA's, then UALLF's, else rephrase/whole English. SHOWS module: game_names_src.py reader. Other sense: NO_WORD, SENSE (55).
- 17+ A Glossary profession, rank, trainer, weapon: UALLF's exact word, else its pattern; ban the old.
- 20+ A Game names only through UADD.UALL routes; stubs patch UADD.UALL; module in SHOWS (test_uall_routes).
- 25* A ClassicUA first, then UALLF. Never ask text with [ ( | a line break or edge spaces. Both in every TOC's OptionalDeps.
- 40*+ A Saved name cache: sign by ProviderSig(), mark sources per kind; never save partial or unsaved; wait for ClassicUA. Objectives: UADD.UALL.Item, else as is.
- 62 A Glued words: BANNED regex.
- 43* P No What's New/News/changelog windows: no hook, skip in extractors. Ours: open button, one-line notice (KEEP in news_texts.py).

## Generator, checks, records
- 10 A Checks read untracked files too; local-only: ignore.
- 11 A Each addon_versions.json record: a version (VERSION_FROM). Owner's steps: only what real client shows.
- 29 A New Lua file: in the TOC, same change (path-reading test).
- 41+ A Faster check: same checks and order; dead job = FAIL + repro; keep old code to compare.
- 42*+ P --update-versions never hides new texts (--module: only English-on-purpose). Extractor: each place shown, keys as shown (\n, \\).
- 58 A Tools read addons only via addons_path.py (pin, pin_addons.py), never live; game newer: drift note.
- 60+ P Update fails flow: new lines from pinned code, never memory; shown/hidden vs UADD off.
- 63+ A Missing addon: named skip; or FAIL. Ignore pin/main input. Cheap --prove: test_prove. Read all spec forms.
- 64 A Hooked names in pin (drift_hooks.py), or ALLOW+why.
- 65 A Land only by tools/land.py.
- 68 A Installed UADD's facts (version, guardLast): live folder, not the pin.
- 69 A Tool refuses unused input (run.py: --fresh only); short keys unique (modules.py ALIAS).

## New addon and release
- Before a new addon*: that list first.
- 24 A Module by TOC Title in README, core TOC Notes, curseforge-description.md + Thanks; no "coming next". Release: paste, stamp page.
