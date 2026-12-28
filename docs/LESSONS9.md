# Lessons, part 9

Lessons 73-77 (new lessons go here now: `LESSONS8.md` is full), then later cases of older lessons.

## 73. One odd frame turned the name net off (core name net, 2026-12-03)

With `/uadd missed on`, the owner put a Dungeon Journal quest on the World Map with its map button and clicked the
pin: chat showed "UADD NameNet: stack overflow" with no file or line, and the net was off for the session. A bare
"stack overflow" comes from a client (C) call: a method another addon hooked that calls itself or leads back into
our timer's step, or one call returning too many values (`{ f:GetChildren() }` past about 8000). The net walked all
shown frames and tooltips in one pcall, so the first such call ended the walk, turned the whole net off and said so
in chat, though only one frame was odd. The tests fed only well-made frames.
Rule: a walk over other addons' frames calls each frame, each region, a tooltip's head and each tooltip line in its
own pcall; one that throws is skipped for the session (a weak set) and the walk goes on, silent. Read the count
(GetNumChildren, GetNumRegions) before the list and never list past a cap. A timer step never runs inside another (a
busy flag): a hooked method may lead back to it. Only the net's own error, or too many odd objects, stops it,
reported once; texts stay English (lessons 19, 39).
Fix: `UADD/NameNet.lua` List/ListOf (MAX_KIDS), Skip and `odd` (MAX_ODD), the pcalls in Visit, Tip (TipHead, each
line) and Work, `busy` in Step; PathOf in `UADD/NameNetText.lua` (now also holds the text memo and N.Look). Check: `python3 -m unittest tools.test_name_net`: test_odd_frames (in the
real Lua VM of `tools/name_net_world.py`, which throws "stack overflow" past 8000 values as the client does: a frame
of 8000 children, a GetRegions that throws, texts whose GetText or IsShown throw, a tooltip whose GetOwner throws, a
table whose every key throws) and test_reentry (150 rows whose GetText calls the timer's step); test_mutants_odd cuts
the cap, the list, region, frame and tooltip pcalls and the busy flag, and each cut fails. The net of f44e475 fails
both checks with the owner's message.

## 74. The font probe told of another addon, not of the client (core probe, 2026-12-04)

The probe of 2026-12-04 (build 16001) said GameTooltipText's GetFont names FRIZQT___CYR.TTF, not the Latin
FRIZQT__.TTF, and `tools.test_client_facts` failed: "fix the harness model". The client had not changed. EllesmereUI,
in its PLAYER_LOGIN handler, sets its chosen file on the game's font families, the tooltip's one too (its font
failsafe, with its tooltip skin on); on that client the file was the Cyrillic one, so the family's own font became
it. UADD/Probe.lua read the object 5 s after login, after that change, and saved it as the client's fact. Had the
harness been "fixed" to match, it would model one player's UI addon as the game. Rule: a probe of the client's own
state reads it before any addon's login code (at our file load; a change made at an addon's own file load still
shows, and fails loudly) and marks such a probe; what it sees later goes in a note, never in the fact. A probe without the mark whose only
mismatches are those facts is a named skip (lesson 63), never a pass; any other mismatch still fails. Core code
keyed on U.IsCyrFont(GetFont) stays right under such a change: the file drawn then is the Cyrillic one.
Fix: `UADD/Probe.lua` (OBJECT read at load, `objectWhen = "load"`, `objectPathAtLogin`). Check:
`python3 -m unittest tools.test_client_facts` (Harness: a stand-in re-fonts GameTooltipText at PLAYER_LOGIN, the
facts stay the client's; SelfTest: verdict's named skip and its limits; mutant: the late read kept, 4 facts fail).

## 75. The box guard judged whole texts and missed single boxes (core box guard, 2026-12-04)

BoxGuard judged a whole text by its width, so one boxed mark in a long line changed it too little: it noted 0 while
the owner found 4 boxes. Rule: judge each character in the font it is drawn in (U.BoxChars, `UADD/BoxChars.lua`):
box-wide alone, then as a run of 12 (pixel rounding), at a 2nd size, and against the glyph record; Cyrillic and
Latin-1 by script controls (ж д, é ü). Save each found one (health.boxchars) and print it first and loud in
`missed.py`; count the looks (health.boxlook), so "0 found" differs from "never looked" (lesson 63); errors of no
module count under core (health.errors.core). Check: `python3 -m unittest tools.test_box_chars
tools.test_fault_core tools.test_health_boxes tools.test_missed` (20 Lua cases, 14 mutants; test_boxes_on_top).

**Ties (glyph table).** The client draws a missing glyph as one fixed box; a real letter of about 0.69 em ties with
it at both sizes (# Ç Ч ы in FRIZQT___CYR.TTF), so a width test alone calls it missing. Rule: settle a tie by the
file's own cmap (a loose copy whose other verdicts all agree) or by the run test (12 copies against 12 boxes), never
by dropping the letter. An empty glyph that is not a space is a box. Widths stay the client's; a copy only agrees on
the set. Check: `python3 -m unittest tools.test_client_glyphs` (RealClient ties, built-font facts).

**Render oracle: judge the file drawn, not GetFont.** The client picks the file that draws a text: a hand-set file
pins it (lesson 44), a font family draws a Cyrillic line in its Cyrillic member (lessons 54, 70), a button's label
with state objects draws the Latin member (lesson 46), and ClassicUA may override the family. GetFont tells none of
that, so flows passed texts the game boxes. Rule: the harness judges every shown text by the file the client really
draws it in, in each setup (with and without ClassicUA's override). It blames by who set that file: a hit whose text
and pinned file both come from another addon's own code is theirs (listed, never failed); our font, the harness or
unknown is ours. Check: `tools/harness/render_oracle.lua` (run.py with UADD_ORACLE=list or fail), `python3 -m
unittest tools.test_render_oracle tools.test_boxes_by` (cases "their own pin", "our pin on theirs"; mutants blame,
byfont).

**New module: box risks before the owner sees boxes.** A new module's flow covered the texts, not the places that
had boxed before (game menus, SetFont with a file, copied font objects, marks, edit boxes, long texts, cut labels).
Rule: `tools/scan_addon.py` lists them (kind "boxes", `tools/scan_boxes.py`; tags carry no English of theirs), and
`tools/new_module.py` seeds a box case for each in the new flow (marks our fonts may lack, one 250-character text),
with a TODO mark the checks refuse (test_new_module) until it is put through the module's main text path. Check:
`python3 -m unittest tools.test_scan_boxes tools.test_new_module` (test_box_cases_seeded with its mutant,
test_box_risks_from_a_fake_addon).

## 76. One character our file lacks turned a whole text English, or drew a box (core, 2026-12-04)

ʼ in ClassicUA's names and Σ □ ☠ ─ − · in UALL Forever's are not in FRIZQT___CYR.TTF. Before, such a text stayed
whole English (the owner: one sign should not cost the whole line) or drew a box. Rule: per character, in core
(U.CharFix through U.Glue): (a) a look-alike in the same file; (b) else another of our fonts for that text only (our
copy of its font object, read back; its own object back with the next text); (c) else drop that character if it is
a mark. A letter (CJK, Greek) is never dropped: the text stays as it came (how=keep) and is logged. Whole English
only on a real error. Judge by the client's glyph table (`tools/data/client_glyphs.json`, UADD.GlyphHas), never a
hand list. Each use is saved in health.charfix. Check: `python3 -m unittest tools.test_char_fix` (cases, mutants);
`flow_dj_pvp_dots.py` step 9 and mutant drawlist.

## 77. Each module guarded its own texts, and a later SetFont undid ours (core hooks, 2026-12-04)

Glue, CharFix and the font kept over another addon's SetFont lived in each module, so a module that forgot one
drew boxes. Rule: each text UADD wrote is checked at one core point, U.Hooks (`UADD/Hooks.lua`). It watches every
text our font took on (CyrOnLocked, CyrOnOwn): its later SetText goes through Glue and CharFix; a later SetFont or
SetFontObject that puts on a file not known to have our letters gets our font back at once. UADD's own give-back is
never fought; it gives up after 8 tries in one frame (U.BoxGiveUp), not in a text's life (a size slider). Hooks are
per object (hooksecurefunc), never on the FontString metatable, which runs on every SetText of the game (lesson 12).
Tooltip lines: U.TipFix; game menu rows: U.MenuRow.
The core never rewrites a text behind a module that compares its own text at off (it calls no Glue.Watch), and its
font hooks register one frame after the module's own, so the module's record of the old font comes first.
The modules' own Glue.Watch cuts (flow_fqp `fglue`, flow_dj_pvp_dots `glue`) no longer break a step and were
dropped. Check: `python3 -m unittest tools.test_hooks` (its cases and mutants, wrap among them).

## Later cases of older lessons

**Lesson 22 again, a name reader that branched on an odd line (core names, 2026-12-03).** U.NameText reads a line
all or nothing: at each part it tries two count patterns, then the whole part, then each joiner. On an odd line
("1x 1x 1x .. Nope (Thing) .. x1 x1 x1") both count patterns match at every level, and a part the gate refuses
("(Thing)") asks no route, so the ask budget never ran out: the paths grew 2^n, a freeze where a module's text is
set. Rule: a reader that tries more than one way per part has a step budget per line (parts read) and one stop flag
that every level checks; past it, or on a wait or an error, the line stays English at once. Count a budget per name
asked, never per route tried, or a list with several kinds goes English. Fix: `UADD/Names.lua` Core (MAXSTEP,
`st.stop`), Spend. Check: `python3 -m unittest tools.test_names_core` (an odd line under 20000 VM steps; mutants
"step budget", "ask budget").

**Lesson 7 again, a rules filter hid every line with a game name (Shortest Path Forever, 2026-12-03).** The ride
titles ("Boat to <zone>", "Journey to <zone>", "Click to show <zone>") stayed English in every check, and nothing
listed them: `tools/spf_rules.py` keep() dropped each template with an `n` slot as "a game name in a slot", so no
Ukrainian was ever asked for and the halves check never saw them. Rule: never drop a template only because a slot
holds a game name. Name slots go through Shapes `names={...}` (U.NameText: every name known, or the whole line
English); the Ukrainian puts the name after a colon, in the sources' own case («Корабель до: %s», lesson 50). Keep
such templates in a named set (spf_rules `NAMED`), so a new one shows up as a missing text. Fix: `tools/spf_rules.py`
NAMED, `UADD_ShortestPathForever/Words.lua` (Shapes names, Places, Name, Named). Check: `flow_spf.py` step 19, mutants
`shapesnames`, `tipslot`, `places`, `capital`, `dotgate` fail.

**Lesson 20 again, a harness step got an answer from the step before (Road to Sixty, Shortest Path Forever
harness, 2026-12-03).** The names core keeps answers and misses by text (U.TextMemo), so a stand-in route that
changes its answer between steps was never asked again; and a TipWait re-ask from an earlier step could run against
a later step's stand-in. Flows passed or failed by step order, not by the code. Rule: each harness step that changes a
stand-in route uses its own made-up names and calls `U.NameForget()` when it resets (with the module's own forget,
W.Forget). Fix: the resets in `flow_rts_mod3.lua`, `flow_spf2.lua` Show, `flow_spf4.lua`. Check: `flow_rts_mod.py`
and `flow_spf.py --prove` pass in any step order they run.

**Lesson 63 again, a detector read nothing and said nothing (name net, 2026-12-03).** Ten modules give
`roots = function() ... return ROOT_NAMES end`, a list of global frame names; `U.WalkFrames.Roots` hands a
function's list back as is. The name net kept only tables from it, so for those ten modules it walked no frame and
noted no name, and every test passed, since each gave roots as a table. Rule: a reader of a shared spec takes every
form the modules really use (a table of frames, a table of names, a function returning either); a test feeds each
form, taken from a real module. Fix: `UADD/NameNet.lua` Each (a name resolves by `rawget(_G, name)`). Check:
`python3 -m unittest tools.test_name_net` (the function-form case; mutant: drop the name lookup).

**Lesson 34 again, a "not now" that never ends (names core, Shortest Path Forever chaos, 2026-12-03).** With neither
ClassicUA nor UALL Forever on, every name route says "not now" for good. The names core passed that on as a wait, so
the module never kept its miss and asked again on each walk of its window (chaos: Translate calls while idle). Rule: a
wait counts only while a name source exists; with none, logged in, it is a plain miss, not kept (a source may still
be turned on). Fix: `UADD/Names.lua` NoSource. Check: `python3 -m unittest tools.test_names_core` ("no source"
lines; mutant `no source`), and the chaos idle step of each module that asks for names.

**Lesson 73 again, the core's own lists had no count (Road to Sixty, core walker, 2026-12-03).** The same day, the
owner's Road to Sixty turned itself off after five errors, each a bare "stack overflow". Its map draws each step of a
journey as one line on a layer frame and keeps old lines as spares, so a long journey put thousands of regions on one
frame. The core walker lists frames with U.Regions and U.Children (`UADD/Guard.lua`), and those were still
`{ f:GetRegions() }`: lesson 73 fixed only the name net's own list. Each walk of the map threw, the walk's one pcall
counted it as the module's error, and the fifth turned the module off. The tests fed only small frames, and the
harness's list calls never threw. Rule: list another addon's frame only through U.Regions and U.Children. They read
the count first and give an empty list over the cap (U.MAX_KIDS, 4000) or when the count or the list throws: the
texts there stay English and the walk goes on. A harness list call throws past 8000 values, as the client's does.
No module file lists a frame by itself since (the next case). Fix: `UADD/Guard.lua`
(Reader, List, U.MAX_KIDS); `tools/harness/wow_widgets.lua` (lists throw past 8000; GetNumRegions). Check:
`python3 -m unittest tools.test_walk_overflow` (the real walker with the module's Screen.lua: a layer of 9000 lines, a
small frame whose list throws, one whose count throws, 9000 child frames, the gear card's search of 9000; mutants
"old regions", "old children", "no count", "cap edge", "count pcall", "list pcall"; the old lists give the owner's
"rts: stack overflow"), and the chaos rts recipe (`tools/harness/chaos_mods2.py` `_rts`: a map layer of 9000 lines).

**Lesson 73 again, the modules still listed frames by themselves (all walking modules, 2026-12-03).** After the core
fix, 24 module files still called `{ f:GetRegions() }`, `{ f:GetChildren() }` or `f:GetChildren()` for one child.
The check counted them as TODO and let a walk pass when "Forbidden" stood within 15 lines above, but a Forbidden
test never stops a list of thousands. Any of those walks that reaches a big frame of another addon throws the same
"stack overflow". Rule: a module lists a frame only through U.Regions and U.Children; a count goes through
U.NumKids (the frame's counts, never a list); one child is `U.Children(f)[1]`. Fix: Attune, Auctionator, AutoPotion,
Bagnon, DialogueUI, DungeonJournal, ForeverXPBar, GatherMate2, LayerSwap, Mastercraft, OpenMap, Pawn, Questie,
RareScanner, Scrap, Speedy AutoLoot, TomTom, What's Training?; `UADD/Guard.lua` U.NumKids. Check:
`python3 -m unittest tools.test_shared_state` (kind "walk": any `:GetRegions(` / `:GetChildren(` call or
`pcall(f.GetChildren, f)` outside `UADD/Guard.lua` fails, no ALLOW; mutant: Mastercraft's UIParent list put back,
under its Forbidden test, fails).

**Lesson 6 again, a list of zones in one slot (What's Training?, 2026-12-03).** The owner's `/uadd missed` list held
"Sold in %s", "Starts in %s" and "Trained in %s" with two or more zones in the slot. The addon joins the zones with
", " (the trainer zones with " or "). The slot's sort asked the whole joined text as one game name, no source knew
it, and the line stayed English. Rule: a slot that holds a list of game names gets a list sort (`UADD/Words.lua`: `l`
for ", ", `o` for " or ", ours «або»). Each part is asked as a name (ClassicUA, then UALL Forever). One unknown or
empty part, the other joiner, or more than 24 parts keeps the whole line English. Fix: `UADD/Words.lua` LISTS and
List; the sorts of those three templates in `tools/wt_rules.py` and `tools/make_wt_text.py`. Check:
`flow_core_tipwait.py` step 10 (1, 2, 3 and 5 zones; an unknown zone first, in the middle, last and alone; a trailing
", "; a mixed joiner; mutant: the list asked as one name), the halves check (`halves.py` listed: made-up English as
one part of the list) and `flow_whatstraining_texts.py` (JOIN). No other module's rules feed a list into a name slot.

**Lesson 13 again, the missed list noted texts that are never ours (What's Training?, Auctionator, 2026-12-03).**
The owner's `/uadd missed` lists held two kinds of noise. What's Training? shows a spell through the game's own
tooltip fill (SetSpellByID), and each line of that fill was noted as missed. Auctionator noted people's names: the
sellers and bidder columns, the sellers' tooltip, and the info tab's author and translator credits. Each such line
costs a look in every update run and hides the real misses. Rule: what we never translate is never noted as missed
either. Know it by its source, never by its words. Tooltips: a miss that the addon's own file added (U.MadeBy: the
first file up the stack that is not UADD's) is noted at once; any other waits for the end of the frame, and the
post-hook of each game fill (SetSpellByID, SetItemByID, ...) drops what waits for that tooltip. Auctionator:
ns.People knows a name by its frame (a cell whose `columnName` is otherSellers or bidder, a frame with a
`translators` field, the sub-headings at parentKey Author and PastAuthor); those texts are hooked quiet. Fix:
`UADD/TipWait.lua` U.MadeBy; `UADD/TipMissed.lua` (FILLS, Hold, Filled; U.TipLines calls it);
`UADD_Auctionator/People.lua`, `Screen.lua` Walk, `Rows.lua` OnCell, `Tooltip.lua` Translate. Check: `flow_core_tipwait.py` step 11 (the game's fill lines and another
addon's line in that fill are no miss; the addon's own lines are, at once; its line through a library is one at the
end of the frame; 3 mutants) and `flow_auc_people.py` (in game A of `flow_auc.py`: made-up names in each place are no
miss, missing English beside them is; 6 mutants with `--prove`, run in the push by `tools/test_prove.py`).

**Lesson 35 again, the secret test came after a compare (EllesmereUI, 2026-12-04).** In UADD 1.4.1 the module went off
for the session in the owner's game: its walker read a text with GetText and asked `t == ""` before
`issecretvalue(t)`. The text was a secret value, and the compare threw. The same order was in its three wrappers (a
compare, `#` and `~=` before the test), in the core text memo (`#s` before U.Plain), in AutoPotion's reader and in
OpenMap's tooltip (`t == note` before U.Plain(note)). The old check looked only at chat handlers and SetText hooks.
Rule: U.Plain(x) (or issecretvalue) comes first, before any compare, `#`, `..`, `:`, index, table key or string call on
x, in every function that reads a game text, not only in hooks. A nil test (`x == nil`) is safe. Fix:
`UADD_EllesmereUI/Screen.lua` Text and the new-frame hook, `Engine.lua` Fit, Ours, EnKey and Arg (a secret value in a
slot keeps the line English), `UADD/Memo.lua`, `UADD_AutoPotion/Words.lua`, `UADD_OpenMap/Tooltip.lua`. Check:
`tools/test_secret_order.py` (every file a TOC loads: a use of x before its secret test in the same function fails;
it flags the owner's line as it was, and each shape).

**Lesson 41 again, a time check judged by the wrong yardstick (Attune cost, 2026-12-04).** The Attune pick check
failed on the push under load 20 with no code change: it compared the pick with clock.py's reference job, and the pick
slowed 2x more than that job (0.8-0.9x it idle, 1.6-1.8x under load). Rule: judge a module's cost against the same
work with the module off, timed in turn with it and about as long, so load hits both alike; under the fixed budget
always passes. Fix: `tools/harness/flow_att.py` more() (OFF_RATIO, OFF_BURST). Check: `python3 tools/harness/flow_att.py`
(a real pick 12-16x the module off under load 11-20; a 3x slower module pick 38-45x fails).

**Lesson 6 again, glued lines in the quest-share popup (OneForAll, 2026-12-04).** The owner's shot showed the popup's
subtitle and its "missing for" row in English. Both glue our words to a dungeon name or to player names. Our words
were in the data, so every key showed as covered, but no reader asked for those glued shapes, and over 50 more
`L[..] ..` sites in the pinned code had the same gap. The checks test only the glued shapes someone wrote a flow
for; nothing listed each `L[...] ..` site. Fix: `UADD_OneForAll/Glued.lua` readers Subtitled (cut at the last ": ",
the dungeon through W.Dungeon), Missing (player names kept as typed), Numbered, Piped and Tagged, chained into
W.Joined. Check: `flow_ofa_recipes.lua` step 22 has a case per joiner, each with a mutant in `flow_ofa_mut.py`;
`flow_ofa_halves.py` feeds made-up English into each glued slot. On each OneForAll update, sweep its `L[...] ..` sites.

**Lesson 45 again, a stand-in's font that the real frame lacks (2026-12-04).** What went wrong: the render oracle
blamed UADD for boxes on the World Map zone label after `/uadd openmap off`. The stand-in had set a Latin file by hand
on the label, so UADD put ours on by hand and gave that Latin file back on off, and ClassicUA's word then drew in it.
The real label is on game font families (WorldMapTextFont, SubZoneTextFont) and nobody sets a file on it. Rule: a
stand-in frame takes its fonts as the real template does (the object, or a file only where the real addon calls
SetFont: read its code); a hit on a stand-in first checks that. Check: `flow_openmap_hold.py --prove` step "map label
after /uadd openmap off", mutant `pathback`.

**Lesson 45 again, a flow's made-up width fooled the box guard (AutoPotion, 2026-12-04).** What went wrong: after the
glyph table came in, `flow_autopotion` failed 7 steps (English after release, fonts not back). Its `M.fontWidths()` made
each label 7/6 wider in our font, and the harness's GetUnboundedStringWidth calls GetStringWidth, so the box guard got
the made-up width too, read our Ukrainian as boxes and gave it up (U.BoxGiveUp). In the client a text and the guard's
test string in one font measure alike. Rule: a flow that fakes a width fakes only the one the addon reads; the drawn
width (GetUnboundedStringWidth) stays the glyph table's. Fix: `tools/harness/flow_autopotion.lua` M.fontWidths. Check:
`python3 tools/harness/flow_autopotion.py` (116/116; without the line, 109/116 and "no boxes on screen: ap" fails).

**Lesson 15 again, a window drawn once in English (2026-12-04).** What went wrong: EllesmereUI's setup wizard and
popups stayed English. Their frames are named "EUI…", not "EllesmereUI…", so our walker never looked at them; and the
walker only swapped back lines it had seen ours give out, so a window drawn once while our words were off (or before
our font was in) never asked again. Rule: the walker's roots cover every name family the addon uses (read its
CreateFrame names); on a walk with our words on, an English line that is an exact key with no slots gets ours (its
English kept for hold and off); the walk runs again when our font goes in. Check: `flow_eui.py --prove` steps 8 and 9,
mutants `eui-root`, `once`, `font-in`.

**Lesson 45 again, the stand-in re-fonted what the real addon never does (EllesmereUI, 2026-12-04).** What went
wrong: the fix above wrote Ukrainian on a window drawn once, whatever its font. Such a window keeps the Latin face it
was drawn in: EllesmereUI's RefreshLocaleFontFallback only sets fields and drops a cache, and its wizard picks its font
once, at build. The stand-in's refresh re-fonted every string and its draw re-fonted before each text, so the harness
passed while the game would show boxes. A review found it. Rule: a stand-in's font calls do only what the pinned code
does (read it); a walker that writes our words checks the line's font first and puts UADD's on that line (U.CyrFix,
its own kept for off), or leaves the English. Fix: `UADD_EllesmereUI/Screen.lua` CyrOn; stand-in
`tools/harness/eui/EllesmereUI/Locale.lua`, `Stand.lua` Once. Check: `flow_eui.py --prove` steps 8 and 9 (failed on
the old code: our words in the Latin face), mutant `cyr-on`; under `UADD_ORACLE=fail` the base run has no hit.
