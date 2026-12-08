"""TellMeWhen's part of the half-translation check (halves_mods.tmw runs it): its templates, read from the installed addon
(tmw_source), what each slot holds from tmw_rules.SORTS. Each filled text is sent back through the addon's own call,
L[key]:format(...) (M.fmt in flow_tmw.lua, on the client with the installed locale and the module's real data), so the
answer is what the player would see. No English of TellMeWhen is kept here. c None: the addon is not installed."""
import re

import halves
import halves_cover
import halves_shapes
import hashtext
import tmw_rules as R
import tmw_source as S
from halves import tpl
from halves_mods import NAME, SKIP, _t

LINK = "|cff1eff00|Hitem:6948::::::::|h[Quix]|h|r"


def templates(addon, ours=()):
    """[tpl] of each real template. ours: the keys with our Ukrainian (a one-word one fills the t slots)."""
    rows, _ = S.source(addon)
    word = next((en for k, en, *_ in rows if k in ours and re.fullmatch(r"[A-Z][a-z]{3,11}", en)), LINK)
    out = []
    for k, en, *_ in rows:
        if hashtext.is_template(en):
            letters = R.sorts(k, en)
            # f: a name; v: a number in a %s; t: our word (the addon puts its own L word there: never other English)
            out.append(tpl(k, en, {i: {"f": NAME, "v": "7", "t": word}[x] for i, x in enumerate(letters, 1) if x in "fvt"}))
    return out


def _arg(kind, v):
    if kind == "d":
        m = re.search(r"-?\d+", v)
        return int(m[0]) if m else 0
    if kind == "f":
        m = re.search(r"-?\d+(\.\d+)?", v)
        return float(m[0]) if m else 0.0
    return v


def parts(c, note=""):
    """(templates, translate, note) for halves.run."""
    if c is None:
        return [], None, note or SKIP
    M = c.H.tmw

    def tr(tp, t):
        vals = halves_shapes.parts(tp["en"], t)
        if vals is None:
            return t
        try:
            out = M.fmt(tp["id"], *[_arg(k, v) for k, v in zip(halves_cover.kinds(tp["en"]), vals)])
        except Exception:  # noqa: BLE001
            return t
        return t if out is None else _t(out.replace("\r", ""))     # the row's English has no \r (tmw_source drops it)
    tps = templates(S.addon_dir(), {k for k in getattr(R, "SORTS", {})})
    # A slot of a game name (n) or English units (u): the line stays English by design, so it is a known gap (UNFIT).
    gap = "a slot holds a game name or English units: the whole line stays English by design"
    halves_cover.UNFIT["UADD_TellMeWhen"] = {}
    for tp in tps:
        if re.search("[nu]", "".join(R.sorts(tp["id"], tp["en"]))):
            g = halves.good_text(tp)
            if not any(o != g for o in halves._outs(tr(tp, g))):
                halves_cover.UNFIT["UADD_TellMeWhen"][tp["id"]] = gap
    return tps, tr, note
