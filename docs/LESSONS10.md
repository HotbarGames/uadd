# Lessons, part 10

Lesson 78 on (new lessons go here now: `LESSONS9.md` is full).

## 78. Our word inside the addon's own English took a slot of ours (EllesmereUI, 2026-12-04)

**What went wrong.** The owner saw a theme footer half Ukrainian (shot 114). The addon builds the theme's name with
a template of its own ("<name> (edited)"), then puts that into a footer template. We kept the inner template
English (its slot was not sorted), so its result was our word with English around it. The footer's slot took any
text with Cyrillic as ours, so the half line went into our footer. A second case on the same day: a popup shown
every time (presets) sat in a file read as news, so its texts never reached our data (shot 116).

**Rule.** A slot of ours takes Cyrillic only when the text is whole: no English letters, or a text one call of ours
gave (L, or an Lf we filled). Anything else keeps the whole line English. A news file may hold a window shown every
time: read that one block, keep the rest hidden.

**How.** `UADD_EllesmereUI/Engine.lua` Arg: Cyrillic with English letters left (after colour codes, links and icons)
goes in only when `back` or `drawn` knows it. `tools/eui_sorts.py` sorts the theme templates (t). `tools/eui_reach.py`
SHOWN_BLOCKS reads only the presets block of the guides file.

**Check.** `tools/harness/flow_eui.py` step 13 (`flow_eui5.lua`) with mutant `half-slot`; `tools/test_eui_text.py`
`Guides` (made-up blocks, and the real pin when it is there).

## 79. One label, many words: terms drifted between modules (all modules, 2026-12-05)

**What went wrong.** Each batch picked its own words: "Bar" was «смуга» in one module and «панель» in the next,
"Opacity" «непрозорість» and «прозорість», "Zeppelin" «цепелін» while the glossary said «дирижабль». The report
(`word_consistency.py`) showed it, but nothing failed, so it grew to over 300 cases in 30 modules. The owner: terms
must be universal, done systematically so we never come back to it.

**Rule.** One glossary for every module: `UADD/glossary/*.lua`. No per-addon term sheets. A short label (1-3 words)
uses a form of the glossary's word for it, or of one of its meanings. With no glossary word, one English label has one
word in every module. A batch agent that needs a new term proposes it; the lead adds it to the glossary (and bans the
old word, lesson 4) before the batch lands. A label may differ only for another meaning (SENSE), a grammar form the
stem match misses (FORM), a proper name (NAME) or a fixed box the glossary's word does not fit (SHORT, both widths
given), each with a reason in `tools/word_allow.py` (keys: module, label
hash, our word; never another addon's English). A real drift never goes there: fix the module's source.

**How.** `word_match.follow`: per label, our words grouped by form (`compatible`: forms of one text, or the same
words with fewer of them). Rule "glossary" when an entry exists; else "majority", or "tie" (all sides fail). The
addons are read the way the drift check reads them (pin, installed, else review file); one missing is a named skip
(lesson 63). `python3 tools/word_consistency.py --follow` prints the cases by module: hash, key, our word, the wanted
word, the data line, and the git-ignored review file to edit (a fix in generated data alone is undone by the next
build). An allow entry whose case is gone fails as stale.

**Check.** `tools/test_glossary_follow.py`: made-up mutants (two words across modules fail, a word against the
glossary fails, an allowed case passes, a stale entry fails, every reason is SENSE/FORM/NAME/SHORT with a why) and
`RealModules` over every module (about 20 s).
