"""Shortest Path Forever's part of the half-translation check (halves_mods.spf runs it): its templates, read from the installed addon
(spf_source), what each slot holds from spf_rules.SORTS, through the module's own Words.Translate. No English of
Shortest Path Forever is kept here. Slot kinds: spf_rules.SORTS (f a free name, t our text, the rest a value or a game name that
stays as the module's rules say). A template with no Ukrainian is an UNFIT entry in halves_cover.py, with a reason."""
import re

import hashtext
import spf_rules as R
import spf_source as S
from halves import tpl
from halves_mods import NAME, SKIP, _t
from loader import lua_str

LINK = "|cff1eff00|Hitem:6948::::::::|h[Quix]|h|r"


def templates(addon, ours=()):
    """[tpl] of each real template. ours: the keys with our Ukrainian (a one-word one fills the t slots)."""
    rows, _ = S.source(addon)
    word = next((en for k, en, *_ in rows if k in ours and re.fullmatch(r"[A-Z][a-z]{3,11}", en)), None) or \
        next((en for k, en, *_ in rows if k in ours and re.fullmatch(r"[A-Z][A-Za-z]+( [A-Za-z]+){0,2}", en)), LINK)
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
    ns = c.H.ns.UADD_ShortestPathForever
    W, J = ns.Words, ns.Journey

    def tr(tp, t):
        # its windows' reader (Words.lua), then its tracker section's (Journey.lua: the step rows, their brackets)
        out = W.Translate(lua_str(t))
        if out is None:
            out = J.Translate(lua_str(t))
        return t if out is None else _t(out)
    return templates(S.addon_dir(), {_t(k) for k in ns.SPF.keys()}), tr, note
