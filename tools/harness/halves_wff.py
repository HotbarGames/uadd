"""WoW Forever Fitness's part of the half-translation check (halves_mods.wff runs it): its templates, read from the installed addon
(wff_source), what each slot holds from wff_rules.SORTS, through the module's own path. No English of
WoW Forever Fitness is kept here.
Fed as the addon makes them: a print with its "[WFF]" prefix goes through Chat.lua's print path (its keys hold the prefix);
a t slot inside a line is also fed "" (the addon glues "" there), under the same id, so it must fit that way too."""
import re

import hashtext
import wff_rules as R
import wff_source as S
from halves import _bare, tpl
from halves_mods import NAME, SKIP, _t
from loader import lua_str

LINK = "|cff1eff00|Hitem:6948::::::::|h[Quix]|h|r"
PRE = re.compile(r"\|c[fF]{2}[0-9a-fA-F]{6}\[WFF\]\|r ")


def _mid_t(en, letters):
    """Slots (1-based) holding our text with words of the line on both sides of them."""
    toks = hashtext.tokens(en)
    at = [i for i, t in enumerate(toks) if t[0] == "slot"]
    return [k for k, i in enumerate(at, 1) if k <= len(letters) and letters[k - 1] == "t"
            and not all(t[0] == "slot" or _bare(t[1]) for t in toks[:i])
            and not all(t[0] == "slot" or _bare(t[1]) for t in toks[i + 1:])]


def templates(addon, ours=()):
    """[tpl] of each real template. ours: the keys with our Ukrainian (a one-word one fills the t slots)."""
    rows, _ = S.source(addon)
    word = next((en for k, en, *_ in rows if k in ours and re.fullmatch(r"[A-Z][a-z]{3,11}", en)), LINK)
    out = []
    for k, en, *_ in rows:
        if hashtext.is_template(en):
            letters = R.sorts(k, en)
            free = {i: NAME for i, x in enumerate(letters, 1) if x == "f"}
            good = {i: word if x == "t" else "s" for i, x in enumerate(letters, 1) if x in ("t", "p")}     # p: its plural "s"
            out.append(tpl(k, en, free, good))
            mid = _mid_t(en, letters)
            if mid:
                out.append(tpl(k, en, free, {i: "" if i in mid else w for i, w in good.items()}))
    return out


def parts(c, note=""):
    """(templates, translate, note) for halves.run. c None: the addon is not installed (a note)."""
    if c is None:
        return [], None, note or SKIP
    ns = c.H.ns.UADD_WoWForeverFitness
    W = ns.Words

    def tr(tp, t):
        out = ns.Chat.Line(lua_str(t)) if PRE.match(t) else W.Translate(lua_str(t))
        return t if out is None else _t(out)
    return templates(S.addon_dir(), {_t(k) for k in ns.WFF.keys()}), tr, note
