"""Part of flow_lsw.py (game A): LayerSwap's own L and LF (1.14.80 and up), run from the pinned addon as the
English client runs them (docs/LESSONS10.md, lesson 82).

  * "lf 1": our module never sets LayerSwapLocale (after on, off, the hold key and combat in flow_lsw_mixed);
    LayerSwap reads it once at load, so a table there would change its English for every player.
  * "lf 2": each Locales/*.lua its TOC lists, run on this English client, leaves LayerSwapLocale nil (so L
    gives each text back as it is); the same file on its own client fills it (the run is real).
  * "lf 3": each text the pin's LF fills (each side of `cond and a or b`, an L inside it too), run through its
    own L and LF with made-up numbers, is one of the texts make_lsw_data.py finds (tools/lsw_scan.py), or one
    it leaves out for having no word.
  * "lf 4": that line through our Words.Text: data/words.lua has its Ukrainian -> Ukrainian with no English
    word of it left; it has none -> whole English (nil) or whole Ukrainian by its parts.
The pin's code and English are read at test time and never kept here. Without the pin: a named skip.

`python3 tools/harness/flow_lsw.py --prove` also runs prove(): each cut must fail its step.
"""
import os
import re
import sys

import halves
import loader
import session
from loader import lua_str, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import hashtext  # noqa: E402
import luatok  # noqa: E402

BLOCK = re.compile(r"^local L, LF\n(do\n.*?\n)end\n", re.S | re.M)
CYR = re.compile("[Ѐ-ӿ]")


def _pin():
    import make_lsw_data
    d = make_lsw_data.addon_dir()
    return d if make_lsw_data.have_addon() else None


def _locales(d):
    """[(code, path)] of the Locales/*.lua its TOC loads, in order."""
    toc = luatok.read(d / "LayerSwap.toc")
    return [(m.group(1), d / "Locales" / (m.group(1) + ".lua"))
            for m in re.finditer(r"^Locales[\\/](\w+)\.lua\s*$", toc, re.M)]


def lf_calls(text):
    """[(line, text as written)] of each string LF takes as its text: every string inside its first argument."""
    t = [x for x in luatok.tokens(text)]
    out = []
    for i in range(len(t) - 1):
        if not (t[i][0] == luatok.NAME and t[i][1] == "LF" and t[i + 1][1] == "("):
            continue
        if i and t[i - 1][1] == "function":
            continue                                   # its own definition
        depth = 0
        for k in range(i + 1, len(t)):
            kind, v = t[k][0], t[k][1]
            if kind == luatok.STR:
                if depth >= 1:
                    out.append((t[k][2], v))
                continue
            if v in ("(", "{", "["):
                depth += 1
            elif v in (")", "}", "]"):
                depth -= 1
                if depth == 0:
                    break
            elif v == "," and depth == 1:
                break
    return out


def _pattern(en):
    """A regex for the line a found text shows: its own words, any value in each slot."""
    out = []
    for p in hashtext.tokens(en):
        out.append(re.escape(p[1]) if p[0] == "lit" else "(.*?)")
    return re.compile("".join(out) + r"\Z", re.S)


def data():
    with open(os.path.join(session.REPO, "UADD_LayerSwap", "data", "words.lua"), encoding="utf-8") as f:
        return f.read()


def _english(t):
    return set(re.findall(r"[A-Za-z]{3,}", re.sub(r"\|c[0-9a-fA-F]{8}|\|r", "", t)))


def checks(check, c, M):
    import lsw_words
    import make_lsw_data
    g = c.lua.globals()
    check("lf 1: our module never sets LayerSwapLocale", c.lua.eval("rawget(_G, 'LayerSwapLocale')") is None,
          "a table is there")
    d = _pin()
    if d is None:
        return check("lf: LayerSwap's L and LF (pinned LayerSwap not there: skipped)", True, "")
    run = c.lua.eval("function(code, name) local f, e = loadstring(code, name) if not f then return e end f() end")
    real = g.GetLocale
    bad, filled = [], 0
    for code, path in _locales(d):
        err = run(loader.read_text(str(path)), "@" + path.name)
        if err or c.lua.eval("rawget(_G, 'LayerSwapLocale')") is not None:
            bad.append((code, err and txt(err)))
        g.GetLocale = c.lua.eval(f"function() return '{code}' end")
        run(loader.read_text(str(path)), "@" + path.name)
        filled += c.lua.eval("type(rawget(_G, 'LayerSwapLocale')) == 'table'")
        g.GetLocale = real
        c.lua.execute("LayerSwapLocale = nil")
    n = len(_locales(d))
    check(f"lf 2: its {n} locale files leave LayerSwapLocale nil on the English client",
          n and not bad and filled == n, (bad[:3], f"filled on their own client: {filled}/{n}"))

    src = luatok.read(d / make_lsw_data.MAIN)
    m = BLOCK.search(src.replace("\r\n", "\n"))
    if not m:
        return check("lf 3: the pin's L and LF are there", False, "no `local L, LF` block in LayerSwap.lua")
    L, LF = c.lua.execute(lua_str("local L, LF\n" + m.group(1) + "end\nreturn L, LF"))
    kept, skipped = make_lsw_data.collect()
    found = make_lsw_data.texts(kept)
    # with the texts left out for having no word ("%s h"): shown, nothing to translate
    seen = [en for _, en in found] + [it.text for why, it, _ in skipped if why == "nowords"]
    # the most words first, so a text that is nearly all slots never wins over the real one
    pats = sorted(((en, _pattern(en)) for en in seen), key=lambda x: -len(re.sub(r"%.", "", x[0])))
    uk = {en: v for en, v in lsw_words.ukrainian(found, data()).items() if v}
    miss, wrong, tr = [], [], 0
    for line, raw in lf_calls(src):
        raw = make_lsw_data.utf8(raw)
        nums = [int(x) for x in re.findall(r"\{(\d+)\}", raw)]
        if not nums:
            continue
        vals = [str(3 + 2 * i) for i in range(max(nums))]
        shown = txt(LF(lua_str(raw), *[lua_str(v) for v in vals]))
        hit = next((en for en, p in pats if p.match(shown)), None)
        if hit is None:
            miss.append((line, shown[:60]))
            continue
        got = M.uk(lua_str(shown))
        got = txt(got) if got is not None else None
        left = _english(got or "") & (_english(hit) - _english(uk.get(hit, "")))
        if hit in uk:
            tr += 1
            if got is None or not CYR.search(got) or left:
                wrong.append((line, shown[:50], got and got[:50], sorted(left)[:3]))
        elif got is not None and (not CYR.search(got) or left):
            wrong.append((line, shown[:50], got[:50], sorted(left)[:3]))
    n = len(lf_calls(src))
    # a found text still in the {1} form is one no English client ever shows (dead data, a missed line)
    raw_left = sorted(hashtext.key(en) for _, en in found if re.search(r"\{\d+\}", en))
    check(f"lf 3: every line its own LF shows is a text we find ({n}), none kept in the {{1}} form",
          n > 50 and not miss and not raw_left, (miss[:3], raw_left[:3]))
    check(f"lf 4: those lines through our words: Ukrainian where we have it ({tr}), else whole English",
          not wrong, wrong[:3])


def _patch(mod, name, value):
    old = getattr(mod, name)
    setattr(mod, name, value)
    return lambda: setattr(mod, name, old)


def _serve(rel, old, new):
    """loader.read_text serving UADD_LayerSwap/<rel> with `old` replaced by `new` (the file is never changed)."""
    plain = loader.read_text
    want = "/UADD_LayerSwap/" + rel

    def read(path):
        text = plain(path)
        if path.replace("\\", "/").endswith(want):
            assert text.count(lua_str(old)) == 1, (rel, old)
            return text.replace(lua_str(old), lua_str(new))
        return text
    loader.read_text = read
    return lambda: setattr(loader, "read_text", plain)


def _cuts():
    import lsw_scan
    return [("late panel", "birth", lambda: _serve("Screen.lua", "maybe[parent], rootsStale, ours = true, true, true",
                                                  "ours = false")),
            ("panel heading", "search", lambda: _serve("Screen.lua", "        U.SafeCall(Search)\n", "")),
            ("late panel", "any frame", lambda: _serve("Screen.lua", "    return Has(f, \"swapButton\") and Has(f, \"hostButton\") and Has(f, \"lineButton\") and Bare(f)",
                                                      "    return Bare(f)")),
            ("lf 1", "sets locale", lambda: _serve("Module.lua", "local TARGET = \"LayerSwap\"\n",
                                                   "local TARGET = \"LayerSwap\"\nLayerSwapLocale = {}\n")),
            ("lf 3", "no {n} slots", lambda: _patch(lsw_scan, "lf_template", lambda text, escaped=False: text)),
            ("lf 3", "no LF read", lambda: _patch(lsw_scan, "FILL", "\0")),
            ("lf 3", "no L(text, n) read", lambda: _patch(lsw_scan, "PLAIN", "\0"))]


def prove(run_checks):
    """Each cut above must fail its step; returns how many did not."""
    bad = 0
    for step, name, cut in _cuts():
        undo = cut()
        try:
            cs, _ = run_checks()
            failed = [f"{x.name} [{x.detail}]" for x in cs if (step + ":" in x.name or x.name == "lsw: " + step) and not x.ok]
        except Exception as e:                         # the cut broke the flow itself: no proof
            failed = []
            print(f"  flow stopped: {e!r}"[:300])
        finally:
            undo()
        print(("proof ok  " if failed else "PROOF BAD ") + f"{name} ({step}): " + "; ".join(failed)[:300])
        bad += not failed
    return bad
