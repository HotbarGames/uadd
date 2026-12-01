"""A game tooltip line whose file was set by hand before us, in Auto Potion's, ForeverXP Bar's and LayerSwap's
tooltips (docs/LESSONS5.md "Lesson 32 again, our object under its own file"). The client keeps such a file over any
font object (client_facts.py keepsFileOverObject), so our object does not take; since U.FontUndo the line has its
own object back at once, so a test for our object's name after U.CyrOnLocked is false there. Each module's
Tooltip.lua then asks U.CyrOnOwn (our file by hand, read back), never our object's name.

  * "tooltip hand 1": the line's file set by hand at its object's own file, size and flags (the record's `own`
    cannot see it). Shown: our Ukrainian in our file. Hidden: its own file and size back.
  * "tooltip hand 2": the same line where no font of ours takes (U.BoxBad says so for it): whole English in its
    own font, never Ukrainian in a Latin file.
  * "tooltip hand 3": the hold key on the shown tooltip (English in our font), released, hidden: its own font and
    object back. A record stays while ours is on (held, U.FontBack leaves ours), else nothing gives it back.

`python3 tools/harness/flow_autopotion.py --prove` (flow_fxpb.py, flow_lsw.py the same): the mutant `own` puts the
old test back (U.CyrOnLocked alone, as the old `Kept()` gate came to) and wants step 1 to fail; `english` cuts the
English put back when no font took and wants step 2 to fail; `held` drops every record in FontsBack, also while
ours stays on, and wants step 3 to fail. Only this run's copy, in memory.
"""
import os
import sys

import loader
import session
from loader import txt as _txt


def txt(v):
    """A Lua string as text; a Python text (the flow's own data) as it is."""
    try:
        return _txt(v)
    except UnicodeError:
        return v

LUA = r'''
local H = HARNESS
local T = {}
H.tiphand = T
local function L(i) return _G["GameTooltipTextLeft" .. i] end
function T.hand(i)                  -- a file by hand at its object's own file, size and flags
    local fs = L(i)
    local o = fs:GetFontObject()
    local p, s, f = o:GetFont()
    fs:SetFont(p, s, f)
    return o
end
function T.font(i)
    local fs = L(i)
    local p, s = fs:GetFont()
    local o = fs:GetFontObject()
    return p, s, o and o.GetName and o:GetName() or "nil"
end
function T.unhand(i, o) rawset(L(i), "__hand", nil) L(i):SetFontObject(o) end
function T.bad(i, on)               -- no font of ours takes on this line (both core calls say no for it)
    local fs = L(i)
    if on then
        local was = UADD.BoxBad
        T.was = was
        UADD.BoxBad = function(x) return x == fs or (was ~= nil and was(x)) end
    else
        UADD.BoxBad = T.was
    end
end
'''


def step(check, c, M, i, hover, leave, want, en):
    """Steps 1 and 2 on GameTooltipTextLeft<i>: hover() shows a tooltip whose line i is `en` (ours: `want`)."""
    if not c.H.tiphand:
        c.lua.execute(LUA)
    T, U = c.H.tiphand, c.lua.globals().UADD
    o = T.hand(i)
    p0, s0, n0 = T.font(i)
    hover()
    text, font = M.tipLine(i), M.tipFont(i)
    leave()
    back = T.font(i)
    check("tooltip hand 1: a line with a file set by hand before us: ours by hand, its own file back when hidden",
          txt(text) == txt(want) and U.IsCyrFont(font) and back[0] == p0 and back[1] == s0,
          f"{txt(text)!r} in {font}; back {back[0]} {back[1]} {back[2]} (own {p0} {s0} {n0})")
    T.bad(i, True)
    try:
        hover()
        text, font = M.tipLine(i), M.tipFont(i)
        leave()
    finally:
        T.bad(i, False)
    check("tooltip hand 2: a line no font of ours takes: whole English in its own font",
          txt(text) == txt(en) and font == p0 and not U.IsCyrFont(font), f"{txt(text)!r} in {font}")
    T.unhand(i, o)
    own = T.font(i)
    hover()
    M.key(True)
    M.wait(0.5)                         # UADD/Original.lua switches once the key is held a while
    held = M.tipLine(i), M.tipFont(i)
    M.key(False)
    M.wait(0.1)
    leave()
    back = T.font(i)
    check("tooltip hand 3: held on a shown tooltip, released, hidden: its own font and object back",
          txt(held[0]) == txt(en) and U.IsCyrFont(held[1]) and tuple(back) == tuple(own),
          f"held {txt(held[0])!r} in {held[1]}; back {tuple(back)} (own {tuple(own)})")


def _cut(module, old, new):
    with open(os.path.join(session.REPO, module, "Tooltip.lua"), encoding="utf-8") as f:
        text = f.read()
    assert text.count(old) == 1, (module, old, text.count(old))
    return text.replace(old, new)


def proofs(module):
    return [("tooltip hand 1", "own", _cut(module, "UADD.CyrOnLocked(fs) or UADD.CyrOnOwn(fs, fonts[fs])",
                                             "UADD.CyrOnLocked(fs)")),
            ("tooltip hand 2", "english", _cut(module, "if l then pcall(fs.SetText, fs, l.en) end", "")),
            ("tooltip hand 3", "held", _cut(module, "if not (ok and on) then fonts[fs] = nil end", "fonts[fs] = nil"))]


def _serve(module, text):
    """loader.read_text that serves `text` for <module>/Tooltip.lua; the file itself is never changed."""
    plain = loader.read_text
    want = "/" + module + "/Tooltip.lua"

    def read(path):
        if path.replace("\\", "/").endswith(want):
            return text.encode("utf-8").decode("latin-1")   # as read_text: bytes as they are
        return plain(path)
    return plain, read


def main(run_checks, module, extra=()):
    """A flow run alone: its checks, or with --prove each mutant above (and the flow's own `extra`, in the same
    (step, name, Tooltip.lua text) shape), which must fail its step."""
    if "--prove" in sys.argv:
        bad = 0
        for step_name, name, text in list(proofs(module)) + list(extra):
            plain, read = _serve(module, text)
            loader.read_text = read
            try:
                cs, _ = run_checks()
                failed = [f"{x.name} [{x.detail}]" for x in cs if step_name in x.name and not x.ok]
            except Exception as e:                       # the cut itself broke the flow: no proof
                failed = []
                print(f"  flow stopped: {e!r}"[:300])
            finally:
                loader.read_text = plain
            print(("proof ok  " if failed else "PROOF BAD ") + f"{name} ({step_name}): " + "; ".join(failed)[:300])
            bad += not failed
        sys.exit(1 if bad else 0)
    cs, fs = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
