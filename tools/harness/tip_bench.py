"""The GameTooltip line path with every module loaded (load_bench.py's game): missed off and on, the same item
refilled and new items. A fill: 10 game lines (SetBagItem, from the game's own code) + 3 lines from each of Pawn,
Auctionator, RoadToSixty, TomTom, OneForAll, Details and BenchOther (each a chunk under its folder, so the stack
names it). Prints UADD VM steps, debugstack calls, os.clock ms, steps by module/hook/file, and a digest of the output
(every line's text after each fill + every U.Missed call), so a changed core can be compared for the same output.
  python3 tools/harness/tip_bench.py [--top N] [--base REV] [--dump TAG]
--base REV: the tooltip core files (FILES) as they are in git REV (e.g. HEAD), the rest as on disk.
--dump TAG: writes the digest to digest_TAG.txt at the repo root (git-ignored local/ when run in a scratch copy).
tools/test_tip_shared.py holds the budget (lesson 84: one stack read per tooltip call, shared by all modules).
"""
import hashlib
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))

import load_bench  # noqa: E402
import session  # noqa: E402
from loader import read_text, txt  # noqa: E402

# the tooltip core files --base swaps (HashTwins.lua with Hash.lua: one key on both, lesson 92)
FILES = ("TipWait.lua", "Lines.lua", "TipMissed.lua", "HashTwins.lua", "Hash.lua")

LUA = r"""
local LB, H = ...
local tip = GameTooltip
local ADD = [[
local tip, lines = ...
for i = 1, #lines do local l = lines[i] if l[2] then tip:AddDoubleLine(l[1], l[2]) else tip:AddLine(l[1]) end end]]
local function Chunk(folder) return loadstring(ADD, "@AddOns/" .. folder .. "/BenchTip.lua") end
-- the folders whose modules hook GameTooltip lines, plus others
local FOLDERS = { "Pawn", "Auctionator", "RoadToSixty", "TomTom", "OneForAll", "Details", "BenchOther" }
local adders = {}
for j, f in ipairs(FOLDERS) do adders[j] = Chunk(f) end
local GAME = loadstring([[
local tip, adders, lines, k = ...
tip:SetOwner(UIParent, "ANCHOR_NONE")
tip:SetBagItem(0, k)
for j = 1, #adders do adders[j](tip, lines[j]) end
tip:Show()]], "@Interface/FrameXML/BenchBag.lua")
local B = {}
local log = {}
local um = UADD.Missed
UADD.Missed = function(key, text, ...) log[#log + 1] = "M\t" .. tostring(key) .. "\t" .. tostring(text) return um(key, text, ...) end
local function Lines(k)
    local out = {}
    for j, f in ipairs(FOLDERS) do
        local l = {}
        for i = 1, 3 do
            if i == 3 then l[i] = { f .. " gizmo " .. i .. ":", (k % 50 + i) .. "g" }
            else l[i] = { f .. " wobble note " .. i .. " of item " .. k } end
        end
        out[j] = l
    end
    return out
end
local function Snap()
    for i = 1, tip:NumLines() do
        local L, R = _G["GameTooltipTextLeft" .. i], _G["GameTooltipTextRight" .. i]
        log[#log + 1] = "L" .. i .. "\t" .. tostring(L and L:GetText()) .. "\t" .. tostring(R and R:GetText())
    end
end
-- same: one item refilled n times; new: n different items, each filled once
function B.same(n) local ls = Lines(7) for _ = 1, n do GAME(tip, adders, ls, 7) end end
function B.new(n, base) for i = 1, n do local k = (base or 0) + i GAME(tip, adders, Lines(k), k) end end
function B.snapSame(n) local ls = Lines(7) for _ = 1, n do GAME(tip, adders, ls, 7) Snap() end end
function B.snapNew(n, base) for i = 1, n do local k = (base or 0) + i GAME(tip, adders, Lines(k), k) Snap() end end
function B.log() return table.concat(log, "\n") end
function B.reset() log = {} end
function B.missed(on) SlashCmdList.UADD(on and "missed on" or "missed off") end
function B.time(fn, ...) local t = os.clock() fn(...) return (os.clock() - t) * 1000 end
function B.count() return UADD.PerfN and UADD.PerfN.tip or 0 end
return B
"""


def base_cuts(rev):
    """Load cuts that serve FILES as git `rev` has them (the files on disk stay)."""
    cuts = []
    for name in FILES:                  # real text (UTF-8): load_bench._cut turns it into the Lua state's bytes
        with open(os.path.join(session.REPO, "UADD", name), encoding="utf-8", newline="") as f:
            old = f.read()
        got = subprocess.run(["git", "-C", session.REPO, "show", f"{rev}:UADD/{name}"], capture_output=True)
        if got.returncode and name == "HashTwins.lua":
            new = "UADD = UADD or {}\n"     # a rev before twins: its Hash.lua hashes every text plain
        else:
            got.check_returncode()
            new = got.stdout.decode("utf-8")
        if new != old:
            cuts.append(("UADD", name, old, new))
    return cuts


def make(cuts=()):
    """(bench, B): every module loaded, the bench's Lua (above) in it."""
    b = load_bench.Bench(cuts)
    return b, b.c.lua.execute(LUA, b.LB, b.c.H)


def digest(B):
    """{missed on?: the output}: 10 new items, then one item 5 times, missed off and then on."""
    out, base = {}, 1000
    for on in (False, True):
        B.missed(on)
        B.reset()
        B.snapNew(10, base)
        B.snapSame(5)
        base += 100
        out[on] = txt(B.log())
    return out


def stacks(b, B, on, n=20, base=5000, p=load_bench.P):
    """debugstack calls and UADD steps for n new items, then for one item filled n times (missed on or off).
    p: how fine the second is counted (1: every step, exact; load_bench.Bench.count)."""
    B.missed(on)
    new = b.count(f"new {on}", B.new, n, base)
    same = b.count(f"same {on}", B.same, n, p=p)
    return new, same


def main(argv):
    top = int(argv[argv.index("--top") + 1]) if "--top" in argv else 4
    cuts = base_cuts(argv[argv.index("--base") + 1]) if "--base" in argv else ()
    b, B = make(cuts)
    print("; ".join(b.notes[:2]), "| load errors", b.load_errors, "| files from --base:", len(cuts), b.cuts_made)
    d = digest(B)
    for on in (False, True):
        s = d[on]
        print(f"digest missed={'on' if on else 'off'}: {hashlib.sha1(s.encode()).hexdigest()[:12]} "
              f"lines {s.count(chr(10)) + 1}, missed notes {sum(1 for l in s.split(chr(10)) if l.startswith('M'))}")
    if "--dump" in argv:
        tag = argv[argv.index("--dump") + 1]
        with open(os.path.join(session.REPO, f"digest_{tag}.txt"), "w", encoding="utf-8") as f:
            f.write(d[False] + "\n=====\n" + d[True])
    base = 2000
    for on in (False, True):
        B.missed(on)
        for name, fn, args in (("same x20", B.same, (20,)), ("new x20", B.new, (20, base))):
            base += 100
            r = b.count(f"{name} {on}", fn, *args)
            ms = B.time(fn, *(args if name.startswith("same") else (20, base + 50)))
            base += 100
            print(f"missed={'on ' if on else 'off'} {name}: uadd steps {r['uadd']}, all {r['all']}, "
                  f"debugstack {r['debugstack']}, ms(os.clock, unhooked rerun) {ms:.1f}")
            print("   mods: " + ", ".join(f"{k} {n}" for k, n in r["mods"][:top]))
            print("   hooks: " + ", ".join(f"{k} {n}" for k, n in r["hooks"][:top]))
            print("   files: " + ", ".join(f"{k} {n}" for k, n in r["files"][:top + 4]))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
