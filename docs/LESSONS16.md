# Lessons, part 16

## 106. An icon placed once after the English's width sat on our letters (BigWigs, 2026-12-20)

**What went wrong.** The owner's look at the /bw window: one ability row read «Вогняна», an icon, then «ул». BigWigs
puts a row's role icons after its label once, at the English's width + 5 (`check.text:GetStringWidth()`), and never
again; our wider word ran under them. The same look found more English on the same page, each from a known kind:
a row's label glued as "<spell> (|c...<short name>|r)" was asked whole, so it never matched (lesson 6); the boss
tabs' list header, the server's name, went to the routes and came back as UALL Forever's adverb «довіку.» (lesson 9);
the zone labels were never routed; the options page's slash commands and GitHub line were never rows, because our
scanner took `"\n" .. L.key` (Lua's `..`, two dots) for a field read `x.L` (lesson 42).

**Rule.** When an addon places something after a text by the text's width, measured once, re-place it each time the
text or its font changes (ours drawn, our font on; the English back, its font back), as the addon placed it.
A locale scanner tells `..` (a concatenation) from `.` (a field) before it skips a read.

**Fix.** `UADD_BigWigs/Rows.lua` (asked by `Gui.lua`): `Place`/`Watch` (hooks the CheckBox label's SetText, SetFont,
SetFontObject), `Tagged`/`Part`, `NO_WORD`, the "zone" kind; `UADD_BigWigs/Words.lua` `Peel` (edge spaces, atlas
icons); `tools/bw_locale.py` `uses` (`concat`); `tools/bw_rules.py` keeps the server's name English.

**Check.** `python3 tools/harness/flow_bw.py --prove`, step 15 (ability rows, role icons on, held and off, the list
header, a zone, the glued lines; `tools/harness/flow_bw6.lua`), its mutants "gui: role icons left at the English's
width", "gui: icons placed before the font changes", "gui: an ability row's parts never asked", "gui: the server's
name sent to the routes", "gui: a zone label asks no zone route", "words: spaces before a text not peeled";
`python3 -m unittest tools.test_bw_text` (a read glued after `..` is a row, a field is not).

## Later cases of older lessons

**Lesson 5 again, a room the addon keeps for a column that is empty (OneForAll flight bar, 2026-12-20).** The
owner's shot: the bar's zone line said "Eastern Plaguelands" under «Каплиця Надії С…». OneForAll gives its place line
and the line below the room its time column leaves, set each second after the texts. ClassicUA's zone (about 101 px at
size 10) was wider than that room (about 98) and more than 5% wider than its English (86), so our fit kept the English.
But under the clock stands only the next stop's time, empty on this line. Rule: before a game name stays English for
want of room, look at what the addon keeps beside it; a column that is empty on that line is room. Take it only while
ours shows and the column is empty, put it back each time the addon sets its width again, and give the addon's own
room back when ours leaves (held, off). The place line is cut with "..." in English too (OneForAll's room, the clock
beside it on the same row): the addon's cut, not ours (lesson 75 again); its full name is in the bar's tooltip.
Fix: `UADD_OneForAll/FlightRoom.lua` (new), `Cards.lua` W.FlightNext. Check: `python3 tools/harness/flow_ofa.py
--prove` step 24 "flight zone:" (`flow_ofa_flight.lua`: the bar built and painted as Flights.lua does), mutants
`flightzone`, `flightwide`, `flightback`, `flighttime`.
