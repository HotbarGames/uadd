"""The chaos test's blocked tables (docs/LESSONS17.md, "Lesson 98 again", 2026-12-28): chaos.py runs it in every
module's game.

The client keeps some frames from addons: type() says "table", but any index or call on one throws ("attempted to index
a table that cannot be accessed while tainted"). UADD_TellMeWhen climbed a new frame's parents, met one five times and
was off for the session (UADD 1.6.4). chaos_blocked.lua hands every module such a table (H.BlockedTable) each way the
game can, at least 6 times each, from the addon's code and from another's:
  * CreateFrame with one as parent (also by name), with a readable parent whose GetParent gives one, and one deeper;
    nameless and under names like the addon's own;
  * a font string made on one and on such parents; the addon's own frames and texts under one;
  * a tooltip's owner, the hovered frame; the key held and let go over both;
  * in the lists a walk reads (children, regions, EnumerateFrames), the module turned off and on over it.
After it: no error counted or reported, none at the game or the caller, the module still on, its texts as before.

  python3 tools/harness/chaos_blocked.py [UADD_X ...]   # these modules only (default: all), side by side
  python3 tools/harness/chaos_blocked.py --prove        # each fix cut out must fail
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
from loader import lua_str, txt  # noqa: E402

LUA = "chaos_blocked.lua"


def shown(r, snap):
    return [txt(r.C.Text(fs)) for fs, _ in snap]


def blocked(r, snap):
    """Every case of chaos_blocked.lua in the module's game."""
    lua = r.c.lua
    fss = lua.table_from([fs for fs, _ in snap])
    ens = lua.table_from([lua_str(en) for _, en in snap])
    r.errors()
    for turn in (" off", " on"):         # the steps before this one may leave a text English until its next set
        r.c.slash(r.key + turn)
        r.H.pump(20)
    before = shown(r, snap)
    r.C.Plain(r.target, fss, ens)
    plain = shown(r, snap)
    n, first = r.C.Blocked(lua_str(r.key), r.target, fss, ens)
    r.H.pump(20)
    case = "a table addons may not read"
    r.ok(f"{case}: no error counted", int(n) == 0, f"{int(n)}: {txt(first)}")
    r.no_errors(case)
    r.ok(f"{case}: none reaches a handler of the core's fans", int(r.C.reached) == 0, f"{int(r.C.reached)} did")
    r.ok(f"{case}: the module is still on", not r.U.IsTurnedOff(r.key), "Safe.lua turned it off")
    after = shown(r, snap)
    wrong = [(a, b) for a, p, b in zip(before, plain, after) if b not in (a, p)]
    r.ok(f"{case}: its texts are as before", not wrong, f"{len(wrong)}/{len(snap)}, first in {txt(r.C.lost)}: {wrong[:3]}")
    if not any(p != en for p, (_, en) in zip(plain, snap)):
        r.notes.append(f"{r.folder}: {case}: a plain SetText leaves its {len(snap)} texts English: only errors judged")


# (name, module whose game runs, addon folder of the cut, file, the fix, what it was)
MUTANTS = (
    ("climb", "UADD_TellMeWhen", "UADD_TellMeWhen", "Fonts.lua",       # what turned it off in the owner's game (1.6.4)
     "        if not f then break end\n        if rootSet[f] then yes = true break end\n        f = U.ParentOf(f)",
     '        if type(f) ~= "table" or type(f.GetParent) ~= "function" then break end\n'
     "        if rootSet[f] then yes = true break end\n        local _, p = pcall(f.GetParent, f) f = p"),
    ("frame", "UADD_TellMeWhen", "UADD", "Widgets.lua", 'if type(p) == "table" and not CanRead(p) then return end', ""),
    ("font", "UADD_DBM", "UADD", "Widgets.lua", "b = not CanRead(self)", "b = false"),
    ("walk", "UADD_LayerSwap", "UADD", "Guard.lua", "if not CanRead(list[i]) then return Readable(list) end", ""),
    ("ask", "UADD_LayerSwap", "UADD", "Access.lua",
     'return type(t) == "table" and access(t) end', 'return type(t) == "table" end'),
)


def game(folder, cut=None):
    """[(name, ok, detail)] of blocked() alone in one module's game; with a cut also whether it was found."""
    import chaos
    import chaos_mods
    target, build = next((t, b) for f, t, b in chaos_mods.RECIPES if f == folder)
    checks = []
    with chaos.Spied():
        chaos.Spied.blocked_cut = cut
        try:
            c = build()
        finally:
            chaos.Spied.blocked_cut = None
        if c is None:
            return None, False
        r = chaos.Run(folder, target, c, chaos._adder(checks))
        r.notes = []
        blocked(r, chaos.texts(r, r.notes))
        for note in r.notes:
            print("note  " + note)
        return [tuple(x) for x in checks], bool(r.C.wasCutB)


def prove(check, only=""):
    """Each fix cut out in its module's game: a check of blocked() must fail there."""
    for name, folder, addon, path, now, was in MUTANTS:
        if only and folder != only:
            continue
        res, cut = game(folder, (addon, path, now, was))
        if res is None:
            continue
        bad = [x for x in res if not x[1]]
        check(f"chaos: a table addons may not read, mutant '{name}' ({folder}): the check fails without the fix",
              cut and bad, f"cut {'made' if cut else 'NOT made'}; {len(bad)} checks failed")


def _job(folder):
    try:
        return folder, game(folder)[0]
    except Exception as e:
        return folder, [("ran", False, f"{type(e).__name__}: {str(e)[:300]}")]


def main(argv):
    import multiprocessing
    import chaos_mods
    if "--prove" in argv:
        res = []
        prove(lambda n, ok, d="": res.append((n, bool(ok), d)))
        for n, ok, d in res:
            print(("ok    " if ok else "FAIL  ") + n + ("" if ok else f"  [{d}]"))
        return 0 if res and all(x[1] for x in res) else 1
    folders = argv or [f for f, _, _ in chaos_mods.RECIPES]
    bad = total = 0
    with multiprocessing.Pool(int(os.environ.get("UADD_JOBS") or 6), maxtasksperchild=1) as pool:
        for folder, res in pool.imap(_job, folders):
            if res is None:
                print(f"note  {folder}: skipped (not installed here)")
                continue
            total += len(res)
            for n, ok, d in res:
                if not ok:
                    bad += 1
                    print(f"FAIL  {n}  [{d}]")
    print(f"{total - bad}/{total} passed, {len(folders)} modules")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
