"""BigWigs's part of the half-translation check (halves_mods.bw runs it): its templates, read from the installed addon
(bw_source), what each slot holds from bw_rules.SORTS, through the module's own Words.Translate. No English of
BigWigs is kept here."""
import re

import hashtext
import bw_rules as R
import bw_source as S
from halves import tpl
from halves_mods import NAME, SKIP, _t
from loader import lua_str

LINK = "|cff1eff00|Hitem:6948::::::::|h[Quix]|h|r"
WRAP = ("|T136116:0|t |cffff7f3f", "|r")


def templates(addon, ours=()):
    """[tpl] of each real template. ours: the keys with our Ukrainian (a one-word one fills the t slots)."""
    rows, _ = S.source(addon)
    word = next((en for k, en, *_ in rows if k in ours and re.fullmatch(r"[A-Z][a-z]{3,11}", en)), LINK)
    out = []
    for k, en, *_ in rows:
        if hashtext.is_template(en):
            letters = R.sorts(k, en)
            out.append(tpl(k, en, {i: NAME for i, x in enumerate(letters, 1) if x == "f"},
                           {i: word for i, x in enumerate(letters, 1) if x == "t"}))
    return out


def parts(c, note=""):
    """(templates, translate, note) for halves.run. c None: the addon is not installed (a note)."""
    if c is None:
        return [], None, note or SKIP
    ns = c.H.ns.UADD_BigWigs
    W = ns.Words

    def tr(tp, t):
        """Two outputs: the text as it is (Translate), and wrapped as BigWigs draws some (an icon before it, one colour
        around it: emphasized messages, bars) through W.Text, whose Peel path then asks the bare text."""
        out = W.Translate(lua_str(t))
        wrapped = W.Text(lua_str(WRAP[0] + t + WRAP[1]))
        return [t if out is None else _t(out), t if wrapped is None else _t(wrapped)]
    return templates(S.addon_dir(), {_t(k) for k in ns.BW.keys()}), tr, note
