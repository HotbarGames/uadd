# Lessons index

Full: `docs/LESSONS*.md` (1-11, "Before a new addon": `LESSONS.md`). Lesson 18: `awk '/^## /{p=/^## 18\./}p' docs/LESSONS*.md`; `+` (more cases):
`grep -n -A14 'Lesson 18 again' docs/LESSONS*.md`.

**Must read.** Module Lua: all ten in full, again after compaction. Harness, flows: 2, 18, 21, 32, 45. Words: 4, 5, 7, 9. Else: group's `*`, `+`.
A: checked in all modules; P: some/once; N: none.

New kind: lesson (newest file with room), check, line here; one commit.

## Fonts and drawing
- 2*+ P Read font back from text, not SetFont's return. Cover later windows, nameless pages, `L.` copies.
- 5+ P Button, column, shared row: no longer than English; shorten words, not font or scale. Measure.
- 18*+ A Old font back only by U.SaveFont/FontBack (object); by path only: hand-set U.CyrOnOwn label, never tip line.
- 32*+ A Our label: our font over SetFont(Object); button U.ButtonCyr; no save while ours. Held U.FontsKept (tips too), off U.FontsForced, on U.FontOursOn.
- 33* P Game menu checkbox, dropdown: our initializer sets button.fontString. Test what's drawn.
- 38*+ P Game menu row (MenuUtil): SetFont/CreateFontString throws. U.Locked, U.CyrOnLocked, read back; else its object, English.
- 44* P Hand-set font label: our font object, else U.CyrOnOwn (its size), read back. Text box: hint only, never typed. Line "- Name": keep.
- 45*+ A Cyrillic: Cyrillic font. Back: English, then old font (U.CyrFix/CyrUnfix) by addon's setter. Checks see flows only; stand-ins: real fonts.
- 46*+ A Button state fonts (hover, press, grey): Cyrillic in all (U.ButtonCyr/ButtonBack) or none; protected: English. BoxGuard: U.BoxGiveUp.
- 47* A Saved font object: back only by U.SetFontObject (U.SafeFontObject); edit box's record loops.
- 51+ A Mark our file lacks (· • ×): U.Glue swaps it where drawn, exact text back on off; we join with « — ». Check: boxes.lua.
- 54+ P Family's Cyrillic member draws our file: U.Glue.Watch even if "already Cyrillic"; new rows: same frame.
- 70 P Others' frames: game family + Cyrillic = our file (U.Glue); core guards frames, tip (Glue.Once).
- 75 P Boxes: judge each char in drawn file (U.BoxChars). Oracle blames setter; new_module.py seeds risks; missed.py first.
- 76 A Char our file lacks: look-alike, other font, else drop a mark; letter kept (U.CharFix).

## Hooks and game-wide state
- 12*+ A Hook on all chat, tips, frames: cheap test first. Per-frame: keep last English, Ukrainian.
- 53+ A Refilled tooltip: keep answers by text (U.TextMemo) or EXEMPT why.
- 16 A Never CreateFrame an EditBox, variable kind, or shown throwaway: U.WidgetMethods(kind).
- 19*+ A Hooks under U.Safe (5 errors: off); game-wide state only by core helpers. English-back hook, after off: pcall, U.ReportError, U.Fault, ns.On().
- 21 A New module: chaos_mods.py recipe, same commit; odd values, off/on x100, combat, own errors. No geterrorhandler().
- 22+ A No two `.-`/`.*` over line: find(s, mark, 1, true). "Wait": cheap, uncached. Clock.py time limits. Reader: step budget.
- 23*+ P Off: English back only while ours. Drawn text keeps its key (keys may share Ukrainian).
- 26* P Addon's SetText may draw, then throw: read back, U.Fault each; setter fails: English to its string.
- 28* P Other UA addon hooks text: held, addon's last English, whole, in their call. UADD off: leave their line.
- 35*+ A Chat U.ChatHook, print U.PrintHook, frames U.OnNewFrame/OnNewFontString. U.Plain first; U.GameMade: leave. No combat scan; hash gate; off in instances.
- 36 P Redraw, walk, popups: never in combat; core Tell or U.AfterCombat, once, last state.
- 37+ P Install only if ns.On(); test: off restores its function.
- 39+ P Box/dead-key guards: always, on or off; error: addon's output. Beware code taking Cyrillic first byte.
- 48+ P Hidden pages fill 4000-frame walk: skip, walk OnShow.
- 49+ P Library-lent frame (LibQTip): no HookScript; hook library call, look next frame. Post-hooks: U.SafeCall.
- 57 P Secure child protects window (2nd return false): walk it; skip by U.WalkFrames.Protected.
- 59 P ScrollBox row method in closure: hook before first show; missed rows: GetElementData; swap in pcall.
- 61 P List with nil holes: no `#`, keep count.
- 66 P Leatrix "F"+16 root: only if its files made it (U.OnNewFrame at load) or by title; never sibling's.
- 67 P Hold/on-off redraw: words; refresh shown tabs.
- 71 P Page built while held: on release fix frames, items (tips), read font back; format keys stay.
- 72 P ModifyMenu in client order: post-hook Menu.PopulateDescription by root tag; one initializer a row; stop at divider.
- 73+ P Others' frames: pcall each, skip throwers; count before list; no nested step.
- 77 P One core hook (U.Hooks): Glue+CharFix on SetText, ours on SetFont; tips U.TipFix, menus U.MenuRow.

## Finding and matching texts
- 1*+ P List all English shown: scan_addon.py. Never write global; swap only English on its frames. Popups: U.Popups.Register, SushiPopups.
- 6*+ P Glued line: ask each part; one unknown = whole English. Flow per template, real glued line. New joiner: tip gate too. Never ship "•".
- 7*+ P Free slot: one name; never colour code, number, clock or glue-only template. New joiner: SEPS, wider first. Whole-line module: glue=True.
- 13*+ P Player's text stays as typed (lists, labels); know by source, not words.
- 14*+ P Word addon saves or compares: English (STAY). Saved and shown: wrap saving call for English.
- 15*+ P Words set once: redo on on/off/hold/rebuild. Slot with English: line English unless ours. Game global word: only while Cyrillic. Updates: new `..` near L.
- 27*+ P Our word glued in line that may stay English: its English back first, off and held too.
- 30 P Settings sub-pages: by parent links, not name; rename only while ours/English.
- 31*+ P Cell of our word + name, note, money, age: reader per kind swaps only ours; one missing = whole English.
- 34*+ P Map/quest API English = game name: U.Place/U.UALL.Quest, only waypoint/map chain, tracked quest. Never keep "wait".
- 50+ P One data in forms: reader, flow each. Game name in sentence: n slot, sources' case. Wrapping box: measure all.
- 52 P Slot with name of addon's own set (spec, scale): not free; sources' word, else English.
- 55 P Word in another sense, right one later: SENSE + glossary word. "<set> (<spec>)": both or English.
- 56 P Item name alone in row: by row data, Item route; collect drawn; gate lets new shapes in.
- 78 P Our slot: Cyrillic only whole (our L/Lf output). News file's every-time popup: its block only.

## Words and game names
- 3 N Each UALLF version: read Settings.lua, *Hooks.lua; skip its parts, use its words; note it.
- 4 A Word decided against: BANNED (test_banned_words.py), right word in glossary, one commit.
- 8 P Owner's word: glossary (owner, date), ban old, same turn.
- 9*+ P Never write game name: runtime ClassicUA, UALLF, else rephrase/English. SHOWS: game_names_src.py. Other sense: NO_WORD, SENSE (55).
- 17+ A Glossary profession, rank, trainer, weapon: UALLF's exact word, else its pattern; ban old.
- 20+ A Game names only via U.UALL routes; stubs patch it; module in SHOWS (test_uall_routes).
- 25* A ClassicUA first, then UALLF. Never ask text with [ ( | line break or edge spaces. Both in every TOC's OptionalDeps.
- 40*+ A Name cache: sign by ProviderSig(), sources per kind; never save partial/unsaved; wait for ClassicUA. Objectives: U.UALL.Item, else as is.
- 62 A Glued words: BANNED regex.
- 79 A One glossary, all modules; else word_allow.py SENSE/FORM/NAME/SHORT+why.
- 43* P No What's New/News/changelog: no hook, skip in extractors. Ours: open button, 1-line notice (news_texts KEEP).

## Generator, checks, records
- 10 A Checks read untracked files too; local-only: ignore.
- 11 A Each addon_versions.json record: version (VERSION_FROM). Owner's steps: only what real client shows.
- 29 A New Lua file: in TOC, same change (path-reading test).
- 41+ A Faster check: same checks and order; dead job = FAIL + repro; keep old code to compare.
- 42*+ P --update-versions never hides new texts (--module: only English-on-purpose). Extractor: each place shown, keys as shown (\n, \\).
- 58 A Tools read addons via addons_path.py (pin, pin_addons.py), never live; game newer: drift note.
- 60+ P Update fails flow: new lines from pinned code, never memory; shown/hidden vs UADD off.
- 63+ A Missing addon: named skip; or FAIL. Ignore pin/main input. Cheap --prove: test_prove. Read all spec forms.
- 64 A Hooked names in pin (drift_hooks.py), or ALLOW+why.
- 65 A Land only by tools/land.py.
- 68 A Installed UADD's facts (version, guardLast): live folder, not pin.
- 69 A Tool refuses unused input (run.py: --fresh only); short keys unique (modules.py ALIAS).
- 74 P Client probe: read at our load, before addons' login; mark it; unmarked mismatch: named skip.

## New addon and release
- Before a new addon*: that list first.
- 24 A Module by TOC Title in README, TOC Notes, curseforge-description.md + Thanks; no "coming next". Release: paste, stamp page.
