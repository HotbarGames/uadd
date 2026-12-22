"""The cost of one second of play (docs/LESSONS11.md lesson 84): every UADD module and the core loaded at once, in
one English game, and the work UADD adds to scripted play counted in Lua VM steps (the same on any PC, not ms).

A time check of one call (clock.py) says nothing of how often the game makes that call, nor of all the hooks that
sit on one game path together. Here each scenario is one second of busy play, as the game would call us:

  tooltip   a bag item's tooltip refilled 5 times (30 lines: the item's own, set in C, then AddLine /
            AddDoubleLine from other addons, a line's SetText, Show)
  module    a module's hooked text that shows our Ukrainian set to its English 1000 times (a walked one first,
            else the first a module hooks; the note says whose)
  plain     one English text set 1000 times on another addon's plain text
  frames    200 nameplate frames and 200 frames of another addon made, each with a text (CreateFrame,
            CreateFontString, SetText)
  chat      50 chat lines (the chat event, then AddMessage)
  idle      10 s of frames with 3000 shown texts in our font that the box guard watches, divided by 10
            (Guard's and BoxGuard's tickers, one 10 s BoxGuard sweep, the modules' screen tickers)
  hold      the show-original key pressed, held past its wait, let go (low priority: once in a while)
  keyjudge  the same key held 1.5 s and let go with /uadd missed on (UADD/KeyJudge.lua looks before, held, after),
            2.5 s after; also counted: hooks that start in KeyJudge.lua or KeyJudgePress.lua (judge) and the
            lines of all three KeyJudge*.lua files (own)
  walk      a module's window of 4000 frames walked from its root, as its OnShow asks; counted frame by frame,
            the result is the walker's dearest frame (a stutter is one frame's work), the sum in the note
  auction   one busy second of Auctionator (60 frames): a bag item's tooltip refilled 5 times with its price lines,
            its open shopping list scrolled 10 times (20 rows each), the Selling tab's prices set every frame
            (load_bench_auc.lua); also counted: the tooltip's Show calls and the fonts put on texts (C work the
            steps do not see), UADD_Auctionator's own steps, and the sale's texts alone

A sample is taken every P VM steps; a sample with a UADD file on the stack is UADD's (a stand-in's work that
UADD called counts as UADD's, as the client's C work for that call would). Steps = samples x (P - 1).
Each scenario's UADD steps are listed by file (the innermost UADD file), by hook (the outermost UADD function,
file:line where it starts) and by module (the first UADD_ folder up the stack, else the core).

The stand-ins load (tools/harness/<addon>/), with the libraries their flows read from the installed addons at run
time (REAL_LOADERS, HELPERS); no addon's English is kept: every text here is made up. Questie is not loaded.
tools/test_load_bench.py holds the budgets and the mutants.

  python3 tools/harness/load_bench.py          the ranked table
  python3 tools/harness/load_bench.py --top 8  more lines per scenario
"""
import glob
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))

import load_bench_tip  # noqa: E402
import session  # noqa: E402
from loader import Addon, Client, lua_str, read_text, txt  # noqa: E402

P = 50                      # one sample per P VM steps
# Frames: 5x the samples (lesson 84 again, 2026-12-22): "first" moved -4% .. +2% with the seed at P, -0.3% .. +0.9% here
P_FRAMES = 10
SCENARIOS = ("tooltip", "module", "plain", "frames", "chat", "idle", "hold", "walk", "auction", "keyjudge")
LIVE = 3000                 # live texts on screen for the idle second
WALK_FRAMES, WALK_PUMP = 4000, 60   # the walk: a window of 4000 frames, then 60 frames pumped (one counted at a time)
# Deeper stand-ins (tools/harness/<dir>/<Addon>/) that flow_focus does not load; not these two:
SKIP_DEEP = ("eui/ref", "qoverride")


def _deps(toc):
    with open(toc, encoding="utf-8-sig") as f:
        for line in f:
            if line.lower().startswith(("## dependencies:", "## requireddeps:")):
                return [d.strip() for d in line.split(":", 1)[1].split(",") if d.strip()]
    return []


def addons():
    """[Addon] in load order: every stand-in in tools/harness/ (one and two folders deep), UADD, then each
    UADD module whose required addons are among them (Mastercraft and What's Training? always, as flow_focus)."""
    stand, names = [], set()
    tocs = sorted(glob.glob(os.path.join(HERE, "*", "*.toc"))) + sorted(glob.glob(os.path.join(HERE, "*", "*", "*.toc")))
    for toc in tocs:
        rel = os.path.relpath(toc, HERE).replace("\\", "/")
        name = os.path.splitext(os.path.basename(toc))[0]
        if name in names or name.startswith("UADD") or rel.startswith(SKIP_DEEP):
            continue
        names.add(name)
        stand.append(Addon(name, os.path.dirname(toc), session.FLAVOR))
    have = names | {"UADD"}
    mods = []
    for toc in sorted(glob.glob(os.path.join(session.REPO, "UADD_*", "UADD_*.toc"))):
        name = os.path.splitext(os.path.basename(toc))[0]
        if name in ("UADD_Mastercraft", "UADD_WhatsTraining") or all(d in have for d in _deps(toc)):
            mods.append(Addon(name, os.path.dirname(toc), session.FLAVOR))
    return stand + [Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)] + mods, mods


# The flows whose stand-in first runs the installed addon's own libraries and enUS locale (read at run time,
# never kept): their Client classes each load their own addon's files and hand the rest on (super()), so one
# class made of them all loads every one as its flow does.
REAL_LOADERS = (("flow_att_game", "AttClient"), ("flow_bagnon", "BgnClient"), ("flow_gm", "GmClient"),
                ("flow_pawn_game", "PawnClient"), ("flow_rarescanner", "RsClient"), ("flow_sal", "SalClient"),
                ("flow_scrap", "ScrapClient"), ("flow_wql", "WqlClient"), ("flow_wtw", "WtwClient"))


# The Lua each flow runs before its game starts (what its stand-in needs: globals, stubs, method tables).
SCENARIOS += ("watch",)     # the passive watch with the name net, its lent popup too (load_bench_watch.lua)
SCENARIOS += ("plates",)    # a fight's second of EllesmereUI enemy plates: 1000 name writes (load_bench_plates.lua)
SCENARIOS += ("tipclear",)  # the guard's look at 4 tooltips' lines a frame after each clear (load_bench_tip.py)
FIRST = ("UADD/SpfDots.lua", "UADD_ShortestPathForever/Screen.lua")   # frames' "first" count, with each Module.lua
HELPERS = ("flow_mastercraft.lua", "flow_whatstraining.lua", "flow_att.lua", "flow_att_ui.lua", "flow_bagnon.lua",
           "flow_gm.lua", "flow_pawn.lua", "flow_rarescanner.lua", "flow_scrap.lua", "flow_sal.lua", "flow_wql.lua",
           "flow_wtw.lua", "flow_rts.lua")


def client_class(notes):
    import importlib
    bases = []
    for mod, cls in REAL_LOADERS:
        try:
            bases.append(getattr(importlib.import_module(mod), cls))
        except Exception as e:          # its addon is not installed here: its stand-in loads as it can
            notes.append(f"{cls} not used: {type(e).__name__}: {str(e)[:80]}")
    return type("BenchClient", tuple(bases) + (Client,), {})


def _cut(c, cuts):
    """Serves UADD files with `cuts` [(addon, file, old text, new text)] made as they load (the file on disk
    stays). Returns a function that says how many cuts were made."""
    c.lua.execute("HARNESS.loadcut = 0")
    for addon, path, old, new in cuts:
        c.lua.eval("function(A, P, O, N)\n  local H = HARNESS\n  local runFile = H.runFile\n"
                   "  function H.runFile(addon, path, code)\n"
                   "    if addon == A and path == P then\n"
                   "      local a, b = code:find(O, 1, true)\n"
                   "      if a then code = code:sub(1, a - 1) .. N .. code:sub(b + 1) H.loadcut = H.loadcut + 1 end\n"
                   "    end\n    return runFile(addon, path, code)\n  end\nend")(
            lua_str(addon), lua_str(path), lua_str(old), lua_str(new))
    return lambda: int(c.lua.globals().HARNESS.loadcut)


class Bench:
    def __init__(self, cuts=()):
        every, self.mods = addons()
        self.notes = []
        c = self.c = client_class(self.notes)(every, None, "enUS")
        made = _cut(c, cuts)
        for lua in HELPERS:
            try:
                c.lua.execute(read_text(os.path.join(HERE, lua)))
            except Exception as e:      # a stand-in without its helper loads as it can; the bench still counts
                self.notes.append(f"{lua} not run: {str(e)[:100]}")
        for lua in ("load_bench.lua", "load_bench_walk.lua", "load_bench_auc.lua", "load_bench_watch.lua",
                    "load_bench_plates.lua"):
            c.lua.execute(read_text(os.path.join(HERE, lua)))
        c.start()
        c.H.pump(120)
        self.cuts_made = made()
        self.load_errors = len(c.errors())
        self.LB = c.H.loadbench
        self.LB.P = P
        self.results = {}

    def count(self, name, fn, *args, per=1, p=P):
        self.LB.P = p               # a sample every p VM steps on average (P unless the scenario wants finer)
        got = self.LB.count(fn, *args)
        self.LB.P = P
        samples, ours, files, hooks, mods, ds = got
        k = p - 1
        def rows(s):
            out = []
            for line in txt(s).split("\n"):
                if line:
                    key, n = line.rsplit("\t", 1)
                    out.append((key, int(n) * k // per))
            return out
        self.results[name] = {"all": int(samples) * k // per, "uadd": int(ours) * k // per,
                              "files": rows(files), "hooks": rows(hooks), "mods": rows(mods),
                              "debugstack": int(ds) // per}
        return self.results[name]

    def run(self, only=None):
        LB, c = self.LB, self.c
        want = set(only or SCENARIOS)
        self.notes.append(f"{len(self.mods)} modules loaded; {self.load_errors} Lua errors while loading")
        if "tooltip" in want:
            self.count("tooltip", LB.tooltip, 5)
            LB.tooltip(0)
            c.lua.globals().GameTooltip.Hide(c.lua.globals().GameTooltip)
        if "module" in want:
            got = LB.moduleText()
            fs, en, src = got if isinstance(got, tuple) else (None, None, None)
            if fs is None:
                self.notes.append("module: no hooked text of a module shows Ukrainian: not counted")
            else:
                self.notes.append(f"module: {txt(fs.GetName(fs) or '?')} hooked by {txt(src)}")
                self.count("module", LB.resetModule, fs, en, 1000)
                self.results["module"]["src"] = txt(src)   # whose hook: its budget (test_load_bench.MODULE_BY)
        if "plain" in want:
            LB.otherFs()
            self.count("plain", LB.resetOther, 1000)
        if "frames" in want:
            r = self.count("frames", LB.frames, 200, p=P_FRAMES)  # "first": each ns.On, SPF's two handlers
            r["first"] = sum(n for k, n in r["files"] if k.endswith("/Module.lua") or k in FIRST)
            r["n"] = len(self.mods)     # its budgets grow per module (test_load_bench.PER_MODULE)
        if "chat" in want:
            self.count("chat", LB.chat, 50)
        if "idle" in want:
            watched = LB.liveTexts(LIVE)
            LB.idle(100, 1.0)           # 100 s: the box guard has looked at each once (40 a second at most)
            self.notes.append(f"idle: {watched} of {LIVE} live texts watched by the box guard")
            self.count("idle", LB.idle, 600, 1 / 60, per=10)
        if "hold" in want:
            shown, hooked = LB.ourShown()
            self.notes.append(f"hold: {shown} hooked texts show Ukrainian ({hooked} SetText hooks of UADD)")
            self.count("hold", LB.hold)
        if "keyjudge" in want:
            r = self.count("keyjudge", LB.keyjudge)
            r["judge"] = sum(n for k, n in r["hooks"]
                             if k.startswith(("UADD/KeyJudge.lua:", "UADD/KeyJudgePress.lua:")))
            r["own"] = sum(dict(r["files"]).get(f, 0) for f in ("UADD/KeyJudge.lua", "UADD/KeyJudgeLook.lua",
                                                                 "UADD/KeyJudgePress.lua"))
            kj = c.lua.globals().UADD_DB.health
            kj = kj and kj.keyjudge
            self.notes.append(f"keyjudge: hooks that start in KeyJudge.lua {r['judge']} steps, its own lines "
                              f"{r['own']}; record: "
                              + (f"presses {kj.presses}, texts looked at {kj.looked}, held {kj.held}, back {kj.back}"
                                 if kj else "none"))
        if "walk" in want:
            self.walk()
        if "auction" in want:
            if LB.aucSetup():
                r = self.count("auction", LB.auction)
                r["shows"], r["fonts"] = int(LB.calls.show), int(LB.calls.font)
                r["module"] = dict(r["mods"]).get("UADD_Auctionator", 0)
                r["sale"] = int(LB.count(LB.aucSale)[1]) * (P - 1)
                self.notes.append(f"auction: the tooltip laid out (Show) {r['shows']} times for 5 fills; "
                                  f"{r['fonts']} fonts put on texts; UADD_Auctionator {r['module']} steps; "
                                  f"the sale's 120 texts alone {r['sale']} steps")
            else:
                self.notes.append("auction: the Auctionator stand-in is not loaded: not counted")
        if "watch" in want:             # 10 s with /uadd missed on, divided by 10 (load_bench_watch.lua)
            r = self.count("watch", LB.watch, per=10)
            r["own"] = sum(n for k, n in r["files"] if k.endswith("/Watch.lua"))
            looks, judged, notes, popup = LB.watchStats()
            r["popup"] = bool(popup)
            self.notes.append(f"watch: {looks} looks, {judged} judged, {notes} noted; the popup's text read: {popup}; "
                              f"Watch.lua's own steps a second {r['own']}")
        if "plates" in want:            # 20 EllesmereUI enemy plates, 1000 name writes, 40 plates swapped
            if LB.platesSetup():
                self.count("plates", LB.plates)
                n, wrapped = LB.platesShown()
                self.notes.append(f"plates: {int(n)} of 20 plates show a Cyrillic name; the module's wrap in: {bool(wrapped)}")
            else:
                self.notes.append("plates: the EllesmereUINameplates stand-in is not loaded: not counted")
        if "tipclear" in want:
            load_bench_tip.tipclear(self)
        return self.results

    def walk(self):
        """One walk of a WALK_FRAMES window: counted frame by frame; its result is the dearest frame (a spike is
        one frame's work, not the walk's sum)."""
        LB, H = self.LB, self.c.H
        made = LB.walkSetup(WALK_FRAMES)
        worst, total, busy = None, 0, 0
        for _ in range(WALK_PUMP):
            r = dict(self.count("walk", H.step, 1 / 60))
            # the walker's own share: hooks that start in Walk.lua or WalkJob.lua (other modules' timers aside)
            r["frame"], r["uadd"] = r["uadd"], sum(n for k, n in r["hooks"]
                                                   if k.startswith(("UADD/Walk.lua:", "UADD/WalkJob.lua:")))
            total += r["uadd"]
            busy += 1 if r["uadd"] else 0
            if worst is None or r["uadd"] > worst["uadd"]:
                worst = r
        done, want = LB.walkDone()
        self.walk_done = (int(done), int(want))
        self.results["walk"] = worst
        self.notes.append(f"walk: {made} frames; {done} of {want} words of ours Ukrainian after {WALK_PUMP} frames; "
                          f"the walker worked in {busy} frames, {total} steps in all, the dearest frame "
                          f"{worst['uadd']} (all UADD in that frame {worst['frame']})")

    def table(self, top=3):
        out = [f"{'scenario':9} {'UADD steps':>11} {'all steps':>11} {'debugstack':>10}  top UADD files (steps)"]
        for name in sorted(self.results, key=lambda n: -self.results[n]["uadd"]):
            r = self.results[name]
            files = ", ".join(f"{k} {n}" for k, n in r["files"][:top])
            out.append(f"{name:9} {r['uadd']:>11} {r['all']:>11} {r['debugstack']:>10}  {files}")
        out.append("")
        for name in sorted(self.results, key=lambda n: -self.results[n]["uadd"]):
            r = self.results[name]
            out.append(f"{name}: hooks: " + ", ".join(f"{k} {n}" for k, n in r["hooks"][:top]))
            out.append(f"{name}: modules: " + ", ".join(f"{k} {n}" for k, n in r["mods"][:top]))
        return "\n".join(out)


def main(argv):
    top = int(argv[argv.index("--top") + 1]) if "--top" in argv else 3
    b = Bench()
    b.run()
    print(b.table(top))
    for n in b.notes:
        print("note  " + n)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
