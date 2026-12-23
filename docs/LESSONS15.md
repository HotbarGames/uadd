# Lessons, part 15

## 103. A provider's public API first, the old probe behind it (core, 2026-12-17)

ClassicUA got a public table, `ClassicUA_API` (version 1, set at PLAYER_LOGIN): GetZoneName, GetNpcName, GetItemName,
GetSpellName and GetQuestTitle, each by id, each in its own pcall, nil for "none", each checking the player's options
itself. Until then we asked ClassicUA through a probe: its zone-text hook chain on a hidden font string, only after
login + 1 s, never in combat, never with `[ ( |`, and only by English. So names waited or stayed English at login and
in combat, and one English with two meanings got one word: Questie's NPC "Thunderstomp" and item "Frostbite" got the
spell's word. The probe also breaks whenever ClassicUA moves its hooks.
Rule: when a source addon offers a public API, ask it first and keep the old way behind it.
- It counts only when it is a table, its `version` is a plain number at or over the one we were written for, and the
  function is there. A higher version means: read what changed; never guess a new shape.
- Every call goes through pcall; an answer counts only when it is a plain string with Cyrillic and no `{ # | %c`
  (a template such as "(Rank {1})" is a miss). 5 errors: the API is off for the session, the probe goes on.
- A miss is not "none": the probe still asks by English. The API only adds words. But a kind the player turned off
  in ClassicUA (translate_npc, _item, _spell, _quest) is none: the probe reads only the zone option, so it would
  bring back the word the player switched off.
- A word by id covers the whole English: a "(" or a number in the English must be in the word too, else ClassicUA
  answered for the bare name ("Fireball (Rank 2)" got the rank dropped) and the probe asks by English.
- Pass the id only where the caller's id and English are surely one thing, and measure first (2026-12-17, real
  pinned ClassicUA, 0 lost everywhere): Questie's NPCs and items, item links, OneForAll's item rows got ids. Not
  spell links (some ids are Forever's own spells now: 16896 "Dreamstate" gave another spell's word), not Dungeon
  Journal or Attune (loose ids: a boss group, placeholders, 9 of 10 Attune items wrong). Their caches are keyed by
  English, so one wrong word would spread to every row with that English.
- An item word by id must not drop the English's random suffix ("of the Bear"): ClassicUA gives the bare name when
  the game has not cached the item. With " of " in the English, its word counts only when it differs from the bare
  name (`Word` in cua_api.lua); else Questie would have kept about 190 bare names by id for good.
- Cache nothing from the API: it checks the options on each call, and a cached word would outlive "translate zone off".
- The name caches' signature (lesson 40) gains `+api1`. A module loads its cache at ADDON_LOADED, before the API exists,
  so the signature reads a saved flag (`UADD_DB.cuaApi` = the ClassicUA version that last had the API) until login;
  without that every cache would be thrown away at each login. Before login that flag also makes ClassicUA count as
  on (`Expected`): with its zone option off the probe is off, and the signature flipped at every login (review).
- ClassicUA loaded, options on, API not there yet before login: "not now", not English.
- Every name pays for this layer, also with no ClassicUA or an old one. The first push failed 2 budgets (Pawn's
  hold 216k of 176k steps, Mastercraft's addon-loaded tests 3360 of 2900): `Loaded()` kept only a yes, so each name
  asked the client again. A no after login is final too, "logged in" is kept once true, and `On()` looks at the API
  global first. Also the real pinned ClassicUA now has the API: a flow that tests the probe hides it (`NO_API`).
Fix: `UADD/cua_api.lua` (new, after `uall_cua.lua` in the TOC); `uall_cua.lua` `Word`, `Pick(kind, en, id, ...)`.
Check: `python3 tools/harness/flow_cua_api.py --prove` (by hand: in test_prove's LEFT_OUT, over 90 s in the push; mutants `api path removed`, `probe forced`, `no wait`,
`cached`, `expected`, `suffix`, `option`, `rank`); `load_bench_cua.py` (API asked twice);
the `cua_api` chaos recipe (API missing, function missing, numbers, tables, secrets, throws, version 2, late, off/on
x100); `python3 -m unittest tools.test_uall_routes tools.test_cua_api_drift`. A changed `ClassicUA_API` (version or
functions) or a Ukrainian addon that now translates one we have a module for: `python3 tools/cua_api_drift.py`.

## 104. Our checks passed what the owner then found in the game (coverage and width, 2026-12-18)

From 2026-11-15 to 2026-12-18 the owner found 74 problems in the game that all our checks had passed: texts left
English, labels cut in tabs and buttons (Baganator's options tabs at 3fa841a). Each check fed our stand-in: a harness
copy of the addon with the texts and shapes we thought of. A text or a place we did not think of was in no stand-in,
so no check could fail on it.
Rule: a check reads what the player sees, or the real addon's full list of texts, never only our stand-in.
- What is drawn: `/uadd audit <key>` reads the texts on screen in the game and names each one still English.
- What the addon can show: `tools/coverage_list.py` lists every text of the pinned addon (its enUS locale, the game
  globals it shows, item classes, its drift extractor) and judges each: ours, STAY, news, a game name, or a GAP.
  A GAP that is in neither the todo list nor ALLOW (with a reason) fails; so does an empty source (lesson 63).
- Where it sits: `tools/width_check.py` measures each pair in the client's own glyph widths, at the place the
  addon's code puts it.
Check: `python3 -m unittest tools.test_coverage_list` (gate: `tools/coverage_list.py`, `tools/coverage_allow.py`,
todo in `tools/coverage_todo/`), `python3 -m unittest tools.test_width`, and in the game `/uadd audit <key>`
(`UADD/SelfTestAudit.lua`, a recipe per module in `UADD_<Name>/SelfTest.lua`). check_repo runs both gates
(`tools/check_gates.py`).

**Lesson 103 again, a name asked by English where its source keeps the id (OneForAll, 2026-12-20).** After the fix
of lesson 34 again (retry on "not now") the weapon oil's card title was still English in the game, ClassicUA on, the
line below ours. The card asked the Item route by English alone, so only ClassicUA's probe could answer; while the
probe still looks for its zone text (3 tries, 3 s apart), or for the whole session once they failed, it gives a plain
miss, no "not now", so nothing asked again (the harness's real ClassicUA answers by English: the game's probe did not).
OneForAll keeps each watched item's id (`OneForAllCharDB.buffIDs[key] = "i<id>"`), and ClassicUA's API answers by id
at once, in combat too. Rule: where the addon keeps a name's id, pass it to the route; check that the game's name for
that id, when known, is the English. Fix: `UADD_OneForAll/CardWait.lua` (`ItemId`; the retry of lesson 34 again moved
there from Cards.lua). Check: `python3 tools/harness/flow_ofa.py --prove` step 24 "title: an item ClassicUA's API
knows by its id", mutants `cardid`, `cardidname`.

**Lesson 104 again, the audit that saw no English (Baganator, 2026-12-20).** The owner's shots showed about 10 kinds of
English in Baganator's windows, and the saved run listed none. Three causes: (1) the run saved was a plain `/uadd
selftest` (no `only`, no `audit`, all modules, no screenshots), and both share one slot, so a later selftest overwrites
an audit; (2) even with the audit on, tooltips were never hovered, so a button's tip was never read; (3) English the
module has words for was only noted as "english" and the look returned before the audit listed it, and the report
printed neither that nor the cut texts left unmeasured. `health_report.py --audit` also crashed: it gave svread a str.
Rule: the audit reads what a player reaches (hover too), lists every English it sees with its path whatever check
saw it first, keeps its record in its own slot, and its report is tested on a saved file read from disk.
Fix: `UADD/SelfTestTips.lua` (`T.AuditTips`: OnEnter of each shown frame, not protected, no item/spell/unit tip),
`UADD/SelfTestWalk.lua` (`known`), `UADD/SelfTestAudit.lua` ("has words", tooltip path), `UADD/SelfTest.lua`
(`UADD_DB.health.audit`), `tools/health_audit.py` (bytes, both slots, `clipOpen`). Check: `python3
tools/harness/flow_selftest.py --prove` st 14 (mutants `audit known`, `audit tips call`, `audit tip item`, `audit tip
protected`, `audit tip hide`, `audit slot` and more), `python3 -m unittest tools.test_health_audit`.

**Lesson 42 again, a line glued from the addon's data tables (Shortest Path Forever, 2026-12-20).** The owner's shot by
the Undercity lift: the tracker's header «Підйомники» was ours, but the block title "Undercity, south lift, Bottom" and
the row "Top   no sighting yet" were English. The addon builds a dock's title from plain data (`Data/Transports.lua`: a
site and a stop, no `L`) and each row from a destination, a wide gap and a status. Our extractor left all of `Data/`
out as game names, so no row held "south lift" or "Top", the coverage gate counted the module full, and no reader knew
these shapes. Boat and zeppelin titles ("<town> north pier"), a ride's title ("On board to <dock>"), destinations with
"then", and a status with two countdowns ("leaves 1:02, then 3:10": U.Shapes fills one cut slot, never two clocks)
stayed English too. `/uadd missed` never sees labels the walker reads (lesson 6 again); `/uadd audit` sees them only
when run by a lift. Rule: when an addon builds a shown line from its data tables, read those tables too: its own
words there become rows (towns stay the zone route's, lesson 9), each shape gets a reader (every piece known, or the
whole line English), and a template with two or more clock slots gets its own fill. Fix: `tools/spf_source.py`
`dock_words`, `tools/spf_rules.py` `DOCK_WORDS`, `NAMED`; `UADD_ShortestPathForever/Docks.lua` (`Dock`, `Dest`,
`Docked`, `Clocks`), Journey.lua's grey row. Check: `python3 tools/harness/flow_spf.py --prove` step 21 "departures:"
(every dock kind and status, 9 whole-English cases, a tick under 5 ms, the hold key; mutants `dockdest`, `docktitle`,
`docked`, `dockgrey`, `dockthe`, `docklower`, `clocks`), `python3 -m unittest tools.test_spf_text` (`test_dock_words`).

**Lesson 13 again, a boss list kept English with the player's names (BigWigs, 2026-12-21).** The owner's shot: the
LittleWigs tab's «Виберіть битву» dropdown showed the chosen boss ours on its button («Вогнестраж Вуглегляд»), but its
open list showed the boss's English name. To keep the player's names (profiles) as typed, Gui.lua sent no row of any
open list to the name routes, so a list of boss names stayed English too, next to its own button in Ukrainian.
Rule: tell a list's rows apart by where they come from, row by row, not the whole list at once. A row of an AceGUI
list whose item holds a key that is a boss module's key in BigWigs (`BigWigs:GetBossModule(key, true)`) and whose
English is that module's displayName is a boss's name: it asks the same route as the button. Any other row stays as
typed. Only the drawn text changes; the key, the list and the module stay English (BigWigs selects by the key).
Fix: `UADD_BigWigs/Rows.lua` (`Rows.Boss`), `UADD_BigWigs/Gui.lua` (`Name`). Check: `python3 tools/harness/flow_bw.py
--prove` step 16 (`tools/harness/flow_bw7.lua`: a boss select on AceGUI's real DropdownGroup, its list opened: a boss
row ours in a Cyrillic font, a boss no source has and a row whose key is no boss module English, the keys English, a
pick reports its key, hold key, off), mutants "gui: a boss select's list rows ask no name route" and "gui: any list
row named like a boss asks the route".
