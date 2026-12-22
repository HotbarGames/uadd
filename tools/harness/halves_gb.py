"""Glowing Bars's part of the half-translation check (halves_mods.gb runs it): its templates, read from the installed addon
(gb_source), what each slot holds from gb_rules.SORTS, through the module's own Words.Translate. No English of
Glowing Bars is kept here."""
import re

import hashtext
import gb_rules as R
import gb_source as S
from halves import tpl
from halves_mods import NAME, SKIP, _t
from loader import lua_str

LINK = "|cff1eff00|Hitem:6948::::::::|h[Quix]|h|r"
# What the addon really puts in a template's `t` slot, by the row it reads (a hash: no English here), so the feed is
# the line it builds: a rule condition's word (describeType: COND_MY_HEALTH for the percent ones, COND_MY_RAGE for
# power, COND_COMBO_POINTS), a tab's title (DefaultsQuestion.open: HDR_COOLDOWN_MANAGER, two words).
T_SLOT = {
    "Code.33fa8569": "Code.3fe2f641", "Code.48418644": "Code.3fe2f641",
    "Code.661254bf": "Code.47c7552a", "Code.99ec35da": "Code.47c7552a",
    "Code.12644974": "Code.68d29cb2", "Code.a25cb9d9": "Code.68d29cb2",
    "Code.02f36f02": "Code.6303d7a5",
}


def templates(addon, ours=()):
    """[tpl] of each real template. ours: the keys with our Ukrainian (T_SLOT's row, else a one-word one, fills the
    t slots)."""
    rows, _ = S.source(addon)
    word = next((en for k, en, *_ in rows if k in ours and re.fullmatch(r"[A-Z][a-z]{3,11}", en)), LINK)
    by_key = {k: en for k, en, *_ in rows}
    out = []
    for k, en, *_ in rows:
        if hashtext.is_template(en):
            letters = R.sorts(k, en)
            fill = by_key.get(T_SLOT.get(k), word)
            out.append(tpl(k, en, {i: NAME for i, x in enumerate(letters, 1) if x == "f"},
                           {i: fill for i, x in enumerate(letters, 1) if x == "t"}))
    return out


WORD = "Слово"                  # made-up Ukrainian for a type word with none yet (so the shapes are tested before data lands)
COLOUR = "|cffff8800"


def notice_rows(addon):
    """[(key, en)] of the type words an on-screen line starts with (its note says so) and the running-low word."""
    rows, _ = S.source(addon)
    out = [(r[0], r[1]) for r in rows if "on-screen notice" in r[4] and ("head of" in r[4] or r[4].startswith("TEXT_LOW"))]
    return out[:3] + [x for x in out[3:] if x[1] == "Running low"]


def notice_shapes(addon):
    """The lines the module glues on screen (lead decision 8; Notice.lua): `<type>: <name>`, `<low>: <name> (<n>)`, a
    one-line-per-type row (a later run is a bare name), each a coloured run. Names are routed (made-up English finds no
    Ukrainian: the whole line stays English); NAME is the one name the stubs know."""
    out = []
    for k, en in notice_rows(addon):
        if en == "Running low":
            out.append(tpl("notice:" + k + ":low", f"{COLOUR}{en}: %s (%d)|r", {}, {1: NAME}))
        else:
            out.append(tpl("notice:" + k + ":type", f"{COLOUR}{en}: %s|r", {}, {1: NAME}))
            out.append(tpl("notice:" + k + ":row", f"{COLOUR}{en}: %s,|r |cff00ff00%s|r", {}, {1: NAME, 2: NAME}))
    return out


def stub(c, rows):
    """Names through the core routes as the module reads them: NAME has an answer, a made-up English none; each type
    word with no Ukrainian gets a made-up one (the data may not have landed)."""
    ns = c.H.ns.UADD_GlowingBars
    keys = ",".join(f'"{k}"' for k, _ in rows)
    c.lua.execute(f"""
        local RT, GB = UADD.UALL, HARNESS.ns.UADD_GlowingBars.GB
        RT.Item = function(en) if en == "{NAME}" then return "{lua_str('Квікс')}" end end
        RT.Spell = RT.Item
        RT.IsAvailable = function() return true end
        UADD.NameForget()
        for _, k in ipairs({{{keys}}}) do if GB[k] == nil then GB[k] = "{lua_str(WORD)}" end end
        HARNESS.ns.UADD_GlowingBars.Words.Forget()
    """)
    return ns


def parts(c, note=""):
    """(templates, translate, note) for halves.run. c None: the addon is not installed (a note). Real templates through
    Words.Translate; the notice ones (R.ROUTED and the shapes) as a coloured line through ns.Notice.Line."""
    if c is None:
        return [], None, note or SKIP
    addon = S.addon_dir()
    rows = notice_rows(addon)
    ns = stub(c, rows)
    W = ns.Words

    def tr(tp, t):
        if tp["id"] in R.ROUTED or str(tp["id"]).startswith("notice:"):
            wrap = not t.startswith("|c")
            out = ns.Notice.Line(lua_str(COLOUR + t + "|r" if wrap else t))
            if out is None:
                return t
            out = _t(out)
            return out[len(COLOUR):-2] if wrap else out
        out = W.Translate(lua_str(t))
        return t if out is None else _t(out)
    tps = templates(addon, {_t(k) for k in ns.GB.keys()})
    for tp in tps:
        if tp["id"] in R.ROUTED:
            letters = R.sorts(tp["id"], tp["en"])
            tp["good"].update({i: NAME for i, x in enumerate(letters, 1) if x == "n"})
            if tp["id"] == "Code.b2386866":
                tp["lists"] = {2: ", "}              # the party's players (free names) joined with ", "
    return tps + notice_shapes(addon), tr, note
