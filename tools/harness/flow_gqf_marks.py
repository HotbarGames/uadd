"""UADD_GearQuestForever: marks our Cyrillic file lacks (ʼ U+02BC ClassicUA's apostrophe, · U+00B7, − U+2212) in the
game names it draws (lessons 76, 96). The sources' words reach its texts raw: an Orders row (UADD.UALL.Item), a
profession filter row and a spec button (UADD.UALL.Text). Each is drawn on UADD's Cyrillic face by the module's own
SetText (Glued.lua SetRaw), which no core hook sees (lesson 77), so the module itself must put the word through core
U.CharFix (Glued.lua Drawable).

  * box_cases: each part shows ours, every character drawn by the file it is drawn in (boxes.lua H.boxGlyph, the
    game-wide glyph check's own test); off: its English exactly; on: ours again, still no box.
  * The game-wide glyph check (boxes.segment) on what this game drew.
  * An Orders header «<ours>: <name>»: the name as typed (lesson 13) with · ʼ −, drawn on our face by GearQuest's
    own SetText: core U.Glue swaps the marks while our file draws it (Rows.lua Label, lesson 51); off: the exact text.
  * Mutants (--prove): charfix (Glued.lua) and glue (Rows.lua): box_cases and the game-wide check both fail.
Made-up names only; no English of GearQuest here.
"""
import os
import sys

import boxes
import flow_gq_window as GW
from flow import Check  # noqa: E402
from flow_pawn_game import cyr
from loader import lua_str, txt

KEY = "gqf marks"
MARKS = "Мʼясо Зорпа · сито − два"
# "Мʼясо Зорпа · сито − два": Cyrillic letters around each mark
SHORT = "Мʼя·с−о"      # "Мʼя·с−о": a spec word short enough for its button
ITEM, PROF, SPEC = "Zorp Marked Helm", "Zorpmarking", "Zorpmark"
WHO = "Zorp · aʼb−c"     # a name as the player typed it (lesson 13), with · ʼ −: kept exactly, off and on

LUA = r"""
local H, W = HARNESS, HARNESS.gqw
local MK = {}
H.gqmk = MK
function MK.setup(item, prof, spec, uk, short)
    local R = UADD.UALL
    local item0, text0 = R.Item, R.Text
    R.Item = function(en, ...) if en == item then return uk end return item0(en, ...) end
    R.Text = function(en, ...)
        if en == prof then return uk end
        if en == spec then return short end
        return text0(en, ...)
    end
    local cs = GearQuest.Spec.CLASS_SPECS.WARRIOR
    cs[#cs + 1] = { label = spec }
end
-- The parts: {name: fs}
local function Parts(item, prof, spec)
    local out = {}
    for _, row in ipairs(GearQuestOrdersPage.rows) do
        if row:IsShown() and row.itemId and (row.text:GetText() or "") ~= "" then out.row = row.text end
    end
    for _, row in ipairs(GearQuest.Log.frame.sourceFilterMenu.profBranch.rows) do
        if row.professionName == prof then out.prof = row.label end
    end
    for _, b in ipairs(GearQuest.Log.frame.simSpecButtons) do
        if b.specLabel == spec then out.spec = b:GetFontString() end
    end
    out.context = GearQuest.Log.frame.contextStatus
    for _, row in ipairs(GearQuestOrdersPage.rows) do
        if row:IsShown() and not row.itemId then out.header = row.text end
    end
    return out
end
-- {name: text}, {name: box or ""} (a character the drawn file lacks, as the game-wide check judges it)
function MK.read(item, prof, spec)
    local t, box = {}, {}
    for k, fs in pairs(Parts(item, prof, spec)) do
        t[k] = fs:GetText() or ""
        local ok, b = pcall(H.boxGlyph, fs)
        box[k] = ok and b or (ok and "" or ("error " .. tostring(b)))
        if box[k] == false then box[k] = "" end
    end
    return t, box
end
"""


def game(cut=None, cuts=None):
    c, M, W = GW.game(cut=cut, cuts=cuts)
    c.lua.execute(LUA)
    K = c.H.gqmk
    K.setup(lua_str(ITEM), lua_str(PROF), lua_str(SPEC), lua_str(MARKS), lua_str(SHORT))
    return c, M, W, K


def draw(M, W):
    M.feed(lua_str("GearQuestStandIn.Orders({ {%s, 5, %s} })" % (repr_lua(ITEM), repr_lua(WHO))))
    W.prof(lua_str(PROF))
    W.sim(lua_str(SPEC))
    M.wait(0.1)


def repr_lua(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def read(K):
    t, b = K.read(lua_str(ITEM), lua_str(PROF), lua_str(SPEC))
    return {txt(k): txt(v) for k, v in t.items()}, {txt(k): txt(v) for k, v in b.items()}


def box_cases(check, M, W, K):
    """Each part ours, then off (its English), then on: judged by the drawn file's glyphs (H.boxGlyph), never by shape."""
    bad = []
    asked = GW.Q.english()[0][GW.Q.ROLES["asked"]] % WHO          # its header's English, the name exactly as typed
    english = {"row": ITEM, "prof": PROF, "spec": SPEC, "context": None, "header": asked}   # context: English unknown
    for how in ("drawn", "hold", "release", "off", "on"):
        if how in ("hold", "release"):
            M.key(how == "hold")
            M.wait(0.1)
        elif how != "drawn":
            M.uadd("gq " + how)
            M.wait(0.1)
            if how == "on":
                draw(M, W)
        t, b = read(K)
        if set(t) != set(english):
            bad.append((how, "parts", sorted(t)))
        for k, v in t.items():
            if b.get(k):
                bad.append((how, k, b[k], v))
            if how == "off" and (v != english[k] if english[k] else cyr(v)):
                bad.append((how, k, "not its English", v))
            if how == "hold" and cyr(v):                 # held: English, on our face, its marks swapped (lesson 51)
                bad.append((how, k, "not English", v))
            if how not in ("off", "hold") and not cyr(v):
                bad.append((how, k, "not ours", v))
    check("box cases: ʼ · − in an Orders row, a profession row, a spec button, the context line and a typed name in "
          "an Orders header: ours with no box, English off (the name exactly as typed), ours again", not bad, bad[:4])
    return not bad


def run(check):
    if not (GW.Q.module_there() and GW.Q.installed()):
        return check("marks", None, "SKIP: GearQuest Forever or the module not there")
    c, M, W, K = game()
    draw(M, W)
    box_cases(check, M, W, K)
    errs = [txt(e["msg"]) if hasattr(e, "get") else str(e) for e in c.H.errors.values()]
    check("no Lua errors", not errs, errs[:2])


CUTS = {
    "charfix": ("Glued.lua", "    local s, _, uses = CF.Fix(text, path, true)\n", "    local s, uses = text, nil\n"),
    "glue": ("Rows.lua", "    if U.Glue then pcall(U.Glue.Watch, fs, KEY) end\n", ""),     # the typed name's marks
}


def prove():
    """Each cut: box_cases and the game-wide check fail. Returns the exit code."""
    boxes.take()                                     # hits from before stay out of the mutants' segments
    bad = []
    for name in CUTS:
        c, M, W, K = game(cut=name, cuts=CUTS)
        out = []
        draw(M, W)
        box_cases(lambda n, ok, d="": out.append((n, ok)), M, W, K)
        boxes.segment(KEY + " " + name, lambda n, ok, d="": out.append((n, ok)))
        failed = [n for n, ok in out if ok is False]
        cut = bool(M.wasCut)
        print(("ok    " if cut and len(failed) >= 2 else "FAIL  ") + f"cut {name}: cut={cut}, failing {failed}")
        if not (cut and len(failed) >= 2):
            bad.append(name)
    print(f"{len(CUTS) - len(bad)}/{len(CUTS)} cuts break their step")
    return 1 if bad else 0


def run_checks():
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("gqf: " + name, bool(ok) if ok is not None else None, str(detail)))
    run(check)
    checks += boxes.segment(KEY, lambda name, ok, detail="": Check("gqf: " + name, bool(ok), str(detail)))
    return checks, {}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_gqf_marks.py [--prove]
    if "--prove" in sys.argv:
        sys.exit(prove())
    cs, _ = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail[:400]}]" if x.detail else ""))
    print(f"{sum(bool(x.ok) for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok is not False for x in cs) else 1)
