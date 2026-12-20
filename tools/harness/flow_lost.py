"""Why a text we had Ukrainian for ended English (UADD/Lost.lua, docs/LESSONS16.md lesson 108), core only.

The owner's shot of 2026-12-20: OneForAll's oil card title English, its line below ours; every offline run showed
ours. One lead was UADD's 64 Cyrillic font objects used up (UADD/Font.lua), which no record could tell. One English
game with UADD and a made-up module (UADD_LostT, run as its own file: a core walker, U.Walk, on "LostTWin"):

  lost 1  /uadd missed off: a text that ends English saves nothing (data about play is opt-in, owner 2026-12-10)
  lost 2  on: the addon's SetText keeps its English: one row, why "back", the module's key, the frame path
  lost 3  the box guard gives ours up (U.BoxGiveUp): English, a row, why "box"
  lost 4  our 64 font objects used up: a label on a game font object at a new size stays English, why "cap"; the
          record says "64/..." font objects
  lost 5  the same text again: still one row; 70 more texts: 60 rows kept, the rest counted in `more`
  lost 6  tools/health_lost.py prints the rows, "FONT CAP REACHED", and counts them as problems
  lost 7  /uadd missed clear wipes the record

python3 tools/harness/flow_lost.py           the checks
python3 tools/harness/flow_lost.py --prove   each step again with its fix taken out: each must FAIL
"""
import collections
import contextlib
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))

import loader  # noqa: E402
import session  # noqa: E402
from loader import Addon, Client  # noqa: E402

MODULE = r'''
local U, T = UADD, LOSTT
local win = CreateFrame("Frame", "LostTWin", UIParent)
win:SetSize(400, 300)
T.win = win
T.words = { ["Gizmo Grease"] = "Мастило гізмо", ["Wobble Oil"] = "Хитка олія", ["Sprocket Wax"] = "Віск зубчатки" }
T.W = U.Walk({ key = "lostt", title = "LostT", On = function() return true end, roots = { "LostTWin" },
    Lookup = function(en) return T.words[en] end, prefix = "LostT", font = true })
T.W.Install()
-- a text of the module on a game font object, set as the addon sets it, then walked
local large = CreateFont("LostTLarge")             -- a plain font object (no family member), as an addon makes one
large:SetFont("Fonts\\FRIZQT__.TTF", 17.5, "")
function T.Text(en, tmpl, keep)
    local fs = win:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    if tmpl == "LostTLarge" then fs:SetFontObject(large) end
    fs:SetPoint("TOPLEFT")
    if keep then                        -- the addon's own SetText keeps its English (ours never reads back)
        local set = fs.SetText
        fs.SetText = function(self, t)
            if type(t) == "string" and t:find("[\208\209]") then return end
            return set(self, t)
        end
    end
    fs:SetText(en)
    T.W.Hook(fs)
    return fs
end
function T.Rows()
    local h = UADD_DB.health
    local r = type(h) == "table" and h.lost
    if type(r) ~= "table" then return nil end
    local out = {}
    for _, e in pairs(r.list or {}) do out[#out + 1] = e.why .. "|" .. e.mod .. "|" .. e.en .. "|" .. (e.n or 0)
        .. "|" .. tostring(e.path ~= nil) end
    table.sort(out)
    return table.concat(out, "\n"), r.n, r.more, r.fonts
end
-- our font objects used up: hand-set Latin files at new sizes, each given ours (U.CyrFix makes one per size)
function T.UseUp()
    local kept = {}
    for i = 1, 80 do
        if U.FontMade() >= 64 then break end
        local fs = UIParent:CreateFontString(nil, "OVERLAY")
        fs:SetFont("Fonts\\FRIZQT__.TTF", 30 + i / 10, "")
        fs:SetText("x")
        U.CyrFix(fs, kept)
    end
    return U.FontMade()
end
'''


def run(check, facts, cuts=None):
    plain = None
    if cuts:
        plain, loader.read_text = _cut(cuts)
    try:
        _run(check, facts)
    finally:
        if plain:
            loader.read_text = plain


def _cut(cuts):
    """loader.read_text serving `cuts` ({"Walk.lua": text}) for UADD's own files."""
    plain = loader.read_text

    def read(path):
        p = path.replace("\\", "/")
        for name, text in cuts.items():
            if p.endswith("/UADD/" + name):
                return text.encode("utf-8").decode("latin-1")   # as read_text: bytes as they are
        return plain(path)
    return plain, read


def _rows(T):
    got = T.Rows()
    if not isinstance(got, tuple):          # no record: one nil back
        return None, None, None, None
    rows, n, more, fonts = got
    return (loader.txt(rows) if rows is not None else None), n, more, (loader.txt(fonts) if fonts else None)


def _run(check, facts):
    c = Client([Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], None, "enUS")
    L = c.lua
    L.execute("LOSTT = {}")
    c.start()

    def pump(frames, dt=0.05):
        L.execute(f"HARNESS.pump({frames}, function() return false end, {dt})")

    pump(100)
    c.H.runFile("UADD_LostT", "Module.lua", MODULE.encode("utf-8").decode("latin-1"))   # bytes as the client reads
    T = L.globals().LOSTT
    pump(5)

    def text(fs):
        return loader.txt(fs.GetText(fs))

    c.slash("missed off")
    fs = T.Text("Gizmo Grease", None, True)
    pump(2)
    rows = _rows(T)[0]
    check("lost 1: missed off: a text that ends English saves nothing", text(fs) == "Gizmo Grease" and rows is None,
          (text(fs), rows))

    c.slash("missed on")
    pump(2)
    fs = T.Text("Gizmo Grease", None, True)
    pump(2)
    rows = _rows(T)[0] or ""
    check("lost 2: the addon's SetText keeps its English: a row, why back, its key and path",
          text(fs) == "Gizmo Grease" and "back|lostt|Gizmo Grease|1|true" in rows, (text(fs), rows))

    fs = T.Text("Wobble Oil")
    pump(2)
    ours = text(fs)
    L.eval("function(fs) UADD.BoxGiveUp(fs) end")(fs)
    pump(2)
    rows = _rows(T)[0] or ""
    check("lost 3: the box guard gives ours up: English, a row, why box",
          ours == "Хитка олія" and text(fs) == "Wobble Oil" and "box|lostt|Wobble Oil|1|" in rows, (ours, text(fs), rows))

    made = T.UseUp()
    fs = T.Text("Sprocket Wax", "LostTLarge")
    pump(2)
    rows, _n, _more, fonts = _rows(T)
    rows = rows or ""
    check("lost 4: our 64 font objects used up: a label at a new size stays English, why cap, 64 objects said",
          made == 64 and text(fs) == "Sprocket Wax" and "cap|lostt|Sprocket Wax|1|" in rows
          and (fonts or "").startswith("64/"), (made, text(fs), rows, fonts))
    facts["fonts"] = fonts

    fs.SetText(fs, "Wobble Oil")
    fs.SetText(fs, "Sprocket Wax")
    pump(2)
    again = _rows(T)[0] or ""
    once = again.count("cap|lostt|Sprocket Wax|") if "cap|lostt|Sprocket Wax|1|" in again else 0
    L.execute('for i = 1, 70 do UADD.Lost("lostt", "Made-up text " .. i, "width") end')
    _r, n, more, _f = _rows(T)
    check("lost 5: the same text again: one row; past 60 rows: counted, not kept",
          once == 1 and n == 60 and (more or 0) >= 10, (once, n, more))

    saved = L.eval("function() return UADD_DB end")()
    import health_lost
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        probs = health_lost.lost([{"UADD_DB": _py(saved)}])
    out = buf.getvalue()
    check("lost 6: health_lost.py prints the rows, the cap, and counts them",
          "FONT CAP REACHED" in out and "cap    lostt" in out and "back   lostt" in out and probs >= 3,
          (probs, out[:400]))

    c.slash("missed clear")
    pump(2)
    check("lost 7: /uadd missed clear wipes the record", _rows(T)[0] is None, _rows(T)[0])


def _py(v):
    """A Lua table as Python dicts (strings as text)."""
    if hasattr(v, "items"):
        return {loader.txt(k) if isinstance(k, bytes) else k: _py(x) for k, x in v.items()}
    return loader.txt(v) if isinstance(v, bytes) else v


Check = collections.namedtuple("Check", "name ok detail")


def run_checks(cuts=None):
    """Every check of this file. Returns (checks, facts)."""
    checks, facts = [], {}

    def check(name, ok, detail=""):
        checks.append(Check(name, bool(ok), str(detail)))
    run(check, facts, cuts)
    return checks, facts


def _replace(name, *pairs):
    """UADD/<name> with each fix cut in memory: pairs are old, new, ...; each old must be there exactly once."""
    with open(os.path.join(session.REPO, "UADD", name), encoding="utf-8") as f:
        text = f.read()
    for o, n in zip(pairs[::2], pairs[1::2]):
        assert text.count(o) == 1, (name, o, text.count(o))
        text = text.replace(o, n)
    return text


def proofs():
    """(step, cuts): each step with its fix taken out."""
    gate = "function U.Lost(mod, en, why, fs, px)\n    if not (U.MissedOn and U.MissedOn()) then return end\n"
    return [("lost 1", {"Lost.lua": _replace("Lost.lua", gate, "function U.Lost(mod, en, why, fs, px)\n")}),
            ("lost 2", {"Walk.lua": _replace("Walk.lua", 'Lost(t, Text(fs) ~= uk and "back" or nil, fs) if',
                                             "if")}),
            ("lost 3", {"Walk.lua": _replace("Walk.lua", 'Put(fs, r.en) Lost(r.en, "box", fs) end',
                                             "Put(fs, r.en) end")}),
            ("lost 4", {"Font.lua": _replace("Font.lua", 'if cyrMade >= 64 then why = "cap" return nil end',
                                             "if cyrMade >= 64 then return nil end")}),
            ("lost 5", {"Lost.lua": _replace("Lost.lua", "    if seen[id] then return end\n", "")}),
            ("lost 7", {"Lost.lua": _replace("Lost.lua", "if U.OnMissedClear then", "if false then")})]


if __name__ == "__main__":
    if "--prove" in sys.argv:
        bad = 0
        for step, cuts in proofs():
            try:
                cs, _ = run_checks(cuts)
                failed = [x.name for x in cs if x.name.startswith(step + ":") and not x.ok]
            except Exception as e:                      # the cut itself broke the flow: no proof
                failed = []
                print(f"  flow stopped: {e!r}"[:300])
            print(("proof ok  " if failed else "PROOF BAD ") + step + ": " + "; ".join(failed)[:300])
            bad += not failed
        sys.exit(1 if bad else 0)
    cs, fs = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
