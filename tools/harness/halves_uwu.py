"""Forever UwU's part of the half-translation check (halves_mods.uwu runs it): its templates, read from the installed addon
(uwu_source), what each slot holds from uwu_rules.SORTS, through the module's own Words.Translate. No English of
Forever UwU is kept here. Slot letters: p an ending the Ukrainian has no slot for (fed the real "s"), f a free name."""
import re

import hashtext
import uwu_rules as R
import uwu_source as S
from halves import tpl
from halves_mods import NAME, SKIP, _t
from loader import lua_str

LINK = "|cff1eff00|Hitem:6948::::::::|h[Quix]|h|r"


def templates(addon, ours=()):
    """[tpl] of each real template. ours: the keys with our Ukrainian (a one-word one fills the t slots)."""
    rows, _ = S.source(addon)
    word = next((en for k, en, *_ in rows if k in ours and re.fullmatch(r"[A-Z][a-z]{3,11}", en)), LINK)
    out = []
    for k, en, *_ in rows:
        if hashtext.is_template(en):
            letters = R.sorts(k, en)
            # f: a free name kept as it is. p: the English plural ending ("s"), a blank slot: the Ukrainian has no slot
            # for it (a {one|few|many} after the number instead), so it is fed the real ending, never a made-up name.
            free = {i: NAME for i, x in enumerate(letters, 1) if x == "f"}
            free.update({i: "s" for i, x in enumerate(letters, 1) if x == "p"})
            out.append(tpl(k, en, free, {i: word for i, x in enumerate(letters, 1) if x == "t"},
                           blank={i for i, x in enumerate(letters, 1) if x == "p"}))
    return out


def parts(c, note=""):
    """(templates, translate, note) for halves.run. c None: the addon is not installed (a note)."""
    if c is None:
        return [], None, note or SKIP
    ns = c.H.ns.UADD_ForeverUwU
    W = ns.Words

    def tr(tp, t):
        out = W.Translate(lua_str(t))
        return t if out is None else _t(out)
    return templates(S.addon_dir(), {_t(k) for k in ns.UWU.keys()}), tr, note
