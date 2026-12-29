"""Waypoint UI's pinpoint over a quest: the tracked quest's unfinished objectives joined with "\\n" (English on
Forever). UADD_WaypointUI/Words.lua Objectives tells them by source and asks each line through the real core route
UADD.UALL.Objective (UADD/uall_obj.lua). A UALL Forever stand-in (UALLF below) hooks one tracker line as its
TrackerHooks.lua does (quest from the parent's number id; its own lines, "<n> <NPC> slain"). Names are made up.
Steps: obj 1 known lines ours (Cyrillic font); 2 one unknown or half-English answer: all English; 3 off; 4 held;
5 UALLF off after a kept answer; 6 its quests.objectives off; 7 UALLF not loaded; 8 not the tracked quest's lines:
as typed; 9 memo; 10 combat: English, ours after; 11 no boxes, errors; 12 a decoy hooked line met first.
python3 tools/harness/flow_wp_obj.py [--prove]   the checks [each step with its fix cut in memory: each must FAIL]
"""
import collections
import os
import sys

import flow_wp
import loader
import session
from flow_wp_texts import module_there, picks, rows, shipped
from loader import lua_str, txt

Check = collections.namedtuple("Check", "name ok detail")
QID = 4242
EN = ("1/2 Zorbel Medic slain", "0/2 Zorbel Hunter slain", "0/2 Zorbel Mage slain")
UA = ("1/2 убито: Зорбельський медик", "0/2 убито: Зорбельський мисливець", "0/2 убито: Зорбельський маг")
UNKNOWN, HALF = "0/3 Quobble Snout slain", "0/4 Grubble Wisp slain"
OTHER = "0/5 Flonk Beetle slain"                 # known to UALLF, not an objective of the tracked quest

UALLF = r"""
HARNESS.addons.UALLF = HARNESS.addons.UALLF or { meta = { Title = "UALLF" }, metaLower = { title = "UALLF" } }
HARNESS.addons.UALLF.loaded, UALLFSettingsDB = true, { enabled = true }
UADD.UALL.Npc = function() return nil end       -- the names answer nothing here: these steps are about the borrowed hook
local NPC = { ["Zorbel Medic"] = "Зорбельський медик", ["Zorbel Hunter"] = "Зорбельський мисливець",
              ["Zorbel Mage"] = "Зорбельський маг", ["Flonk Beetle"] = "Флонкський жук",
              ["Kobold Vermin"] = "Кобольд-шкідник" }
WPOBJ = { asks = {}, lines = { ["0/4 Grubble Wisp slain"] = "0/4 убито: Grubble Wisp" } }
local block = CreateFrame("Frame", nil, ObjectiveTrackerFrame)
block.id = 77
local line = CreateFrame("Frame", nil, block)
local fs = line:CreateFontString(nil, "ARTWORK", "GameFontNormal")
local applying = false
local function Owner(f)
    local p = f:GetParent()
    for _ = 1, 4 do
        if type(p) ~= "table" then return nil end
        if type(p.id) == "number" then return p end
        p = p:GetParent()
    end
end
hooksecurefunc(fs, "SetText", function(self)
    local s = UALLFSettingsDB
    if applying or s.enabled == false or s["quests.tracker"] == false or not Owner(self) then return end
    local m, text = WPOBJ.mode, self:GetText()
    if m == "throw" then error("chaos objective") end
    if m then
        applying = true
        if m == "twice" then self:SetText("Тест") self:SetText("Тест два")
        elseif m == "huge" then self:SetText(string.rep("ж", 2000))
        elseif m == "number" then self:SetText(42) end
        applying = false
        return
    end
    WPOBJ.asks[text] = (WPOBJ.asks[text] or 0) + 1
    local ua = WPOBJ.lines[text]
    local n, mob = text:match("^(%d+/%d+) (.-) slain$")
    if not ua and mob and NPC[mob] then ua = n .. " убито: " .. NPC[mob] end
    if ua then applying = true self:SetText(ua) applying = false end
end)
fs:SetText("Zorbel Errand")
function WPOBJ.quest(lines)
    local objs = {}
    for i, t in ipairs(lines) do objs[i] = { text = t, finished = false } end
    for i = #HARNESS.questLog, 1, -1 do if HARNESS.questLog[i].questID == 4242 then table.remove(HARNESS.questLog, i) end end
    table.insert(HARNESS.questLog, { questID = 4242, title = "Zorbel Errand", objectives = objs })
end
"""


def _cut(cuts):
    """loader.read_text serving `cuts` ({"UADD/uall_obj.lua": (old, new, ...)}) for those files, in memory only."""
    plain = loader.read_text

    def read(path):
        p = path.replace("\\", "/")
        for name, pairs in cuts.items():
            if p.endswith("/" + name):
                with open(os.path.join(session.REPO, name), encoding="utf-8") as f:
                    text = f.read()
                for o, n in zip(pairs[::2], pairs[1::2]):
                    assert text.count(o) >= 1, (name, o)
                    text = text.replace(o, n)
                return text.encode("utf-8").decode("latin-1")
        return plain(path)
    return plain, read


def _run(check, p):
    c, M = flow_wp._game(p)
    L = c.lua
    L.execute(UALLF.encode("utf-8"))
    G = L.globals()
    M.track(QID, lua_str("Zorbel Errand"))
    G.WPOBJ.quest(L.table_from([lua_str(x) for x in EN + (UNKNOWN, HALF)]))

    def pin(lines):
        flow_wp.S.put(M, "pin", "Quix")                    # the frame's own memo forgets the last text
        return flow_wp.S.put(M, "pin", "\n".join(lines))

    def asks(t): return int(G.WPOBJ.asks[lua_str(t)] or 0)  # noqa: E704
    whole_en, whole_ua = "\n".join(EN), "\n".join(UA)
    got = pin(EN)
    check("obj 1: all lines known: the whole pinpoint ours, in a Cyrillic font", got == whole_ua and M.cyr("pinpoint"),
          (got, M.cyr("pinpoint")))
    a, b = pin(EN[:2] + (UNKNOWN,)), pin((HALF,) + EN[1:])
    check("obj 2: one line unknown, or answered half English: the whole pinpoint English",
          a == "\n".join(EN[:2] + (UNKNOWN,)) and b == "\n".join((HALF,) + EN[1:]), (a, b))
    pin(EN)
    M.uadd(lua_str("waypointui off"))
    off = flow_wp.S.t(M, "pin")
    M.uadd(lua_str("waypointui on"))
    on = flow_wp.S.t(M, "pin")
    check("obj 3: off gives the English, on ours again", (off, on) == (whole_en, whole_ua), (off, on))
    M.key(True)
    held = flow_wp.S.t(M, "pin")
    M.key(False)
    after = flow_wp.S.t(M, "pin")
    check("obj 4: the hold key gives the English; let go: ours", (held, after) == (whole_en, whole_ua), (held, after))
    n0 = asks(EN[0])
    again = (pin(EN), pin(EN[::-1]))
    check("obj 9: each line asked once (kept by its text)", asks(EN[0]) == n0 and again == (whole_ua, "\n".join(UA[::-1])),
          (n0, asks(EN[0]), again))
    M.wait(0.1)
    G.UALLFSettingsDB.enabled = False
    gone = pin(EN[::-1])
    G.UALLFSettingsDB.enabled = True
    M.wait(0.1)
    back = pin(EN)
    check("obj 5: UALLF switched off after an answer was kept: English; on again: ours",
          (gone, back) == ("\n".join(EN[::-1]), whole_ua), (gone, back))
    G.UALLFSettingsDB["quests.objectives"] = False
    M.wait(0.1)
    obj_off = pin(EN)
    G.UALLFSettingsDB["quests.objectives"] = None
    M.wait(0.1)
    check("obj 6: UALLF's own objectives setting off: English", obj_off == whole_en, obj_off)
    G.HARNESS.addons.UALLF.loaded = False
    M.wait(0.1)
    none = pin(EN)
    G.HARNESS.addons.UALLF.loaded = True
    M.wait(0.1)
    check("obj 7: UALLF not loaded (no source): English", none == whole_en, none)
    other = pin(EN[:1] + (OTHER,))
    check("obj 8: a line that is not the tracked quest's objective keeps the whole text as typed",
          other == EN[0] + "\n" + OTHER, other)
    c.H.combat = True
    w0 = pin(EN[1:])
    c.H.combat = False
    M.wait(3.5)
    w1 = flow_wp.S.t(M, "pin")
    check("obj 10: in combat (not now): English, ours a few seconds after, no 'wait' kept",
          (w0, w1) == ("\n".join(EN[1:]), "\n".join(UA[1:])), (w0, w1))
    boxes = session.cyr_boxes(c)
    check("obj 11: no boxes", not boxes, boxes[:3])
    errs = c.errors()
    check("obj 11: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))


DECOY = r"""
local f = CreateFrame("Frame", nil, ObjectiveTrackerFrame) f.id = 66   -- a quest block's line, as UALLF's own
local s = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
hooksecurefunc(s, "SetText", function() end)       -- another addon's hook on a tracker line: never answers
"""


def decoy(check):
    """obj 12: another addon's hooked tracker line is met first: its hook answers no canary, so the route looks on and
    asks through UALLF's line (core only: UADD alone, the decoy, then the UALLF stand-in)."""
    c = loader.Client([loader.Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], None, "enUS")
    c.start()
    c.H.pump(60)
    c.lua.execute(DECOY)
    c.lua.execute(UALLF.encode("utf-8"))
    route = c.lua.globals().UADD.UALL.Objective
    first = route(lua_str(EN[0]))
    c.H.step(0.1)
    got = route(lua_str(EN[0]))
    got = txt(got[0] if isinstance(got, tuple) else got)
    check("obj 12: another addon's hooked tracker line met first: the route looks on and answers", got == UA[0],
          (first, got))


def run(check, facts=None, cuts=None):
    if not module_there():
        return check("obj: UADD_WaypointUI is there", False, "no UADD_WaypointUI/UADD_WaypointUI.toc")
    src = rows()
    p = src and picks(src, *shipped())
    if not p:
        return check("obj: skipped (Waypoint UI is not installed or too little shipped)", True, "")
    plain = None
    if cuts:
        plain, loader.read_text = _cut(cuts)
    try:
        _run(check, p)
        decoy(check)
    finally:
        if plain:
            loader.read_text = plain


def run_checks(cuts=None):
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("wp: " + name, bool(ok), str(detail)))
    run(check, None, cuts)
    return checks, {}


ODD = (None, 42, "", "\n", EN[0] + "\n", "|cff00ff00" + EN[1] + "|r", "Ж", "x" * 300, "0/9 " + "Zorbel Mage slain",
       UNKNOWN, HALF, " " + EN[2], "0/1 Zorbel Medic slain (Complete)", "1/2 убито: Зорбельський медик")
MODES = (None, None, "throw", "twice", "huge", "number")


def shake(check, seed):
    """The chaos case: the real route (UADD/uall_obj.lua) fed odd texts while UALLF's hook throws, writes twice, writes
    2000 letters or a number, its settings flip, combat and the key come and go. No error of ours, every answer nil or
    whole Cyrillic, and after it all a known line is ours again (the probe is not stuck)."""
    import random
    rnd = random.Random(seed)
    c = loader.Client([loader.Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], None, "enUS")
    c.start()
    c.H.pump(60)
    L = c.lua
    L.execute(UALLF.encode("utf-8"))
    G, bad = L.globals(), []
    route = G.UADD.UALL.Objective
    for _ in range(300):
        G.WPOBJ.mode = rnd.choice(MODES)
        c.H.combat = rnd.random() < 0.1
        c.H["keys"]["SHIFT"] = rnd.random() < 0.1
        G.UALLFSettingsDB["quests.objectives"] = False if rnd.random() < 0.1 else None
        G.UALLFSettingsDB.enabled = rnd.random() > 0.05
        v = rnd.choice(ODD)
        got = route(lua_str(v) if isinstance(v, str) else v)
        ua = got[0] if isinstance(got, tuple) else got
        s = txt(ua) if isinstance(ua, (bytes, str)) else ua
        if s is not None and (not isinstance(s, str) or any(ch.isascii() and ch.isalpha() for ch in s)
                              or "\n" in s or "|" in s or not any("Ѐ" <= ch <= "ӿ" for ch in s)):
            bad.append((v, s))
        if rnd.random() < 0.3:
            c.H.step(0.1)
    G.WPOBJ.mode, c.H.combat, G.UALLFSettingsDB.enabled = None, False, True
    c.H["keys"]["SHIFT"] = False
    G.UALLFSettingsDB["quests.objectives"] = None
    c.H.pump(240)
    got = route(lua_str("0/7 Zorbel Hunter slain"))
    last = txt(got[0] if isinstance(got, tuple) else got)
    check("chaos: objective route: every answer nil or whole Cyrillic", not bad, f"{bad[:3]} | seed {seed}")
    check("chaos: objective route: a known line ours after the shake (probe not stuck)",
          last == "0/7 убито: Зорбельський мисливець", f"{last!r} | seed {seed}")
    errs = [m[:120] for _, m, _ in c.errors() if "chaos objective" not in m]
    check("chaos: objective route: no Lua error of ours", not errs, "; ".join(errs[:2]) + f" | seed {seed}")


W, O, MOD ="UADD_WaypointUI/Words.lua", "UADD/uall_obj.lua", "UADD_WaypointUI/Module.lua"


def proofs():
    """(step, cuts): each step with its fix taken out, in memory only."""
    return [("obj 1", {W: ("    if isObj then return ouk, owait end\n", "")}),                 # no objectives look
            ("obj 2", {W: ("if not uk and not wait then return true, nil end", "uk = uk or part")}),   # half lines
            ("obj 2", {O: ('if ua:find("[%a\\n|]") or not', "if not")}),                       # a half answer kept
            ("obj 3", {MOD: ("    U.SafeCall(ns.Screen.Restore)\n    U.SafeCall(ns.Fonts.Off)", "    U.SafeCall(ns.Fonts.Off)")}),
            ("obj 4", {MOD: ("if U.originalShown then U.SafeCall(ns.Screen.Restore) else", "if U.originalShown then else")}),
            ("obj 5", {O: ("wipe(cache) cacheN = 0 verified", "verified")}),                    # kept past the switch
            ("obj 6", {O: ('s["quests.tracker"] == false or s["quests.objectives"] == false',
                           's["quests.tracker"] == false')}),                                   # its setting ignored
            ("obj 7", {O: ("wipe(cache) cacheN = 0 verified", "verified")}),
            ("obj 9", {O: ("if hit ~= nil then return Put(hit, count) end", "")}),                   # no memo
            ("obj 10", {O: ("if not ua and wait then return nil, true end", "")}),              # a "wait" kept
            ("obj 12", {O: ("if fs then dud[fs] = true wipe(borrowed) end", "")})]              # stuck on the decoy


if __name__ == "__main__":
    if "--prove" in sys.argv:
        bad = 0
        for step, cuts in proofs():
            try:
                cs, _ = run_checks(cuts)
                failed = [x.name for x in cs if x.name.startswith("wp: " + step + ":") and not x.ok]
            except Exception as e:                      # the cut itself broke the flow: no proof
                failed = []
                print(f"  flow stopped: {e!r}"[:300])
            print(("proof ok  " if failed else "PROOF BAD ") + step + ": " + "; ".join(failed)[:300])
            bad += not failed
        sys.exit(1 if bad else 0)
    cs, _ = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
