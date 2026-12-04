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
