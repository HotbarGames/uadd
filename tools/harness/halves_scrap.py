"""Scrap's part of the half-translation check (halves_mods.scrap runs it): the templates of the installed Scrap2
(scrap_source), what each slot holds from scrap_rules.SORTS, through the module's own Words.Translate. A t slot gets the
name of one of Scrap2's own tags as its code writes it, an n slot an item's name in its quality colour (the item route is
the flow's stub, here with the one name it is asked). No English of Scrap2 is kept here."""
import hashtext
import scrap_rules as R
import scrap_source as S
from halves import tpl
from halves_mods import NAME, SKIP, _t
from loader import lua_str, txt

ITEM = f"|cnIQ1:{NAME}|r"


def templates(tag):
    """[tpl] of each real template. tag: a name of a tag of Scrap2's own, as its code writes it."""
    addon, out = S.addon_dir(), []
    rows, _ = S.source(addon)
    main = S.read_locale(addon / S.PARTS["M"] / S.LOCALE, "M")
    for k, en, *_ in rows + [r for r in main if r[0] in R.STAY]:
        if hashtext.is_template(en):
            letters = R.SORTS.get(k, "")
            out.append(tpl(k, en, {i: NAME for i, x in enumerate(letters, 1) if x == "f"},
                           {i: tag if x == "t" else ITEM for i, x in enumerate(letters, 1) if x in "tn"}))
    return out


def parts(c, note=""):
    """(templates, translate, note) for halves.run. c None: the addon is not installed (a note)."""
    if c is None:
        return [], None, note or SKIP
    W = c.H.ns.UADD_Scrap.Words
    c.lua.execute(f"""
        local RT = UADD.UALL
        local was = RT.Item
        RT.Item = function(en) if en == "{NAME}" then return "{lua_str('Квікс')}" end return was(en) end
        HARNESS.ns.UADD_Scrap.Words.Forget()
    """)

    def tr(tp, t):
        out = W.Translate(lua_str(t))
        out = out[0] if isinstance(out, tuple) else out              # ours, and "a name is not known yet"
        return t if out is None else _t(out)
    return templates(txt(c.lua.eval("Scrap2:GetTagName(5)"))), tr, note
