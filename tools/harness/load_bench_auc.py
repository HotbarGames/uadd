"""What UADD_Auctionator costs in a minute of play, path by path (docs/LESSONS11.md lesson 84; the owner's CPU
record of 2026-12-10 had it above Auctionator itself). The whole bench of load_bench.py (every module, the core, the
stand-ins), then tools/harness/load_bench_aucplay.lua:

  closed   one minute with the auction house closed: a bag item's tooltip with Auctionator's price lines refilled
           60 times (12 s of hovering), 120 other tooltips (no item, other addons' double lines), 60 s of frames
           (10 s counted, x6)
  hover    the owner's idle minute: a bag item's tooltip refilled 5 times a second, chat, prints, bag events (x5)
  browse   one minute with the auction house open: load_bench.py's busy `auction` second, x60

Each path: UADD_Auctionator's own VM steps (the module column of load_bench.py), all of UADD's, its dearest hooks,
and the client's C work it makes (Show calls, fonts put on texts, texts set, timers made).
tools/test_load_bench_auc.py holds the budgets and the mutants.

  python3 tools/harness/load_bench_auc.py
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import load_bench  # noqa: E402
from loader import read_text  # noqa: E402

MOD = "UADD_Auctionator"
# path: (Lua function, times it is counted for its minute)
PATHS = {"item": ("playItem", 1), "other": ("playOther", 1), "idle": ("playIdle", 6), "browse": ("playBrowse", 60),
         "list": ("playList", 60), "hover": ("playHover", 5)}
MINUTES = {"closed": ("item", "other", "idle"), "browse": ("browse",), "list": ("list",), "hover": ("hover",),
           "tips": ("other",)}     # tips: the closed minute's tooltips that are not Auctionator's alone


class AucBench:
    def __init__(self, cuts=()):
        self.b = load_bench.Bench(cuts=cuts)
        c = self.b.c
        c.lua.execute(read_text(os.path.join(HERE, "load_bench_aucplay.lua")))
        self.LB = self.b.LB
        self.ready = bool(self.LB.playSetup())
        self.results = {}

    def path(self, name):
        fn, times = PATHS[name]
        if name == "browse" and not self.LB.aucSetup():
            return None
        if name == "list" and not self.LB.playListSetup():
            return None
        r = self.b.count(name, getattr(self.LB, fn))
        show, font, text, timer = self.LB.playCounts()
        mshow, mfont, mtext, mtimer = self.LB.playOurs()
        where = []
        for line in load_bench.txt(self.LB.playWhere()).split("\n"):
            if line:
                k, n = line.rsplit("\t", 1)
                where.append((k, int(n) * times))
        out = {"mod": dict(r["mods"]).get(MOD, 0) * times, "uadd": r["uadd"] * times,
               "show": int(show) * times, "font": int(font) * times, "text": int(text) * times,
               "timer": int(timer) * times,
               # the same C calls made with a function of the module on the stack (what it makes the client do)
               "ours": {"show": int(mshow) * times, "font": int(mfont) * times, "text": int(mtext) * times,
                        "timer": int(mtimer) * times},
               "where": where[:8],
               "hooks": [(k, n * times) for k, n in r["hooks"] if k.startswith(MOD + "/")][:6],
               "files": [(k, n * times) for k, n in r["files"] if k.startswith(MOD + "/")][:6]}
        self.results[name] = out
        return out

    def run(self, only=None):
        if not self.ready:
            return {}
        for name in ("item", "other", "idle", "hover", "browse", "list"):     # the auction house opens last
            if only is None or name in only:
                self.path(name)
        return self.results

    def minute(self, which):
        return sum(self.results[p]["mod"] for p in MINUTES[which] if p in self.results)

    def table(self):
        out = [f"{'path':7} {MOD + ' steps/min':>28} {'UADD steps/min':>15} {'show':>5} {'fonts':>6} "
               f"{'texts':>6} {'timers':>6}   (ours: show fonts texts timers)"]
        for name in sorted(self.results, key=lambda n: -self.results[n]["mod"]):
            r = self.results[name]
            o = r["ours"]
            out.append(f"{name:7} {r['mod']:>28} {r['uadd']:>15} {r['show']:>5} {r['font']:>6} {r['text']:>6} "
                       f"{r['timer']:>6}   {o['show']:>5} {o['font']:>5} {o['text']:>5} {o['timer']:>5}")
        out.append(f"minute closed: {self.minute('closed')} {MOD} steps; minute browsing: {self.minute('browse')}")
        for name, r in self.results.items():
            out.append(f"{name}: hooks: " + ", ".join(f"{k} {n}" for k, n in r["hooks"]))
            out.append(f"{name}: files: " + ", ".join(f"{k} {n}" for k, n in r["files"]))
            out.append(f"{name}: C calls from: " + ", ".join(f"{k} {n}" for k, n in r["where"]))
        return "\n".join(out)


def main(argv):
    a = AucBench()
    if not a.ready:
        print("the Auctionator stand-in is not loaded: nothing counted")
        return 1
    a.run()
    print(a.table())
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
