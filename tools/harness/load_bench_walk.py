"""The core walker's dearest frame, per kind of walk the modules make (docs/LESSONS11.md lesson 84; the owner's CPU
record of 2026-12-10: Walk passes of 72-78 ms, OneForAll, and 14-22 ms, Details). The whole bench of load_bench.py
(every module, the core, the stand-ins), then tools/harness/load_bench_walk.lua. Each window is made of panels of
rows (a Button and its text, every 4th one a word of ours); sizes as the modules meet them:

  roots    a 4000-frame window walked from its root (W.Later: a window's OnShow, a new frame, "on")
  part     a 4000-frame page walked by the module's own W.Walk(f) (OneForAll's kept pages fill the walker's 4000)
  pages    8 kept pages of 500 frames, every second panel hidden, each W.Walk'd in the same frame (OneForAll's and
           Leatrix's WalkShown: every page shown that frame)
  page     a 500-frame options page (Details', DBM's options page shown: W.Walk on the next frame)
  cool     a 2-frame cooltip of 2 x 30 lines (Details' Cooltip: W.Walk at once after it drew)
  card     a 25-frame card (Road to Sixty's card)

Per walk: UADD/Walk.lua's and WalkJob.lua's VM steps in the dearest frame (the walk's own call counted with the
frame it ran in), the frames it took, and the texts of ours on at once (right after the call) and at the end.
tools/test_load_bench_walk.py holds the budgets and the mutants.

  python3 tools/harness/load_bench_walk.py [walk ...]
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import load_bench  # noqa: E402

FILES = ("UADD/Walk.lua:", "UADD/WalkJob.lua:")
PUMP = 120
# name: (windows, panels, rows, every 2nd panel hidden, walked by roots (W.Later) or parts (W.Walk))
WALKS = {
    "roots": (1, 40, 99, False, "roots"),
    "part": (1, 40, 99, False, "part"),
    "pages": (8, 10, 49, True, "part"),
    "page": (1, 10, 49, False, "part"),
    "cool": (1, 2, 30, False, "part"),
    "card": (1, 2, 12, False, "part"),
}


class WalkBench:
    def __init__(self, cuts=()):
        self.b = load_bench.Bench(cuts=cuts)          # it runs load_bench_walk.lua too
        self.LB, self.H = self.b.LB, self.b.c.H
        self.results = {}

    def _steps(self, fn, *args):
        r = self.b.count("walk", fn, *args)
        return sum(n for k, n in r["hooks"] if k.startswith(FILES))

    def walk(self, name):
        LB, H = self.LB, self.H
        n, panels, rows, hidden, how = WALKS[name]
        tag = "Wk" + name.capitalize()
        made = LB.wkSetup(tag, n, panels, rows, hidden)
        first = self._steps(LB.wkLater if how == "roots" else LB.wkPart, tag)
        now = tuple(int(x) for x in LB.wkDone(tag))
        worst, frames = first, 1
        for i in range(PUMP):
            s = self._steps(H.step, 1 / 60)
            if s > 0:
                frames = i + 2
            worst = max(worst, s)
        end = tuple(int(x) for x in LB.wkDone(tag))
        self.results[name] = {"frames_made": made, "worst": worst, "first": first, "frames": frames,
                              "at_once": now, "end": end}

    def fan(self):
        """1000 frames another addon makes (load_bench's plates and rows): the steps of every module walker's
        OnNewFrame handler (Walk.lua) on the core's new-frame fan-out."""
        r = self.b.count("fan", self.LB.frames, 1000)
        files = dict(r["files"])   # the fan in WalkFan.lua, each walker's test in Walk.lua (split 2026-12-22)
        self.results["fan"] = {"walk_steps": files.get("UADD/Walk.lua", 0) + files.get("UADD/WalkFan.lua", 0),
                               "uadd": r["uadd"]}

    def run(self, only=None):
        for name in WALKS:
            if not only or name in only:
                self.walk(name)
        if not only or "fan" in only:
            self.fan()
        return self.results


def main(argv):
    a = WalkBench()
    for name, r in a.run(argv or None).items():
        print(f"{name}: " + ", ".join(f"{k} {v}" for k, v in r.items()))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
