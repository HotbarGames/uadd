"""Liminal Passage's part of the half-translation check (halves_mods.lim runs it): its templates, read from the installed addon
(lim_source), what each slot holds from lim_rules.SORTS, through the module's own Words.Translate. No English of
Liminal Passage is kept here."""
import re

import hashtext
import lim_rules as R
import lim_source as S
from halves import tpl
from halves_mods import NAME, SKIP, _t
from loader import lua_str

LINK = "|cff1eff00|Hitem:6948::::::::|h[Quix]|h|r"
# S14 and both S16 keys: the f slot holds the /who query as the addon builds it, never a plain name.
ZONE = "Quixton"        # the one zone name the check's NameText stub knows (parts)
QUERY = {"Code.c7b86f3b": '"Quix" 1-60', "Code.546bf65c": 'z-"Quix" 1-60', "Code.1cdca951": '"Quix" 1-60'}


def templates(addon, ours=()):
    """[tpl] of each real template. ours: the keys with our Ukrainian (a one-word one fills the t slots)."""
    rows, _ = S.source(addon)
    word = next((en for k, en, *_ in rows if k in ours and re.fullmatch(r"[A-Z][a-z]{3,11}", en)), LINK)
    out = []
    for k, en, *_ in rows:
        if hashtext.is_template(en):
            letters = R.sorts(k, en)
            free = {i: NAME for i, x in enumerate(letters, 1) if x == "f"}
            good = {i: word for i, x in enumerate(letters, 1) if x == "t"}
            if k in QUERY:                 # the /who query is always a quoted search as the addon builds it
                good.update({i: QUERY[k] for i in free})
                good.update({i: ZONE for i, x in enumerate(letters, 1) if x == "n"})
                free = {}
            out.append(tpl(k, en, free, good))
    return out


def parts(c, note=""):
    """(templates, translate, note) for halves.run. c None: the addon is not installed (a note)."""
    if c is None:
        return [], None, note or SKIP
    ns = c.H.ns.UADD_LiminalPassage
    W = ns.Words
    c.lua.execute('local was = UADD.NameText UADD.NameText = function(en, ...) '
                  'if en == "' + ZONE + '" then return "\\208\\154\\208\\178\\209\\150\\208\\186\\209\\129" end return was(en, ...) end')

    def tr(tp, t):
        out = W.Translate(lua_str(t))
        return t if out is None else _t(out)
    try:
        tps = templates(S.addon_dir(), {_t(k) for k in ns.LIM.keys()})
    except SystemExit as e:            # lim_rules not ready (batches): a note, not a crash
        return [], None, f"lim_rules not ready: {e}"
    return tps, tr, note
