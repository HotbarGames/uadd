"""Flight Path Fitness's part of the half-translation check (halves_mods.fpf runs it): its templates, read from the installed addon
(fpf_source), what each slot holds from fpf_rules.SORTS, through the module's own Words.Translate. No English of
Flight Path Fitness is kept here. A template with no Ukrainian is an UNFIT entry in halves_unfit.py with its reason (the lead's file)."""
import re

import hashtext
import fpf_rules as R
import fpf_source as S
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
            out.append(tpl(k, en, {i: NAME for i, x in enumerate(letters, 1) if x == "f"},
                           {i: word for i, x in enumerate(letters, 1) if x == "t"}))
    return out


def pieces(addon, ours=(), fits=None, limit=14):
    """[tpl]: the addon glues text with `..` (no %s templates), so each real piece that ends in ": " or " " is taken as a
    template "<piece>%s" with a number slot, the shape the addon really builds ("<label>: <value>"). Made-up English in the
    slot must keep the line English; a number must give ours (fits: translate(text) -> text it is run through)."""
    rows, _ = S.source(addon)
    out = []
    for k, en, *_ in rows:
        if k not in ours or hashtext.is_template(en) or "%" in en or not re.search(r"[A-Za-z].*(: | )$", en):
            continue
        t = tpl("glue." + k, en + "%s", {}, {1: "7"})
        if fits is None or fits(t):
            out.append(t)
        if len(out) >= limit:
            break
    return out


def parts(c, note=""):
    """(templates, translate, note) for halves.run. c None: the addon is not installed (a note)."""
    if c is None:
        return [], None, note or SKIP
    ns = c.H.ns.UADD_FlightPathFitness
    W = ns.Words

    def tr(tp, t):
        out = W.Translate(lua_str(t))
        return t if out is None else _t(out)
    ours = {_t(k) for k in ns.FPF.keys()}

    def fits(tp):
        t = tp["en"].replace("%s", "7")
        return tr(tp, t) != t
    return templates(S.addon_dir(), ours) + pieces(S.addon_dir(), ours, fits), tr, note
