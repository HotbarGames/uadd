"""The quest-text and %s-slot steps of flow_dialogueui.py (game A). F is the flow_dialogueui module."""
import halves_mods
from loader import txt

LINK = "|cff1eff00|Hitem:2140::::::::60:::::|h[Carving Knife]|h|r"


def body(F, c, M, check, facts):
    """Quest text: the game's prose on DialogueUI's pooled FontStrings (ContentFrame) stays as it is."""
    _is = F._is
    check("body: quest text found by DialogueUI's ContentFrame", M.isBody("body1") and not M.isBody("questType"))
    for name, what in (("body1", "a sentence ending ' completed.' left as the game's"),
                       ("body2", "'Title: ...' prose left as the game's")):
        got, en = txt(M.text(name)), txt(M.want(name, "en"))
        check(f"body: {what}", got == en, got)
    _is(M, check, "bodyHeader", "body", "a sub-header (one short L value) in Ukrainian")
    _is(M, check, "bodySuggested", "body", "the suggested-players format (a %d) in Ukrainian")
    long = "Long ago the shamans sealed the fire. Now the last step of the ritual is completed."
    check("words: a %s value with '. ' in it is prose (no match)", M.words(long, False) is None, txt(M.words(long, False)))
    check("words: a %s value over 60 letters (no match)", M.words("Kill " + "the wolves " * 6 + "completed.", False) is None)
    named = txt(M.words("Wanted: Hogger completed.", False)) or ""
    check("words: a name in %s still matches", named.startswith("Wanted: Hogger") and named != "Wanted: Hogger completed.",
          named)
    check("words: on a quest page a %s format never matches", M.words("Wanted: Hogger completed.", True) is None)
    slots(M, check)
    facts["dialogueui_dupe_keys"] = int(M.dupes())


def slots(M, check):
    """What a %s may hold: made-up English in a %s keeps the whole line English (halves_mods.dui, on
    every format of the installed DialogueUI); values, times and names of the right kind still fit."""
    halves_mods.dui(check, M)
    for t, end in (("Time Left: 2 |4Hr:Hr; 5 |4Min:Min;", ": 2 год 5 хв"), ("- You have |cffffffff1,234|r", " |cffffffff1,234|r"),
                   ("Title: Scarab Lord", ": Scarab Lord"), ("Replace " + LINK, " " + LINK),
                   ("250 XP", "250 досв.")):
        got = txt(M.words(t, False)) or ""
        check(f"words: {t!r} in Ukrainian, its %s kept or translated", got.endswith(end) and got != t, got)
    check("words: '250 XP' only as the whole text", M.words("Gain 250 XP", False) is None)
    n, bad = M.shapes()
    check("words: Lua's hashes of a game global = make_dui_data.py's", int(n or 0) > 0 and not bad, f"{n} looked at; {bad}")
