"""EllesmereUI's part of the half-translation check (halves_mods.eui runs it): its templates, read from the installed addon
(eui_source), what each slot holds from eui_rules.SORTS, through EllesmereUI.Lf as the addon calls it: the English
template and its values (the module's wrapper, on the stand-in engine of tools/harness/eui). No English of EllesmereUI
is kept here. The values are cut from the filled text the check makes; a template with a named place is skipped.
A template that stays English with fitting values goes in halves_cover.UNFIT with a reason."""
import re

import hashtext
import eui_rules as R
import eui_source as S
from halves import tpl
from halves_mods import NAME, SKIP, _t
from loader import lua_str

LINK = "|cff1eff00|Hitem:6948::::::::|h[Quix]|h|r"
CONV = {"d": int, "f": float, "x": lambda v: int(v, 16), "x2": lambda v: int(v, 16)}
GROUP = {"d": r"(-?\d+)", "f": r"(-?\d+(?:\.\d+)?)", "x": r"([0-9a-fA-F]+)", "x2": r"([0-9a-fA-F]+)"}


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


def values(en, text):
    """The values the addon passes to Lf for the filled text: a list in slot order, or None (not cut)."""
    toks, rx, refs = hashtext.tokens(en), "", []
    for t in toks:
        if t[0] == "lit":
            rx += re.escape(t[1])
        elif t[2][0] != "arg":
            return None
        else:
            rx += GROUP.get(t[1], "(.*?)")
            refs.append((t[2][1], t[1]))
    m = re.fullmatch(rx, text, re.S)
    if not m:
        return None
    out = {}
    for (n, kind), v in zip(refs, m.groups()):
        out[n] = CONV[kind](v) if kind in CONV else v
    return [out.get(i) for i in range(1, max(out, default=0) + 1)]


def parts(c, note=""):
    """(templates, translate, note) for halves.run. c None: the addon is not installed (a note)."""
    if c is None:
        return [], None, note or SKIP
    ns = c.H.ns.UADD_EllesmereUI
    M = c.H.eui

    def tr(tp, t):
        vals = values(tp["en"], t)
        if vals is None:
            return t
        args = [lua_str(v) if isinstance(v, str) else v for v in vals]
        out = M.lf(lua_str(tp["en"]), *args)
        if out is None or _t(out) == _t(M.fmt(lua_str(tp["en"]), *args)):
            return t               # the English template with its values (a "7.5" a %.2f writes as "7.50"): English
        return _t(out)
    ours = {_t(k) for k in ns.EUI.keys()}
    tps = templates(S.addon_dir(), ours)
    if not any(tp["id"] in ours for tp in tps):     # as AutoPotion's: nothing of ours to check yet
        return [], None, "skipped: data/text*.lua has no Ukrainian for its templates yet"
    left = sum(tp["id"] not in ours for tp in tps)  # no Ukrainian yet (later batches): whole English, no half
    note = (note + "; " if note else "") + f"{left} templates with no Ukrainian yet left out"
    return [tp for tp in tps if tp["id"] in ours], tr, note
