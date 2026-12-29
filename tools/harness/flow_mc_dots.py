"""UADD_Mastercraft: a character our Cyrillic file lacks on Mastercraft's own strings (OPEN-BOXES 2026-12-29).

Mastercraft joins a line's parts with a middle dot; UADD writes such a line with the game's own setter (Screen.lua
Write), so the core's SetText hooks never see it. While the hold key is down its English stays in our file: a box.
  held    every real text with a dot: ours shown, no box; held: its English, no box; let go: ours again.
  again   set again while held: no box; the text Mastercraft gave (mcRaw) is never touched.
  letter  held, a letter no file of ours draws: Mastercraft's own font, never a box; let go: ours again.
  ours    our Ukrainian with such a letter in a player's name: the whole line English.
  off     the module off while held: Mastercraft's exact text (its dot) in its own font.
The judge is the drawn file's glyphs (boxes.lua, lesson 96). The texts are read from the pinned Mastercraft.
Alone: python3 tools/harness/flow_mc_dots.py [--prove]; --prove also runs MUTANTS, each must fail its step.
"""
import gc
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import hashtext  # noqa: E402
import session  # noqa: E402
from flow_mc_glue import _game  # noqa: E402
from flow_mc_shot1221 import BLUE, CLASS, KEYS  # noqa: E402
from loader import lua_str, read_text, txt  # noqa: E402

DOT, ODD = "\u00b7", "\ud55c"
CYR = re.compile("[\u0400-\u04ff]")
# name: (file in UADD_Mastercraft, the fix's text, what replaces it, the step that must fail)
MUTANTS = {
    "held": ("Screen.lua", "        ns.LineHeld(fs, Font)\n", "", "held: no box"),
    "letter": ("TipChar.lua", "if not s then return U.FontsForced(unfont, fs, false) end", "if not s then return end",
               "letter: no box"),
    "ours": ("Screen.lua", "if not s then return Write(fs, nil, raw, waited, true) end", "s = s or uk", "ours: a letter"),
    "off": ("TipChar.lua", "        fs.mcSetText(fs, r[1])\n", "", "off while held"),
}
LUA = r"""
local H = HARNESS
function H.mcDot(name)
    local fs = MastercraftStandIn.texts[name]
    return fs:GetText() or "", H.boxGlyph(fs) or "", UADD.IsCyrFont((fs:GetFont())) and true or false,
        tostring(rawget(fs, "mcRaw"))
end
"""


def steps(check, F, src, cut=None):
    en = {hashtext.key(e): e for e, _ in src}
    texts = [re.sub(r"%[\d.]*[ds]", "5", e) for e, _ in src if DOT in e and "\n" not in e]
    check("dots: Mastercraft's texts with a middle dot read", len(texts) >= 5 and KEYS["tag"] in en, len(texts))
    c, C, _ = _game(F, cut)
    c.lua.execute(LUA)
    M, name = c.H.mc, lua_str("dots")
    C.text(name)

    def put(t):
        C.set(name, lua_str(t))
        return look()

    def look():
        t, box, ours, raw = c.H.mcDot(name)
        return txt(t), txt(box), bool(ours), txt(raw)
    n, line = 0, None
    bad = {k: [] for k in ("shown", "box", "english", "back", "raw")}
    for e in texts:
        a = put(e)
        if a[0] == e:
            continue                                   # no Ukrainian for this one with made-up values: its own font
        n, line = n + 1, e
        M.key(True)
        h, again = look(), put(e)
        M.key(False)
        b = look()
        for k, wrong in (("shown", a[1] or not CYR.search(a[0])), ("box", h[1] or again[1] or not h[2]),
                         ("english", CYR.search(h[0]) or again[0] != h[0] or DOT in h[0]), ("back", b != a),
                         ("raw", {a[3], h[3], again[3], b[3]} != {e})):
            if wrong:
                bad[k].append((e, a, h, again, b))
    check("held: lines of ours tried", n >= 5, n)
    check("held: ours shown, no box", not bad["shown"], bad["shown"][:1])
    check("held: no box, also when set again while held", not bad["box"], bad["box"][:1])
    check("held: its English, the dot swapped", not bad["english"], bad["english"][:1])
    check("held: let go, ours again", not bad["back"], bad["back"][:1])
    check("held: the text Mastercraft gave never touched", not bad["raw"], bad["raw"][:1])

    a = put(line)
    M.key(True)
    h = put(line + " " + ODD)
    M.key(False)
    check("letter: no box, held, in Mastercraft's own font", not h[1] and not h[2] and h[0] == line + " " + ODD, h)
    check("letter: the next line of ours is ours again", put(line) == a, look())

    tag = "|r  " + BLUE + en[KEYS["tag"]] + "|r"
    good, odd = put(CLASS + "Quaxxa" + tag), put(CLASS + "Quax" + ODD + tag)
    check("ours: a letter no file of ours draws in a name keeps the whole line English, no box",
          CYR.search(good[0]) and odd[0] == CLASS + "Quax" + ODD + tag and not odd[1] and not odd[2], (good, odd))

    put(line)
    M.key(True)
    M.uadd("mastercraft off")
    off = look()
    M.key(False)
    M.uadd("mastercraft on")
    check("off while held: Mastercraft's exact text in its own font", off[0] == line and not off[2], off)
    check("on again: ours", look()[0] == a[0], look())
    errs = c.errors()
    check("dots steps: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))
    was = bool(c.H.mccut.wasCut) if cut else True
    del c, C, M
    gc.collect()
    return was


def run(check, F, src):
    steps(check, F, src)


def mutants(check, F, src):
    for name, (f, old, new, step) in MUTANTS.items():
        k = read_text(os.path.join(session.REPO, F.MODULE, f)).count(old)
        if k != 1:
            check(f"mutant dots-{name}: its fix is in {f} once", False, f"found {k} times")
            continue
        got = []
        was = steps(lambda what, ok, detail="": got.append((what, ok)), F, src, (f, old, new))
        bad = [w for w, ok in got if not ok]
        check(f"mutant dots-{name}: {f} fix cut, '{step}' fails", was and any(w.startswith(step) for w in bad),
              f"cut={was}; failed: {bad}")


if __name__ == "__main__":       # alone: python3 tools/harness/flow_mc_dots.py [--prove]
    import flow_mastercraft as F
    out = []

    def check(name, ok, detail=""):
        out.append((name, bool(ok), str(detail)))
    rows = F.rows()
    if not rows:
        print("skipped: Mastercraft is not installed")
        sys.exit(1)
    run(check, F, rows)
    if "--prove" in sys.argv:
        mutants(check, F, rows)
    for name, ok, detail in out:
        print(("ok    " if ok else "FAIL  ") + "mc: " + name + (f"  [{detail[:600]}]" if detail and not ok else ""))
    print(f"{sum(ok for _, ok, _ in out)}/{len(out)} passed")
    sys.exit(0 if all(ok for _, ok, _ in out) else 1)
