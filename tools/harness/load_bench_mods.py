"""What five modules cost in a minute of normal play (docs/LESSONS11.md lesson 84): ForeverXP Bar, Mastercraft,
LayerSwap and OpenMap (and the Dungeon Journal when the bench loads it). The whole bench of load_bench.py (every
module, the core, the stand-ins), then tools/harness/load_bench_mods.lua:

  idle   one minute of frames with every window of theirs closed (10 s counted, x6): their tickers, OnUpdate,
         timers and screen walks
  tips   one minute of other tooltips: 120 (a unit, a spell, a button), each shown 10 frames
  item   one minute with a bag item's tooltip hovered 12 s (60 fills), the rest of load_bench.py's lines
  open   per module, its windows open, then 10 s of frames: what a window costs while it stays open (x6)

Before any path, one-time jobs end (LB.modSettle, lesson 87: with a name source on, Attune's name collection, about
5M steps once, was billed to `tips`). Each path: all of UADD's steps (row "UADD (all)"), each module's VM steps (the module column of load_bench.py) and the client's C calls it makes (fonts
put on texts, fonts read, texts set, texts read, timers made, walks of regions or children, EnumerateFrames).
tools/test_load_bench_mods.py holds the budgets and the mutants.

  python3 tools/harness/load_bench_mods.py
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import load_bench  # noqa: E402
from loader import read_text, txt  # noqa: E402

MODS = ("UADD_ForeverXPBar", "UADD_Mastercraft", "UADD_DungeonJournal", "UADD_LayerSwap", "UADD_OpenMap")
ALL = "UADD (all)"
KINDS = ("font", "getfont", "text", "gettext", "timer", "walk", "enum", "loaded")
# path: (Lua function, times it is counted for its minute)
PATHS = {"idle": ("modIdle", 6), "tips": ("modTips", 1), "item": ("modItem", 1)}


SOURCES = ("none", "uallf", "cua", "both")      # name sources: neither, UALL Forever, ClassicUA, both


def _client_class(sources):
    """load_bench's client, with this file's Lua and the name sources' stand-ins in place before the game starts."""
    real = load_bench.client_class

    def made(notes):
        base = real(notes)

        def start(self):
            self.lua.execute(read_text(os.path.join(HERE, "load_bench_mods.lua")))
            self.H.loadbench.modSources(sources)
            return base.start(self)
        return type("ModsClient", (base,), {"start": start})
    return made


class ModsBench:
    def __init__(self, cuts=(), sources="none"):
        assert sources in SOURCES, sources
        real = load_bench.client_class
        load_bench.client_class = _client_class(sources)
        try:
            self.b = load_bench.Bench(cuts=cuts)
        finally:
            load_bench.client_class = real
        self.sources = sources
        self.LB = self.b.LB
        self.LB.modSetup()
        self.settled = tuple(self.LB.modSettle())   # (seconds, all ended): one-time jobs end first (lesson 87)
        self.loaded = {a.name for a in self.b.mods}
        self.results = {}       # path -> module -> {"steps": n, kind: calls}

    def _path(self, name, fn, times, *args):
        LB = self.LB
        calls = {}
        def both(*a):
            calls["c"] = txt(LB.modCount(fn, *a))
        r = self.b.count(name, both, *args)
        steps = dict(r["mods"])
        out = {m: {"steps": steps.get(m, 0) * times} for m in MODS if m in self.loaded}
        out[ALL] = {"steps": r["uadd"] * times}     # all of UADD on this path (core and every module)
        for line in calls["c"].split("\n"):
            if line:
                m, k, n = line.split("\t")
                if m in out:
                    out[m][k] = out[m].get(k, 0) + int(n) * times
        self.results[name] = out
        return out

    def run(self, only=None):
        for name, (fn, times) in PATHS.items():
            if only is None or name in only:
                self.LB.closeAll()
                self._path(name, getattr(self.LB, fn), times)
        for m in MODS:
            key = "open " + m
            if m not in self.loaded or (only is not None and key not in only and "open" not in only):
                continue
            self.LB.closeAll()
            if self.LB.modOpen(m):
                self._path(key, self.LB.modOpenIdle, 6)
            self.LB.closeAll()
        return self.results

    def table(self):
        out = [f"{'path':26} {'module':22} {'steps/min':>10} " + " ".join(f"{k:>7}" for k in KINDS)]
        for name, per in self.results.items():
            for m, r in sorted(per.items(), key=lambda x: -x[1]["steps"]):
                out.append(f"{name:26} {m:22} {r['steps']:>10} " + " ".join(f"{r.get(k, 0):>7}" for k in KINDS))
        return "\n".join(out)


def main(argv):
    a = ModsBench()
    a.run()
    print(a.table())
    for n in a.b.notes:
        print("note  " + n)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
