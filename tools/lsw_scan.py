"""LayerSwap's shown texts in its Lua source: tools/fxpb_scan.py plus LayerSwap's own translate calls.

Since 1.14.80 LayerSwap draws its words through two calls of its own (top of LayerSwap.lua):
  * L(text[, variant]) gives the text back as it is while its locale table is empty. Each Locales/*.lua
    fills that table only on a client of its own language (GetLocale), so on our players' English
    client L changes nothing;
  * LF(text, ...) is L(text) with each {n} replaced by tostring of its n-th value.
So the lines on screen keep their old shape ("5 min"); only the source changed ("{1} min"). This scanner
reads L("x") and L("x", v) as the literal x, sent where the call's result goes, and every literal that
LF takes as its text (also each side of `cond and "a" or "b"`) as a template: a real % becomes %%, each
{n} a %s, in the order they stand (the shown line is the same; slot_map says which %s is which {n}).
A second copy of fxpb_scan is loaded (as tools/lsw_words.py does with fxpb_words), so ForeverXP Bar's
scanner stays as it is. Standard library only.
"""
import importlib.util
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import luatok  # noqa: E402

_spec = importlib.util.spec_from_file_location("_lsw_scan_base", HERE / "fxpb_scan.py")
C = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(C)

PLAIN, FILL = "L", "LF"
C.TR_CALLS = {PLAIN}            # L("x") inside a `..` join is the literal x
MARK = "lf>"                    # a literal LF fills: its sink starts with this until scan() is done
SLOT = re.compile(r"\{(\d+)\}")
Text = C.Text
_base_sink = C.sink_of


def _open_of(t, start):
    """The '(' of the call whose first argument holds t[start] (closed brackets on the way skipped)."""
    j = start - 1
    while j >= 0:
        k, v = t[j][0], t[j][1]
        if k == luatok.SYM and v in C.CLOSE:
            j = C.match_open(t, j) - 1
            continue
        if k == luatok.SYM and v == "(" and C.call_name(t, j):
            return j
        j -= 1
    return None


def sink_of(t, start, end):
    """fxpb_scan's sink, but through L and LF to where their result goes; LF's text gets MARK."""
    s = _base_sink(t, start, end)
    if s not in (f"call:{PLAIN}#1", f"call:{FILL}#1"):
        return s
    o = _open_of(t, start)
    if o is None:
        return s
    outer = sink_of(t, o - 1, C.match_close(t, o))
    return MARK + outer if s.startswith(f"call:{FILL}#") else outer


C.sink_of = sink_of


def lf_template(text, escaped=False):
    """LF's text as one of our templates: % -> %% (unless already escaped), {n} -> %s."""
    return SLOT.sub("%s", text if escaped else text.replace("%", "%%"))


def slot_map(en):
    """{n: position of its %s} for an LF text, or None when a {n} shows twice (no one place for it).
    Slots go by where they stand in the English: LF fills {n} with its n-th value, and a text may skip
    a number (one side of `cond and a or b` uses only {2})."""
    nums = SLOT.findall(en)
    return None if len(set(nums)) != len(nums) else {n: k for k, n in enumerate(nums, 1)}


def scan(text):
    """[Text] like fxpb_scan.scan, with L read through and LF's texts as templates."""
    out = []
    for it in C.scan(text):
        if it.sink.startswith(MARK):
            it.sink = it.sink[len(MARK):]
            if SLOT.search(it.text):        # with nothing to fill, LF shows its text as it is
                it.text, it.kind = lf_template(it.text, escaped=it.kind == "format"), "format"
        out.append(it)
    return out


def review_ukrainian(uk, texts):
    """Our Ukrainian by English, with review rows made before this scanner (EN "{1} min") moved onto the
    template it reads now ("%s min"). A {n} in such a row's UA becomes %s when the UA keeps the English
    order, else %k$s (k: where {n} stands in the English). A row already under the new English wins; a
    row whose UA names a {n} the English lacks, or an English with a {n} twice, is left out (stays empty)."""
    have = {en for _, en in texts}
    out = dict(uk)
    for en, ua in uk.items():
        if en in have or not SLOT.search(en):
            continue
        new, where = lf_template(en), slot_map(en)
        if new not in have or out.get(new) or where is None:
            continue
        nums = SLOT.findall(ua)
        if any(n not in where for n in nums):
            continue
        if [where[n] for n in nums] == list(range(1, len(where) + 1)):
            out[new] = SLOT.sub("%s", ua)
        else:
            out[new] = SLOT.sub(lambda m: "%" + str(where[m.group(1)]) + "$s", ua)
    return out


def fill_recipe(recipe, lits, tmpls, key):
    """("fill", tkey, pieces) of lsw_rules.JOINED as text, or None: the found template tkey with its slots
    filled in order by the pieces (a key: a found template or a literal; else the text as it is, "%s" too)."""
    import hashtext
    base = tmpls.get(recipe[1])
    vals = [tmpls.get(p) or (lits[p].replace("%", "%%") if p in lits else None) if key.fullmatch(p) else p
            for p in recipe[2]]
    if base is None or None in vals:
        return None
    out, k = [], 0
    for t in hashtext.tokens(base):
        out.append(t[1].replace("%", "%%") if t[0] == "lit" else (vals[k] if k < len(vals) else None))
        k += t[0] != "lit"
    return None if None in out or k != len(vals) else "".join(out)
