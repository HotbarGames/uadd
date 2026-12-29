"""PriceHead's part of the half-translation check (halves_mods.ph runs it): its templates, read from the installed addon
(ph_source), what each slot holds from ph_rules.SORTS, through the module's own Words.Translate. Item names (n slots)
come from a stub of UADD.UALL.Item that knows NAME only, so a made-up English name has no Ukrainian. No English of
PriceHead is kept here."""
import re

import hashtext
import ph_rules as R
import ph_source as S
from halves import tpl
from halves_mods import NAME, SKIP, _t
from loader import lua_str

LINK = "|cff1eff00|Hitem:6948::::::::|h[Quix]|h|r"
NOPRICE = "Code.7514f91d"                      # its %s is a list of reagent names, joined with ", "
ABOUT = "Code.d2f4c998"                        # the gold page's sentence, before the shared bank's sum
FOOT, TAIL = "Code.e32c7c1e", "Code.474e2dd1"  # the inventory's foot: how many items; how many of them have no price
# what the addon puts in the slots of its lines about prices: the house, its region, an age; "none" for no link
HOUSE = {1: "Alliance #110", 2: "EU"}
SLOTS = {"Code.34c7314b": {**HOUSE, 4: "10 min ago"}, "Code.4811081f": {**HOUSE, 3: "2 h ago"},
         "Code.4dcd78b8": {**HOUSE, 3: "2 h ago"}, "Code.4f7b82d4": {**HOUSE, 3: "2 h ago"},
         "Code.4c04e989": HOUSE, "Code.eea0e0b8": HOUSE,
         "Code.055d9355": {2: "Alliance #110", 3: "eu"}, "Code.1177bc29": {1: "Alliance #110", 2: "eu"},
         "Code.59d90c1a": {1: "10 min ago"},
         "Code.a8a33079": {**HOUSE, 3: "10 min ago"}, "Code.7220cbbd": {**HOUSE, 3: "2 h ago"},
         "Code.127e3566": {1: "10 min ago"},
         # its window: a character it keeps things of (M.inject's PriceHeadDB has "Tester Harness")
         "Code.b289743d": {1: "Tester"}, "Code.a79175f4": {1: "Tester", 2: "7"}, "Code.92392f82": {1: "Tester"},
         "Code.3eb8b9f9": {2: "12g", 3: "2 h ago"},
         "Code.a031714d": {2: "none"},"Code.0b83f92b": {2: "||cffffffff||Hitem:5001||h[Quix]||h||r"}}


def templates(addon, ours=()):
    """[tpl] of each real template. ours: the keys with our Ukrainian (a one-word one fills the t slots)."""
    rows, _ = S.source(addon)
    word = next((en for k, en, *_ in rows if k in ours and re.fullmatch(r"[A-Z][a-z]{3,11}", en)), LINK)
    out = []
    text = {k: en for k, en, *_ in rows}
    SLOTS["Code.3eb8b9f9"][1] = text.get(ABOUT, NAME)
    for k, en, *_ in rows:
        if hashtext.is_template(en):
            letters = R.sorts(k, en)
            if k == TAIL:                      # never alone: fed as the addon glues it, after the count of the items
                en = text.get(FOOT, "%s").replace("%s", "7") + en
            one = tpl(k, en, {i: NAME for i, x in enumerate(letters, 1) if x == "f"},
                      {i: word for i, x in enumerate(letters, 1) if x == "t"})
            one["good"].update(SLOTS.get(k, {}))
            if k == NOPRICE:
                one["lists"], one["good"][1] = {1: ", "}, NAME
            out.append(one)
    return out


def parts(c, note=""):
    """(templates, translate, note) for halves.run. c None: the addon is not installed (a note)."""
    if c is None:
        return [], None, note or SKIP
    ns = c.H.ns.UADD_PriceHead
    c.lua.execute(f"""
        local RT = UADD.UALL
        RT.Item = function(en) if en == "{NAME}" then return "{lua_str('Квікс')}" end end
        RT.IsAvailable = function() return true end
        UADD.NameForget()
        HARNESS.ns.UADD_PriceHead.Words.Forget()
    """)
    W = ns.Words

    def tr(tp, t):
        out = W.Translate(lua_str(t))
        return t if out is None else _t(out)
    return templates(S.addon_dir(), {_t(k) for k in ns.PH.keys()}), tr, note
