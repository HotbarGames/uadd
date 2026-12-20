# Lessons index
docs/LESSONS*.md, lesson 18: `awk '/^## /{p=/^## 18\./}p'`; +: `grep -nA14 'Lesson 18 again'`
Module Lua: read its groups' lessons in full, again after compaction; flows 2 18 21 32 45; words 4 5 7 9; else group's * +.
A: all modules; P: some/once. EN/UA/Cyr: English/Ukrainian/Cyrillic

## Fonts, drawing
- 2*+ P Read font back, not SetFont's return. Cover later windows, nameless pages, L copies
- 5+ P Button, column, shared row: ≤ EN length; shorter words, not font/scale
- 18*+ A Old font back only by U.SaveFont/FontBack (object); by path: U.CyrOnOwn label only
- 32*+ A Our label: ours over SetFont(Object); no save while ours. Held/off/on: U.FontsKept/-Forced/FontOursOn
- 33* P Game menu checkbox/dropdown: our initializer sets button.fontString
- 38*+ P MenuUtil row: SetFont/CreateFontString throw. U.Locked/CyrOnLocked, read back; else its object/EN
- 44* P Hand-set font: our object, else U.CyrOnOwn (its size), read back. Edit box: hint only. Keep "- Name" lines
- 45*+ A Cyr: Cyr font. Back: EN, then old font (U.CyrFix/CyrUnfix), addon's setter. Our-file label: its object's
- 46*+ A Button states: all Cyr (U.ButtonCyr/ButtonBack) or none; protected: EN. BoxGuard: U.BoxGiveUp
- 47* A Saved font object: back only by U.SetFontObject (SafeFontObject); edit box: record loops
- 51+ A Mark our file lacks (· • ×): U.Glue swaps it, off: exact text back; our joiner « — »; boxes.lua
- 54+ P Family's Cyr member draws our file: U.Glue.Watch, Cyr or not; new rows: same frame
- 70 P Others' frames: game family+Cyr=our file (U.Glue); core guards frames, tip
- 75+ P Boxes: each char in drawn file (U.BoxChars). new_module.py seeds risks
- 76 A Char our file lacks: look-alike, other font, else drop mark; keep letter (U.CharFix)
- 95 P Addon's hand-set font file after update: hook redraw, Fix lines
- 96 A Box check: glyphs/CharFix text, not shape; flow: boxes.segment
- 106 P Icon at EN width: re-place at SetText/-Font

## Hooks, game-wide state
- 12*+ A Hook on all chat/tips/frames: cheap test 1st. Per frame: last EN, UA
- 53+ A Refilled tip: answers by text (U.TextMemo) or EXEMPT+why
- 16 A No CreateFrame of EditBox, variable kind, shown throwaway: U.WidgetMethods
- 19*+ A Hooks in U.Safe (5 errors: off); shared state: core. EN-back after off: pcall, U.ReportError/Fault, ns.On
- 21 A New module: chaos_mods.py recipe, same commit: odd values, off/on x100, combat, errors. No geterrorhandler
- 22+ A No 2 `.-`/`.*` over line: plain find. "Wait": cheap, uncached. Clock.py limits; reader: step budget
- 23*+ P Off: EN back only while ours. Drawn text's key (shared UA): its object (arg1/arg2)
- 26* P Addon's SetText may draw then throw: read back, U.Fault each; setter fails: EN to string
- 28* P Other UA addon hooks text: held, its last EN, whole, in their call; off: leave
- 35*+ A U.ChatHook/PrintHook/OnNewFrame/-FontString; U.Plain 1st; U.GameMade left. No combat scan; hash gate; instance off
- 36+ P Redraw, walk, popups: no combat; core Tell/U.AfterCombat, once, last state
- 37+ P Install only if ns.On; test: off restores function
- 39+ P Box/dead-key guards: always (on/off); error: addon's output. Code taking Cyr 1st byte
- 48+ P Hidden pages fill 4000-frame walk: OnShow only
- 49+ P Lent frame (LibQTip): no HookScript; hook lib call, next frame. Post-hook: U.SafeCall
- 57 P Secure child protects window (2nd return false): walk, skip U.WalkFrames.Protected
- 59 P ScrollBox row fn in closure: hook before 1st show; missed rows: GetElementData
- 61 P Nil-holed list: no #, keep count
- 66 P Leatrix "F"+16 root: only if made by its files or title
- 67+ P Hold/on-off redraw: words; refresh shown tabs
- 71 P Page built while held: release: fix frames, tip items, font back; format keys stay
- 72 P ModifyMenu, client order: post-hook Menu.PopulateDescription by root tag; 1 initializer/row
- 73+ P Others' frames: pcall each, skip throwers; count 1st; no nested step
- 77 P 1 core hook (U.Hooks): Glue+CharFix on SetText, ours on SetFont; tips U.TipFix, menus U.MenuRow
- 83 P Addon's font file after our text: SetFont post-hook redoes ours; later windows: roots
- 84+ A Busy path: cost/s, all hooks, Show/SetFont; load_bench per subject. Walk: sliced
- 85 P Wrap over ours left at off: on takes no new orig; re-entry: orig once
- 88 P Tip filled on enter: note answers; EN back on shown lines at hold/off
- 89 A Walkers: 1 new-frame fan (FanJoin)
- 90 P Key-up: cache picks+inputs; off forgets
- 91 P Budget walk: check per text/part; resume
- 94 P Walk to deepest page; read mainline files
- 93 P Tips: U.TipStack, st.Turn; no own debugstack
- 98+ A Secret value: U.Yes/Secret 1st
- 102 P Own menu frames: SetText post-hook pre-measure; lib extractor

## Finding texts
- 1*+ P List shown EN: scan_addon.py. No global writes; swap only EN on its frames. U.Popups
- 6*+ P Glued line: each part; 1 unknown=all EN. New joiner: tip gate too. No "•". Part: STAY twin uncounted; filled v template
- 7*+ P Free slot: 1 name; no colour/number/clock/glue-only template. New joiner: SEPS, wider 1st. Whole-line: glue=True
- 13*+ P Player's text as typed (lists, labels); known by source, not words
- 14*+ P Word addon saves/compares: EN (STAY). Saved+shown: wrap saver for EN
- 15*+ P Set once: redo on/off/hold/rebuild. EN slot: line EN unless ours. Game global: while Cyr. Updates: new `..` near L
- 27*+ P Our word glued in maybe-EN line: its EN back 1st, off, held too
- 30 P Settings sub-pages by parent links, not name; rename while ours/EN
- 31*+ P Cell of our word+name/note/money/age: reader per kind swaps ours only; 1 missing=all EN
- 34*+ P Map/quest API EN game name: U.Place/UALL.Quest/.Objective, map chain, tracked quest only. No kept "wait"
- 50+ P 1 data in forms: reader, flow each. Game name in sentence: n slot, sources' case. Wrap box: measure all
- 52 P Slot naming addon's own set (spec, scale): not free; sources' word/EN
- 55 P Word in another sense, right one later: SENSE+glossary word. "<set> (<spec>)": both or EN
- 56+ P Lone item name in row: row data, Item route; collect drawn; gate lets new shapes in
- 78 P Our slot: Cyr only whole (our L/Lf output). News file's every-time popup: its block only

## Words, game names
- 3+ P New UALLF: read Settings.lua, *Hooks.lua; skip its parts, use its words, note
- 4 A Word decided against: BANNED, right one in glossary
- 8 P Owner's word: glossary (owner, date), ban old, same turn
- 9*+ P No own game name: runtime ClassicUA/UALLF, else rephrase/EN. SHOWS: game_names_src.py. Other sense: NO_WORD, SENSE
- 17+ A Profession, rank, trainer, weapon: UALLF's exact word, else its pattern; ban old
- 20+ A Game names only via U.UALL routes; stubs patch it; in SHOWS
- 25*+ A ClassicUA, then UALLF. Never ask [ ( | \n, edge spaces. Both: TOCs' OptionalDeps. Game frame: names by source
- 103+ A ClassicUA_API 1st, probe 2nd
- 40*+ A Name cache: ProviderSig, per-kind sources; no partial save; wait ClassicUA. Objective: UALL.Objective/Item or EN
- 62 A Glued words: BANNED regex
- 79 A 1 glossary, all modules; else word_allow.py SENSE/FORM/NAME/SHORT+why
- 100 A Unclear word: everyday words; ban old
- 43* P No What's New/News/changelog: no hook, extractors skip. Ours: button, 1-line notice

## Checks, records
- 10 A Checks read untracked files; local-only: ignored
- 11 A addon_versions.json: record=version (VERSION_FROM); owner checks client view only
- 29 A New Lua file in TOC, same change (path test)
- 41+ A Faster check: same checks+order; dead job=FAIL+repro; old code compared
- 42*+ P --update-versions hides no new text (--module: EN on purpose). Extractor: each place shown; keys as shown (\n, \\)
- 58 A Addons read via addons_path.py (pin), not live; game newer: drift note
- 60+ P Update fails flow: new lines from pinned code; shown/hidden vs UADD off
- 63+ A Missing addon: named skip/FAIL. Ignore pin/main input. Cheap --prove: test_prove. All spec forms
- 64 A Hooked names in pin (drift_hooks.py), or ALLOW+why
- 65 A Only tools/land.py lands: splits, no hand strip
- 68 A Installed facts (version, guardLast): live folder, not pin
- 69 A Tool refuses unused input (run.py --fresh only); short keys unique (ALIAS)
- 74+ P Client probe: at load, before addons' login, marked; unmarked mismatch: named skip
- 80 A Drafts lose edge spaces: [KEY] exact, then edge-space twin; ends from EN
- 81 A Globbed addon folders in pin_addons SUITES
- 82 P Addon fill call (`{1} min`): extractor reads through; harness runs pinned
- 86 A Profiler peak outlives /reload, bills hooks to frame owner: own timers
- 87 P Bench: one-time jobs end 1st; C calls by our line. Kept "no": cheap exit
- 92 A Twin hash: HashTwins.lua, U.HashAlt
- 97 P Row left EN: why by hash
- 104+ A Drawn text (/uadd audit, tips), full addon list (coverage_list), not stand-in

## New addon, release
- Before a new addon* (LESSONS.md): that list first
- 101+ P Addon's language picker: ours in it, lazy
- 24 A TOC Title in README, TOC Notes, CF text+Thanks; no "coming next". Release: paste, stamp
