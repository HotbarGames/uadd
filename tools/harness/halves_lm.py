"""Leatrix Maps's part of the half-translation check (halves_mods.lm runs it): its templates, read from the installed addon
(lm_source), what each slot holds from lm_rules.SORTS, through the module's own Words.Translate. No English of
Leatrix Maps is kept here.

Its only templates today hold one number each (the three "%d places" lines, sort v, a plural after the number).
halves.py fills only text slots, so a number slot is opened here: it gets the made-up English where the number goes
(the module must leave that whole line English, never a Ukrainian line with English in it), and a number ("7") as
its fitting value (the module must give its Ukrainian then)."""
import re

import hashtext
import lm_rules as R
import lm_source as S
from halves import VALUE, fill, tpl
from halves_mods import NAME, SKIP, _t
from loader import lua_str

LINK = "|cff1eff00|Hitem:6948::::::::|h[Quix]|h|r"
NUMBER = ("d", "f")


def opened(en):
    """en with each number slot written as a text slot ("%s"), and {slot: a number} for it; (en, {}) when it has none."""
    kinds = [t[1] for t in hashtext.tokens(en) if t[0] == "slot"]
    if "%%" in en or not any(k in NUMBER for k in kinds):
        return en, {}
    raw = re.findall(r"%(?:\d+\$)?[-+ #0]*\d*(?:\.\d+)?[a-zA-Z]", en)
    if len(raw) != len(kinds):
        return en, {}
    out = fill(en, lambda k, kind: "%s" if kind in NUMBER else raw[k - 1])
    return out, {i: VALUE[k] for i, k in enumerate(kinds, 1) if k in NUMBER}


def templates(addon, ours=()):
    """[tpl] of each real template. ours: the keys with our Ukrainian (a one-word one fills the t slots)."""
    rows, _ = S.source(addon)
    word = next((en for k, en, *_ in rows if k in ours and re.fullmatch(r"[A-Z][a-z]{3,11}", en)), LINK)
    out = []
    for k, en, *_ in rows:
        if hashtext.is_template(en):
            letters = R.sorts(k, en)
            good = {i: word for i, x in enumerate(letters, 1) if x == "t"}
            en2, numbers = opened(en)
            good.update(numbers)
            out.append(tpl(k, en2, {i: NAME for i, x in enumerate(letters, 1) if x == "f"}, good))
    return out


def parts(c, note=""):
    """(templates, translate, note) for halves.run. c None: the addon is not installed (a note)."""
    if c is None:
        return [], None, note or SKIP
    ns = c.H.ns.UADD_LeatrixMaps
    W = ns.Words

    def tr(tp, t):
        out = W.Translate(lua_str(t))
        return t if out is None else _t(out)
    return templates(S.addon_dir(), {_t(k) for k in ns.LM.keys()}), tr, note
