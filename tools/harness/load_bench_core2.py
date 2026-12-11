"""What three core files cost in a minute of normal play (docs/LESSONS11.md lesson 84; the owner's CPU record of
2026-12-10: BoxGuard's slowest 1 s tick 8-9 ms in every session, Walk OnSet 5-29 a second, a Walk pass of 72 ms).
The whole bench of load_bench.py (every module, the core, the stand-ins), then tools/harness/load_bench_core2.lua:

  tip      5 item tooltips a second (30 lines each), for a minute: UADD/TipMissed.lua's steps
  sweep    3000 shown texts in our font that the box guard (UADD/BoxGuard.lua) watches, 20 of them changed a second
           and 20 set again unchanged (another addon's counters), counted frame by frame over 10 s after 100 s of
           warm-up: the dearest frame (a stutter is one frame's work) and the sum, x6 for the minute
  walkset  a walked window's texts set by the addon 20 times a second for a minute: its English again (ours goes
           back on), and a counter with no word of ours
  walk     a 4000-frame window walked from its root (UADD/Walk.lua, WalkJob.lua), frame by frame: the dearest frame
  part     the same window walked whole by the module's own W.Walk(f) (one frame)

Each: UADD's VM steps (load_bench.py's counter) and the client's C work the steps do not see, billed to the UADD file
that called it: GetUnboundedStringWidth, SetFont, GetFont, GetText, SetText, IsVisible, GetRegions, GetChildren, and
timers made (C_Timer). The C calls are counted in a second, separate pass of the same play (the counter's own
work would else be billed to UADD). tools/test_load_bench_core2.py holds the budgets and the mutants.

  python3 tools/harness/load_bench_core2.py
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import load_bench  # noqa: E402
from loader import read_text, txt  # noqa: E402

LIVE, WARM, FRAMES = 3000, 100, 600     # the sweep: shown texts, warm-up seconds, frames counted (10 s at 60 fps)
SETS = 1200                             # walkset: 20 a second for a minute
WALK, PUMP = 4000, 60
MINE = ("UADD/BoxGuard.lua", "UADD/Walk.lua", "UADD/WalkJob.lua", "UADD/TipMissed.lua", "UADD/BoxChars.lua")


def _calls(s):
    out = {}
    for line in txt(s).split("\n"):
        if line:
            k, n = line.rsplit("\t", 1)
            out[k] = int(n)
    return out


def _sum(calls, file=None, kind=None):
    return sum(n for k, n in calls.items() if (file is None or k.startswith(file + " "))
               and (kind is None or k.endswith(" " + kind)))


def _hooks(r, prefixes):
    return sum(n for k, n in r["hooks"] if k.startswith(prefixes))


class Core2Bench:
    def __init__(self, cuts=()):
        self.b = load_bench.Bench(cuts=cuts)
        self.b.c.lua.execute(read_text(os.path.join(HERE, "load_bench_core2.lua")))
        self.LB, self.H = self.b.LB, self.b.c.H
        self.results, self.notes = {}, []

    def tip(self):
        LB = self.LB
        r = self.b.count("tip", LB.tooltip, 5)
        calls = _calls(LB.c2(LB.tooltip, 5))
        LB.tooltip(0)
        files = dict(r["files"])
        self.results["tip"] = {"steps": files.get("UADD/TipMissed.lua", 0) * 60,
                               "hooks": _hooks(r, ("UADD/TipMissed.lua:",)) * 60,
                               "c": _sum(calls, "UADD/TipMissed.lua") * 60, "uadd": r["uadd"] * 60}

    def _frames(self, fn, count_c):
        """FRAMES frames of fn(); per frame the box guard's steps (BoxGuard.lua and the BoxChars.lua it calls) or,
        with count_c, its C calls. Returns (dearest frame, sum, dearest frame's UADD steps or C-call dict)."""
        LB, worst, total, at = self.LB, 0, 0, None
        self.c_all = {}
        for i in range(FRAMES):
            if count_c:
                calls = _calls(LB.c2(fn, *self._args(i)))
                n = _sum(calls, "UADD/BoxGuard.lua") + _sum(calls, "UADD/BoxChars.lua")
                extra = calls
                for k, v in calls.items():
                    self.c_all[k] = self.c_all.get(k, 0) + v
            else:
                r = self.b.count("sweep", fn, *self._args(i))
                f = dict(r["files"])
                n = f.get("UADD/BoxGuard.lua", 0) + f.get("UADD/BoxChars.lua", 0)
                extra = r["uadd"]
            total += n
            if n >= worst:
                worst, at = n, extra
        return worst, total, at

    @staticmethod
    def _args(i):
        return (1, 1) if i % 3 == 0 else (0, 0)      # 20 changed and 20 unchanged sets a second

    def sweep(self):
        LB = self.LB
        w = LB.c2live(LIVE)
        LB.idle(WARM, 1.0)
        worst, total, frame_uadd = self._frames(LB.c2frame, False)
        cworst, ctotal, cframe = self._frames(LB.c2frame, True)
        self.results["sweep"] = {"worst": worst, "steps": total * 6, "frame_uadd": frame_uadd,
                                 "c_worst": cworst, "c": ctotal * 6,
                                 "fonts": (_sum(self.c_all, "UADD/BoxGuard.lua", "SetFont")
                                           + _sum(self.c_all, "UADD/BoxGuard.lua", "GetFont")) * 6,
                                 "timers": _sum(self.c_all, "UADD/BoxGuard.lua", "timer") * 6,
                                 "width": _sum(cframe, "UADD/BoxGuard.lua", "GetUnboundedStringWidth"),
                                 "c_frame": {k: n for k, n in cframe.items() if k.startswith(MINE)}}
        self.notes.append(f"sweep: {w} of {LIVE} texts watched; the dearest frame's C calls: "
                          + ", ".join(f"{k} {n}" for k, n in sorted(cframe.items()) if k.startswith(MINE)))

    def walkset(self):
        LB = self.LB
        made, _ = LB.c2walkSetup("Core2Small", 401)
        LB.c2walkLater("Core2Small")
        LB.idle(30, 1 / 60)
        done, want = LB.c2walkDone("Core2Small")
        out = {}
        for name, same, new in (("same", 1, 0), ("new", 0, 1)):
            r = self.b.count("walkset", LB.c2walkSet, "Core2Small", same, new, SETS)
            calls = _calls(LB.c2(LB.c2walkSet, "Core2Small", same, new, SETS))
            out[name] = _hooks(r, ("UADD/Walk.lua:",))
            out[name + "_c"] = _sum(calls, "UADD/Walk.lua")
            out[name + "_uadd"] = r["uadd"]
            self.notes.append(f"walkset {name}: files " + ", ".join(f"{k} {n}" for k, n in r["files"][:6])
                              + "; C " + ", ".join(f"{k} {n}" for k, n in sorted(calls.items())))
        done2, _ = LB.c2walkDone("Core2Small")
        out["done"] = (int(done), int(done2), int(want))
        self.results["walkset"] = out
        self.notes.append(f"walkset: {made} frames, ours on {done} of {want} before and {done2} after the sets")

    def walk(self):
        LB, H = self.LB, self.H
        LB.c2walkSetup("Core2Big", WALK)
        LB.c2walkLater("Core2Big")
        worst, total, cworst = 0, 0, 0
        for _ in range(PUMP):
            r = self.b.count("walk", H.step, 1 / 60)
            n = _hooks(r, ("UADD/Walk.lua:", "UADD/WalkJob.lua:"))
            total, worst = total + n, max(worst, n)
        done, want = LB.c2walkDone("Core2Big")
        LB.c2walkSetup("Core2BigC", WALK)
        LB.c2walkLater("Core2BigC")
        ctotal = 0
        for _ in range(PUMP):
            calls = _calls(LB.c2(H.step, 1 / 60))
            n = _sum(calls, "UADD/Walk.lua") + _sum(calls, "UADD/WalkJob.lua")
            ctotal, cworst = ctotal + n, max(cworst, n)
        self.results["walk"] = {"worst": worst, "steps": total, "c_worst": cworst, "c": ctotal,
                                "done": (int(done), int(want))}
        LB.c2walkSetup("Core2Part", WALK)
        r = self.b.count("part", LB.c2walkPart, "Core2Part")
        self.results["part"] = {"worst": _hooks(r, ("UADD/Walk.lua:", "UADD/WalkJob.lua:"))}

    def run(self, only=None):
        for name in ("tip", "sweep", "walkset", "walk"):
            if only is None or name in only:
                getattr(self, name)()
        return self.results

    def table(self):
        out = []
        for name, r in self.results.items():
            out.append(f"{name}: " + ", ".join(f"{k} {v}" for k, v in r.items()))
        return "\n".join(out + [f"note  {n}" for n in self.notes + self.b.notes])


def main(argv):
    a = Core2Bench()
    a.run(argv or None)
    print(a.table())
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
