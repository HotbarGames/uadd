# Lessons index

Only this index autoloads. Full lessons: 1-11 and "Before a new addon" in
`docs/LESSONS.md`; 12-27, 28-39, 40-47, 48, 49-57, 58-64: `LESSONS2.md` to `LESSONS7.md`.
Read lesson 18: `awk '/^## /{p=/^## 18\./}p' docs/LESSONS*.md`. A `+`: more cases later:
`grep -n -A14 'Lesson 18 again' docs/LESSONS*.md`.

**Must read.** Before writing/reviewing module Lua (`UADD/`, `UADD_*/`): all seven files in full (again
after compaction). Harness and flows: 2, 18, 21, 32, 45. Words: 4, 5, 7, 9. Else: its group's `*` and `+`.
A: checked in all modules. P: in some, or once yours is registered. N: none.

New problem kind: lesson (newest file with room), check, line here; in the fix's commit.

## Fonts and drawing
- 2*+ P Read font back from the text, not SetFont's return. Cover later windows (scan on first open), nameless option pages, tables copying `L.`.
- 5+ P Button, column, shared row: no longer than English; shorten words, not font or scale. Measure.
- 18*+ A Old font back only by U.SaveFont/U.FontBack (the object); by path only for a label U.CyrOnOwn set by hand, never a game tooltip line.
- 32*+ A Ours on an addon's label: UADD's font, kept over SetFont(Object); button: U.ButtonCyr (46). Save no font while ours is on. Held: U.FontsKept; off: U.FontsForced. Ours on: by file drawn (U.FontOursOn).
- 33* P Game menu checkbox, dropdown: add our initializer setting button.fontString. Test what's drawn.
- 38*+ P Game menu row (MenuUtil): SetFont/CreateFontString on it throws. U.Locked, U.CyrOnLocked, read back; else its object and English.
- 44* P Label whose font the addon set by hand: our font object first, else U.CyrOnOwn (its own size), read back. Text box: its hint only, never typed text. Line "- Name": keep.
- 45*+ A Cyrillic: always a Cyrillic font. Back: English first, then old font (U.CyrFix/CyrUnfix), by the addon's setter. Check sees only what flows show.
- 46*+ A Button state fonts (hover, press, grey): Cyrillic in every state (U.ButtonCyr/ButtonBack), whole or none; protected ones English. BoxGuard: U.BoxGiveUp.
- 47* A Saved font object: back only by U.SetFontObject (U.SafeFontObject); an edit box's record loops.
- 51+ A Mark our file lacks (· • ×) on a line in our font: U.Glue swaps it where drawn, exact text back on off; ours joins with « — ». boxes.lua checks font_chars.py.
- 54+ P Our file drawn by anyone (a family's Cyrillic member): still U.Glue.Watch; "already Cyrillic" is no exit.

## Hooks and game-wide state
- 12*+ A Hook on all chat, tooltips, frames: cheapest test first. Each-frame hook: keep last English, Ukrainian.
- 53+ A Refilled tooltip: keep answers by text (U.TextMemo) or EXEMPT why.
- 16 A Never CreateFrame an EditBox, a kind from a variable, or a shown throwaway: UADD.WidgetMethods(kind).
- 19*+ A Hooks under U.Safe (5 errors: off); game-wide state only by core helpers. Hook giving English back or run after off-for-errors: pcall + U.ReportError + U.Fault + ns.On().
- 21 A New module: chaos_mods.py recipe in its commit; survives odd values, off/on x100, combat, own errors. Never call geterrorhandler().
- 22+ A No pattern with two `.-`/`.*` over a line: find(s, mark, 1, true). A path that may answer "wait" is cheap uncached. Time limits by clock.py.
- 23*+ P Off: English back only while text is ours. Text drawn once keeps its key: two keys may share a Ukrainian.
- 26* P Addon's SetText may draw, then throw: read back, U.Fault each error; setter fails: English to the font string.
- 28* P Another UA addon hooks the same text: held, the addon's last English, whole, in their call. UADD off: leave their line.
- 35* A Chat U.ChatHook, print U.PrintHook, frames U.OnNewFrame/OnNewFontString. U.Plain before a string op; U.GameMade: leave. No scan in combat. Gate by line hash. Wraps off in instances.
- 36 P Redraw, walk, popup work: never in combat; core Tell or U.AfterCombat, once, last state.
- 37+ P Install/undo code: install only if ns.On(). Test: off gives back the addon's own function.
- 39+ P Box/dead-key guards: always, on or off; an error: the addon's own output. Beware code taking a Cyrillic name's first byte.
- 48+ P Hidden pages fill the 4000-frame walk: skip, walk on OnShow.
- 49+ P Frame a library lends (LibQTip): never HookScript; hook the library call, look next frame. Post-hooks in U.SafeCall.
- 57 P Secure child protects its window (2nd return false): walk it; skip by U.WalkFrames.Protected.
- 59 P ScrollBox row method taken in a closure: hook it before first show; missed rows by GetElementData; swap under pcall.
- 61 P List with nil holes (eaten from front): never `#`, keep a count.

## Finding and matching texts
- 1*+ P List every English shown: code-built, game globals, API texts; from scan_addon.py. Never write a global; swap only English, on the addon's frames. Popups: U.Popups.Register; Sushi's: SushiPopups.
- 6*+ P Glued line is all ours: split, ask each name; one unknown = whole English. Each template: a flow with a real glued line. Never ship "•".
- 7*+ P A free slot holds one name; never a colour code, number, clock or glue-only template. New joiner: SEPS, wider first. Whole-line module: glue=True in halves_mods.
- 13*+ P Player's own text stays as typed, in lists, labels too; know it by source, not words.
- 14*+ P Word the addon saves or compares stays English (STAY). Saved and shown: wrap the saving call for English.
- 15*+ P Words set once: switch on on/off/hold, or rebuild. Slot the addon fills with its English: whole line English unless ours. Our word via a game global: only while Cyrillic. After updates seek new `..` around L.
- 27*+ P Our word glued into a line that may stay English: its English back first, off and held too.
- 30 P Settings sub-pages: by subcategories/parentCategory links, not name; rename only while ours or its English.
- 31* P Cell of our word + player name, note, money, age: a reader per cell kind swaps only ours; one missing = whole English.
- 34*+ P Map/quest API English is a game name: U.Place/UADD.UALL.Quest, only if equal to the waypoint/map chain or tracked quest. Never keep "wait".
- 50 P One data in forms: a reader, a flow per form. Game name in a sentence: n slot, in the sources' case too. Wrapping box: measure whole line.
- 52 P Slot with a name of the addon's own set (spec, scale): not free; sources' word, else whole English.
- 55 P Word in another sense, right one later: SENSE + glossary word. "<set> (<spec>)": both or English.
- 56 P Item name alone in a row: read by row data, Item route; collect what pages draw; gate lets new shapes in.

## Words and game names
- 3 N Each version read UALLF's Settings.lua, *Hooks.lua: leave its parts out, use its words. Grep UALLF, ClassicUA before naming; note versions.
- 4 A Word decided against: BANNED in test_banned_words.py, right word in glossary, same commit.
- 8 P Owner's word: same turn glossary (owner, date), GLOSSARY.md row if needed, ban the old.
- 9*+ P Never write a game name (item, spell, NPC, zone, quest, event) or leave it Latin: ClassicUA's, then UALLF's, else say it without or whole English. game_names_src.py checks 7 modules: add yours or read each capital. Word in another sense: NO_WORD, SENSE (55).
- 17+ A Glossary profession, rank, trainer, weapon: UALLF's exact word, else its pattern; ban the old.
- 20 A Game names only through UADD.UALL routes; stubs patch UADD.UALL; module in SHOWS (test_uall_routes).
- 25* A ClassicUA first, then UALLF. Never ask text with [ ( | a line break or edge spaces. Both in every TOC's OptionalDeps.
- 40*+ A Saved name cache: sign by ProviderSig(), mark each kind's sources; never save partial or unsaved; ask nothing till ClassicUA settles. Objectives: UADD.UALL.Item, else as is.
- 62 A Glued words: regex in BANNED.
- 43* P Never translate What's New, News, changelog windows: no hook, skip in extractors. Ours: its open button, a one-line notice (KEEP in news_texts.py).

## Generator, checks, records
- 10 A Checks read untracked files too; local-only: ignore.
- 11 A Each addon_versions.json record: a version (VERSION_FROM). Owner's steps: only what the real client shows.
- 29 A New Lua file: in the TOC, same change (path-reading test).
- 41+ A Faster check: same checks and order; dead job = FAIL + repro; keep old code to compare.
- 42*+ P --update-versions never hides new texts (--module: only texts English on purpose). Extractor: each place shown, keys as shown (\n, \\).
- 58 A Tools read addons only via addons_path.py (pin, pin_addons.py), never live; game newer: drift note.
- 60 P Update fails a flow: new lines from pinned code, never memory; shown/hidden vs UADD off.
- 63 A Only a missing addon skips, named; else FAIL. Ignored input: pin/main checkout. Cheap --prove: test_prove.
- 64 A Hooked names in pin (drift_hooks.py), or ALLOW+why.

## New addon and release
- Before a new addon*: do that list first.
- 24 A Module by TOC Title in README, core TOC Notes, curseforge-description.md + Thanks; no "coming next". Release: paste, stamp the changed page.
