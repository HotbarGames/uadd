"""The frames scenario's "first" count of tools/test_load_bench.py (docs/LESSONS11.md lesson 84): its budget and
its two mutants, added to that file's MORE and MUTANTS by add(more, mutants, have_lupa)."""
import os

HERE = os.path.dirname(os.path.abspath(__file__))

# Frames' "first" (2026-12-11, run alone): the steps in each */Module.lua (ns.On) and in SPF's two new-text handlers
# (UADD/SpfDots.lua, UADD_ShortestPathForever/Screen.lua) for the 200 frames of another addon: about 79674 -> 46256
# (the core reads the locale once, U.EnglishClient; SPF's handler reads a frame's name, kind and parent once; SpfDots
# takes the parent's kept answer); UADD 327957 -> 293412 (frames budget 505000 -> 355000). The whole count's x1.2 slack would hide such a cut, so this
# one has its own budget, x1.12. Mutants: each module reads the locale again on each ns.On; SpfDots walks each time.
FIRST = 52000
EN_DEF = ("local english = U.EnglishClient == true          -- the core read the client's language once (lesson 84)\n"
          "local function EnglishClient() return english end\n")
EN_OLD = ('local function EnglishClient()\n    local l = type(GetLocale) == "function" and GetLocale() or "enUS"\n'
          '    return l == "enUS" or l == "enGB"\nend\n')
EN_ON = "function ns.On() return ready and db ~= nil and db.enabled == true and english end\n"


def _locale_cuts(have_lupa):
    """The two cuts in each Module.lua of the modules the bench loads (their required addons have stand-ins)."""
    if not have_lupa:
        return []
    import load_bench
    out = []
    for m in sorted(a.name for a in load_bench.addons()[1]):
        p = os.path.join(os.path.dirname(HERE), m, "Module.lua")
        s = open(p, encoding="utf-8").read() if os.path.isfile(p) else ""
        if s.count(EN_DEF) == 1 and s.count(EN_ON) == 1:
            out += [(m, "Module.lua", EN_DEF, EN_OLD),
                    (m, "Module.lua", EN_ON, EN_ON.replace("and english end", "and EnglishClient() end"))]
    return out


def add(more, mutants, have_lupa):
    more[("frames", "first")] = FIRST
    mutants["locale each call"] = ("frames.first", _locale_cuts(have_lupa))
    mutants["dots walk"] = ("frames.first", [      # SpfDots walks a new text's parents again, not the parent's answer
        ("UADD", "SpfDots.lua", "    if known ~= nil and theirs[f] == nil and", "    if false and"),
    ])
