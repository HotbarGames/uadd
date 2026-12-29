"""The mutants of flow_scrap.py (--prove): one line of UADD_Scrap cut or broken in memory, on a fresh game; the step named
must then fail anew. PARTS: what to run of the flow for each (a list of scenes: steps 1-6 on them)."""
import gc
import os

import boxes
import flow_scrap_more as more
import halves_mods
import session
from loader import read_text

ITEMS, FILTERS, ROWTIP = "window: items", "filters menu", "tag tooltip"
# name -> (file, its text once in it, the text in its place, what to run, the start of the check that must fail)
MUTANTS = {
    "a player's tag named as Scrap2's own": ("Tags.lua", "if kept then return name end", "", "chat", "7 the player's tag"),
    "a tag's row by its tag": ("Screen.lua", 'if type(tag) == "table" then return ns.Tags.Of(tag), false end', "",
                               "rows", "1 of two tags"),
    "a tag's name written into its data": ("Tags.lua", "return ns.Words.Word(WORD[own])\n",
                                           "tag.name = ns.Words.Word(WORD[own]) return tag.name\n", "saved", "9 "),
    "menu rows on hold": ("Menu.lua", "elseif not want and t == r[2] then", "elseif false then", [FILTERS], "2 "),
    "menus by their tag": ("Menu.lua", 'sub(tag, 1, 7) == "Scrap2_" and TAGS[tag] or nil', '"filters" or nil',
                           "foreign", "10 "),
    "tooltip lines on hold": ("Tips.lua", "if not over or type(tip) ~=", "if true or type(tip) ~=", [ROWTIP], "2 "),
    "tooltips by their owner": ("Tips.lua", "if Mine(o) then\n", "if true then\n", "foreign", "10 "),
    "its print": ("Chat.lua", "text, count = uk, count + 1", "count = count + 1", "chat", "7 its chat lines"),
    "an item no source knows": ("Words.lua", "n = function(s) return Item(s) end,", "n = function(s) return s end,",
                                "chat", "7 whole lines"),
    "a slot that must be a tag": ("Words.lua", "tagged = true return ns.Tags.Piece(s) end,",
                                  "tagged = true return ns.Tags.Piece(s) or s end,", "halves", "no half-translated"),
    "bindings back": ("Bindings.lua", "if rec and cur == rec[2] then _G[g] = rec[1] end", "", "bindings", "8 "),
    "a binding's row in our font at once": ("Screen.lua", "    if en then label:SetText(en) end\n", "", ["welcome 3"],
                                            "no boxes on screen"),
    "an item's name on a pop-up": ("Screen.lua", "popItem[r] = true W.Hook(r)", "", ["pop-up: destroy an item"], "1 "),
    "its own marks back": ("Screen.lua", "U.SafeCall(U.Glue.Restore, KEY)", "", ["settings: answers open"], "4 "),
    "a page laid out by our text": ("Screen.lua", "U.SafeCall(Refit) end)", "end)", "fits", "1 the welcome window"),
    "the welcome window shut after the self-test": ("SelfTest.lua", "if not state.welcome and Shown(w) then", "if false then",
                                                    "audit", "12 /uadd audit"),
}


def _run(what, check, F, c, M, E):
    if isinstance(what, list):
        F.shown(check, c, M, dict(E, scenes={n: E["scenes"][n] for n in what}))
    elif what == "chat":
        more.chat(check, M, E["chat"], F.TWIN)
    elif what == "bindings":
        more.bound(check, F.uadd, c, M, E["bindings"])
    elif what == "saved":
        M.open(ITEMS)
        more.saved(check, M)
    elif what == "halves":
        halves_mods.scrap(check, c)
    elif what == "audit":
        for n in (ITEMS, "welcome 1", "settings"):         # each has been open once, as in the flow
            M.open(n)
        M.close()
        more.audit(check, c)
    elif what == "fits":
        more.fits(check, c, M)
    else:
        {"foreign": more.foreign, "rows": lambda ch, m: more.rows(ch, F, m)}[what](check, M)


def reach(F, E, what, cut=None):
    """What to run on a fresh game: (cut applied, the names of the checks that failed). Its box hits stay its own."""
    before, bad = boxes.take(), []

    def check(name, ok, detail=""):
        if not ok:
            bad.append(name)
    c, M = F.game(cut=cut)
    c.H.boxQuiet = None
    try:
        _run(what, check, F, c, M, E)
    except Exception as e:  # noqa: BLE001 - a cut may break the scene itself
        bad.append("error: " + str(e)[:120])
    was = bool(c.H.scrapcut.wasCut)
    boxes.segment("scrap", check)
    del c, M
    gc.collect()
    boxes.take()
    boxes.STATE.update(boxes.merge([before]))
    return was, bad


def mutants(check, F, E):
    base = {}
    for name, (f, old, new, what, step) in MUTANTS.items():
        n = read_text(os.path.join(session.REPO, F.MODULE, f)).count(old)
        if n != 1:
            check(f"mutant, {name}: its line is in {f} once", False, f"found {n} times")
            continue
        key = str(what)
        if key not in base:
            base[key] = reach(F, E, what)[1]
        was, bad = reach(F, E, what, (f, old, new))
        fresh = [b for b in bad if b not in base[key]]
        check(f"mutant, {name}: {f} cut, \"{step.strip()}\" fails", was and any(b.startswith(step) for b in fresh),
              f"cut={was}; new: {fresh[:3]}; without the cut: {base[key][:3]}")
