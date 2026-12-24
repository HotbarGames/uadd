"""Wuber's part of the half-translation check (halves_mods.wub runs it): its templates, read from the installed addon
(wub_source), what each slot holds from wub_rules.sorts, through the module's own words code: Wuber fills a line from
its key and values (W.Lf; a "context: text" key by W.Format(W.LC(...))), so the values are read back off the English
line and given to that call, with UADD_Wuber on. No English of Wuber is kept here."""
import re

import hashtext
import wub_rules as R
import wub_source as S
from halves import tpl
from halves_mods import NAME, SKIP, _t
from loader import lua_str

CALL = """function(key, ctx, text, ...)
    local W = Wuber
    -- what the addon does before it fills a slot with a word of its own: it reads the word from its table
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        if not v:find("^Quix") then local _ = W.L[v] end
    end
    if ctx then return W.Format(W.LC(ctx, text), ...) end
    return W.Lf(key, ...)
end"""


def templates(addon, contexts=()):
    """[tpl] of each real template; a "context: text" key has the text as its English (ctx: the context)."""
    rows, _ = S.source(addon)
    out = []
    for k, en, *_ in rows:
        if hashtext.is_template(en):
            letters = R.sorts(k, en)
            ctx, sep, text = en.partition(": ")
            ctx, text = (ctx, text) if sep and ctx in contexts else (None, en)
            out.append(tpl(k, text, {i: NAME for i, x in enumerate(letters, 1) if x == "f"}, {}, ctx=ctx))
    return out


def pattern(en):
    """The English template as a regex with one group a slot."""
    out = []
    for t in hashtext.tokens(en):
        out.append(re.escape(t[1]) if t[0] == "lit" else "(.*?)")
    return re.compile("".join(out), re.S)


def parts(c, note=""):
    """(templates, translate, note) for halves.run. c None: the addon is not installed (a note)."""
    if c is None:
        return [], None, note or SKIP
    call = c.lua.eval(CALL)
    contexts = {_t(k) for k in c.H.ns.UADD_Wuber.CONTEXTS.keys()}
    seen = {}

    def tr(tp, t):
        rx = seen.get(tp["en"])
        if rx is None:
            rx = seen[tp["en"]] = pattern(tp["en"])
        m = rx.fullmatch(t)
        if not m:
            return t
        ctx = tp["ctx"]
        head = (lua_str(ctx), lua_str(tp["en"])) if ctx else (None, None)
        out = call(lua_str(tp["en"]), *head, *[lua_str(g) for g in m.groups()])
        return t if out is None else _t(out)
    return templates(S.addon_dir(), contexts), tr, note
