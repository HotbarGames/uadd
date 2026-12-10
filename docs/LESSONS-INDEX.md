# Lessons index

Lesson 18 in full: `awk '/^## /{p=/^## 18\./}p' docs/LESSONS*.md`; +: `grep -nA14 'Lesson 18 again' docs/LESSONS*.md`. "Before a new addon": LESSONS.md.

**Must read.** Module Lua: its groups' lessons in full, again after compaction. Harness/flows: 2 18 21 32 45. Words: 4 5 7 9. Else: group's * +.
A: checked in all modules; P: some/once; N: none. EN/UA: English/Ukrainian.

## Fonts and drawing
- 2*+ P Read font back from text, not SetFont's return. Cover later windows, nameless pages, L. copies.
- 5+ P Button, column, shared row: ≤ EN length; shorten words, not font/scale. Measure.
- 18*+ A Old font back only by U.SaveFont/FontBack (object); by path: only hand-set U.CyrOnOwn label, no tip line.
- 32*+ A Our label: our font over SetFont(Object); button U.ButtonCyr; no save while ours. Held U.FontsKept (+tips), off U.FontsForced, on U.FontOursOn.
- 33* P Game menu checkbox/dropdown: our initializer sets button.fontString. Test what's drawn.
- 38*+ P Menu row (MenuUtil): SetFont/CreateFontString throws. U.Locked, U.CyrOnLocked, read back; else its object, EN.
- 44* P Hand-set font label: our font object, else U.CyrOnOwn (its size); read back. Edit box: hint only. Keep "- Name" lines.
- 45*+ A Cyrillic: Cyrillic font. Back: EN, then old font (U.CyrFix/CyrUnfix), addon's setter. Checks see flows; stand-ins: real fonts.
- 46*+ A Button state fonts (hover/press/grey): Cyrillic in all (U.ButtonCyr/ButtonBack) or none; protected: EN. BoxGuard: U.BoxGiveUp.
- 47* A Saved font object: back only by U.SetFontObject (U.SafeFontObject); edit box record loops.
- 51+ A Mark our file lacks (· • ×): U.Glue swaps it, off: exact text back; our joiner « — ». Check: boxes.lua.
- 54+ P Family's Cyrillic member draws our file: U.Glue.Watch even if "already Cyrillic"; new rows: same frame.
- 70 P Others' frames: game family + Cyrillic = our file (U.Glue); core guards frames, tip (Glue.Once).
- 75 P Boxes: each char in drawn file (U.BoxChars). Oracle blames setter; new_module.py seeds risks; missed.py 1st.
- 76 A Char our file lacks: look-alike, other font, else drop a mark; letter kept (U.CharFix).

## Hooks and game-wide state
- 12*+ A Hook on all chat, tips, frames: cheap test 1st. Per frame: last EN, UA.
- 53+ A Refilled tip: answers by text (U.TextMemo) or EXEMPT why.
- 16 A No CreateFrame of EditBox, variable kind, shown throwaway: U.WidgetMethods(kind).
- 19*+ A Hooks in U.Safe (5 errors: off); game-wide state: core helpers. EN-back hook after off: pcall, U.ReportError, U.Fault, ns.On().
- 21 A New module: chaos_mods.py recipe in its commit: odd values, off/on x100, combat, own errors. No geterrorhandler().
- 22+ A No two `.-`/`.*` over line: find(s, mark, 1, true). "Wait": cheap, uncached. Clock.py limits. Reader: step budget.
- 23*+ P Off: EN back only while ours. Drawn text keeps its key (keys may share UA): by its drawn object (row arg1/arg2).
- 26* P Addon's SetText may draw, then throw: read back, U.Fault each; setter fails: EN to its string.
- 28* P Other UA addon hooks text: held, its last EN, whole, in their call. UADD off: leave their line.
- 35*+ A Chat U.ChatHook, print U.PrintHook, frames U.OnNewFrame/OnNewFontString; U.Plain 1st; U.GameMade left. No combat scan; hash gate; off in instances.
- 36 P Redraw, walk, popups: not in combat; core Tell/U.AfterCombat, once, last state.
- 37+ P Install only if ns.On(); test: off restores its function.
- 39+ P Box/dead-key guards: always, on or off; error: addon's output. Mind code taking Cyrillic 1st byte.
- 48+ P Hidden pages fill 4000-frame walk: skip, walk OnShow.
- 49+ P Library-lent frame (LibQTip): no HookScript; hook library call, look next frame. Post-hooks: U.SafeCall.
- 57 P Secure child protects window (2nd return false): walk it; skip: U.WalkFrames.Protected.
- 59 P ScrollBox row method in closure: hook before 1st show; missed rows: GetElementData; swap in pcall.
- 61 P List with nil holes: no #, keep count.
- 66 P Leatrix "F"+16 root: only if its files made it (U.OnNewFrame at load) or by title.
- 67 P Hold/on-off redraw: words; refresh shown tabs.
- 71 P Page built while held: on release fix frames, items (tips), read font back; format keys stay.
- 72 P ModifyMenu in client order: post-hook Menu.PopulateDescription by root tag; 1 initializer a row; stop at divider.
- 73+ P Others' frames: pcall each, skip throwers; count before list; no nested step.
- 77 P One core hook (U.Hooks): Glue+CharFix on SetText, ours on SetFont; tips U.TipFix, menus U.MenuRow.
- 83 P Addon's own font file after our text: module SetFont post-hook redoes ours; later windows are roots.
- 84+ A Busy path: cost/s, all hooks, Show/SetFont; load_bench. Walk: sliced.

## Finding and matching texts
- 1*+ P List all EN shown: scan_addon.py. No global writes; swap only EN on its frames. Popups: U.Popups.Register, SushiPopups.
- 6*+ P Glued line: ask each part; one unknown = whole EN. Flow per template, real line. New joiner: tip gate too. No "•" shipped. Part: STAY twin not counted; filled v template.
- 7*+ P Free slot: one name; no colour code, number, clock, glue-only template. New joiner: SEPS, wider 1st. Whole-line module: glue=True.
- 13*+ P Player's text stays as typed (lists, labels); know it by source, not words.
- 14*+ P Word addon saves/compares: EN (STAY). Saved and shown: wrap saving call for EN.
- 15*+ P Set once: redo on on/off/hold/rebuild. EN slot: line EN unless ours. Game global word: only while Cyrillic. Updates: new `..` near L.
- 27*+ P Our word glued in line that may stay EN: its EN back 1st, off and held too.
- 30 P Settings sub-pages: by parent links, not name; rename only while ours/EN.
- 31*+ P Cell of our word + name, note, money, age: reader per kind swaps only ours; one missing = whole EN.
- 34*+ P Map/quest API EN = game name: U.Place/U.UALL.Quest, only waypoint/map chain, tracked quest. Never keep "wait".
- 50+ P One data in forms: reader, flow each. Game name in sentence: n slot, sources' case. Wrapping box: measure all.
- 52 P Slot with name of addon's own set (spec, scale): not free; sources' word, else EN.
- 55 P Word in another sense, right one later: SENSE + glossary word. "<set> (<spec>)": both or EN.
- 56+ P Item name alone in row: by row data, Item route; collect drawn; gate lets new shapes in.
- 78 P Our slot: Cyrillic only whole (our L/Lf output). News file's every-time popup: its block only.

## Words and game names
- 3 N Each UALLF version: read Settings.lua, *Hooks.lua; skip its parts, use its words; note it.
- 4 A Word decided against: BANNED (test_banned_words.py), right word in glossary.
- 8 P Owner's word: glossary (owner, date), ban old, same turn.
- 9*+ P Never write game name: runtime ClassicUA, UALLF, else rephrase/EN. SHOWS: game_names_src.py. Other sense: NO_WORD, SENSE (55).
- 17+ A Glossary profession, rank, trainer, weapon: UALLF's exact word, else its pattern; ban old.
- 20+ A Game names only via U.UALL routes; stubs patch it; module in SHOWS (test_uall_routes).
- 25* A ClassicUA, then UALLF. Never ask text with [ ( | line break or edge spaces. Both in each TOC's OptionalDeps.
- 40*+ A Name cache: ProviderSig() sign, sources per kind; no partial save; wait for ClassicUA. Objectives: U.UALL.Item, else as is.
- 62 A Glued words: BANNED regex.
- 79 A One glossary, all modules; else word_allow.py SENSE/FORM/NAME/SHORT+why.
- 43* P No What's New/News/changelog: no hook, skip in extractors. Ours: button, 1-line notice (news_texts KEEP).

## Generator, checks, records
- 10 A Checks read untracked files too; local-only: ignore.
- 11 A addon_versions.json: each record a version (VERSION_FROM); owner checks only what client shows.
- 29 A New Lua file: in TOC, same change (path-reading test).
- 41+ A Faster check: same checks, order; dead job = FAIL + repro; old code to compare.
- 42*+ P --update-versions hides no new text (--module: only EN-on-purpose). Extractor: every place shown; keys as shown (\n, \\).
- 58 A Tools read addons via addons_path.py (pin_addons.py pin), never live; game newer: drift note.
- 60+ P Update fails flow: new lines from pinned code, not memory; shown/hidden vs UADD off.
- 63+ A Missing addon: named skip or FAIL. Ignore pin/main input. Cheap --prove: test_prove. Read all spec forms.
- 64 A Hooked names in pin (drift_hooks.py), or ALLOW+why.
- 65 A Land only by tools/land.py.
- 68 A Installed UADD's facts (version, guardLast): live folder, not pin.
- 69 A Tool refuses unused input (run.py: --fresh only); short keys unique (ALIAS).
- 74 P Client probe: read at load, before addons' login; mark it; unmarked mismatch: named skip.
- 80 A Drafts lose edge spaces: [KEY] exact, then edge-space twin; ends from EN.
- 81 A Globbed addon folders: in pin_addons SUITES.
- 82 P Addon fill call (`{1} min`): extractor reads through; harness runs it pinned.

## New addon and release
- Before a new addon*: that list first.
- 24 A TOC Title in README, TOC Notes, curseforge-description.md + Thanks; no "coming next". Release: paste, stamp page.
