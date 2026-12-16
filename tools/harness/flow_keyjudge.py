"""The key judge (UADD/KeyJudge.lua): each press of the original-text key while `/uadd missed on`, judged on the
OneForAll stand-in (flow_ofa.game()); steps in flow_keyjudge.lua, run in order in one game:

  kj 1  a clean press: the module's texts looked at, English while held, ours after; no fail.
  kj 2  problems put in, each found: held text left Ukrainian, held English in a Latin file, English left after
        the release, a tab moved by the press (the Pawn tab jump); a label turning 0.7 s late and a child frame
        shown are no fail; a text is kept only where a module has words for its English.
  kj 3  a fight while held drops the press; the next one is judged.
  kj 4  recording off: a press notes nothing.
  kj 5  a tooltip line over a module window that stays Ukrainian while held is found.
  kj 6  the record keeps 20 fails; the rest counted; the same fail again counted on it.
  kj 7  not the key's doing, no fail: a live label, a reused row, another English after, English with no words, the
        tooltip moved to another owner (review 2026-12-10).
  kj 8  a tab back 1 s after the release (looked at again) and a tab the player clicked are no fail.
  kj 9  a press right after a quick tap looks again.
  kj 10 a record of an older UADD version starts again; /uadd missed clear wipes it.
  kj 11 a fail in a chat frame keeps no text.
  kj 12 the key going down while typing starts no look.
  kj 13 secret answers (lesson 98: IsVisible, IsShown, IsForbidden, IsProtected, a tab, a tooltip's unit and
        owner) read as the safe "no"; a press over a window whose IsVisible is secret looks past it, no error; the
        guard (Guard.lua) keeps the keyboard of a typed-in box whose IsVisible is secret.
  shake (the chaos recipe, chaos_more.py): 300 random presses, fights, odd and throwing labels, recording off/on, a
        broken record; no error reported, the record bounded, the key let go at the end.

python3 tools/harness/flow_keyjudge.py           the checks
python3 tools/harness/flow_keyjudge.py --prove   each fix cut in memory (CUTS): its check must FAIL
"""
import gc
import os
import sys

import loader
import session
from loader import read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
STEPS = 13
KJ = "UADD/KeyJudge.lua"
KJL = "UADD/KeyJudgeLook.lua"
KJP = "UADD/KeyJudgePress.lua"

# name: (file under the repo, its fix, the fix cut, the check that must fail)
CUTS = {
    "the hook in Run": ("UADD/Original.lua", "    if U.KeyJudge then U.SafeCall(U.KeyJudge, show) end", "",
                        "kj 1 a clean press"),
    "held, stays Ukrainian": (KJ, '        if t == p.text[i] then return "held-uk", t end\n', "",
                              "kj 2 held, stays Ukrainian"),
    "held, not our font": (KJ, '    if not OursFont(fs) then return "held-font", t end\n', "",
                           "kj 2 held, English not in UADD's font"),
    "let go, English": (KJ, '        if t == p.en[i] and Words(p, t) then return "back-en", t end\n', "",
                        "kj 2 let go, English stays"),
    "pages": (KJ, '        Fail(p, "page", s.f, "tab " .. tostring(s.tab) .. " -> " .. tostring(J.Tab(s.f)), {}, true)\n',
              "", "kj 2 a tab moved"),
    # the review's fixes (2026-12-10), each cut: its step must fail
    "held, same text": (KJ, '        if t == p.text[i] then return "held-uk", t end', '        do return "held-uk", t end',
                        "kj 7 a live label"),
    "held font waits for the pair": (KJ, '    if kind == "held-font" then\n', "    if false then\n",
                                     "kj 7 a reused row"),
    "back, the same English": (KJ, "if t == p.en[i] and Words(p, t) then", "if Words(p, t) then",
                               "kj 7 a row left with another English"),
    "back, words for it": (KJ, "if t == p.en[i] and Words(p, t) then", "if t == p.en[i] then",
                           "kj 7 an English no module"),
    "tooltip owner": (KJL, "    return ok and not Secret(owner) and owner ~= nil and owner == p.tipOwner\n",
                      "    return true\n", "kj 7 the tooltip moved"),
    "tab looked at again": (KJP, "C_Timer.After(AGAIN, function() U.SafeCall(TabsAgain, p, moved) end)",
                            "TabsAgain(p, moved)", "kj 8 a tab back"),
    "tab click": (KJP, "    if press then press.clicked = true end\n", "", "kj 8 a tab the player clicked"),
    "tap": (KJP, '        if press and press.phase == "before" then press = nil end', "", "kj 9 a press right after"),
    "version": (KJ, " or r.ver ~= U.version", "", "kj 10 a new UADD version"),
    "clear": (KJP, '        if type(db.health) == "table" then db.health.keyjudge = nil end\n', "",
              "kj 10 /uadd missed clear"),
    "private frame": (KJ, "local keep = mine and not tipUnit and not Private(path)", "local keep = mine and not tipUnit",
                      "kj 11 a chat frame"),
    "text needs words": (KJ, "    local mine = Words(p, en)\n", "    local mine = true\n",
                         "kj 2 held, stays Ukrainian: no text"),
    "typing": (KJP," or Busy() or Typing() then return end", " or Busy() then return end", "kj 12 typing"),
    "second look": (KJ, "local HELD_AT, BACK_AT, AGAIN = 0.4, 0.6, 1.0", "local HELD_AT, BACK_AT, AGAIN = 0.4, 0.6, 0",
                    "kj 2 a label turning 0.7 s late"),
    "fight": (KJP, "local function Live(p) return press == p and U.MissedOn() and not Combat() end",
              "local function Live(p) return press == p and U.MissedOn() end", "kj 3 a fight while held"),
    "opt-in": (KJP,"function U.KeyJudge(show)\n    if not U.MissedOn() then return end",
               "function U.KeyJudge(show)\n    U.MissedCommand(\"on\")", "kj 4 recording off"),
    "tooltip": (KJL, "        if ok and not Secret(owner) and OwnerIn(set, owner) then", "        if false then",
                "kj 5 a tooltip line"),
    "bound": (KJ, "    if #r.fails >= MAX_FAILS then Bump(r, \"dropped\") return end",
              "    if false then return end", "kj 6 the record keeps 20"),
    # lesson 98: the owner's line as it was (UADD 1.6.1), a secret owner compared, and the core walker's read. The
    # other secret tests (F.Forbidden, F.Protected, J.Tab, J.TipUnit) have no cut: the fake secret is a truthy table,
    # so the old code already gave the safe answer there; step 13 still checks each.
    "secret visible": (KJL, "J.Visible = F.Visible\n",
                       'function J.Visible(f)\n    local ok, yes = pcall(Call, f, "IsVisible")\n'
                       "    return ok and yes and true or false\nend\n",
                       "kj 13 a secret IsVisible: J.Visible"),
    "secret owner": (KJL, "    return ok and not Secret(owner) and owner ~= nil", "    return ok and owner ~= nil",
                     "kj 13 a secret tooltip owner"),
    "walker visible": ("UADD/WalkFrames.lua", "    if isSecret(v) then return false end\n", "",
                       "kj 13 a secret IsVisible: F.Visible"),
    "guard unseen": ("UADD/Guard.lua", "    if not ok or U.Secret(v) then return false end\n",
                     "    if not ok then return false end\n", "kj 13 a typed-in box with a secret IsVisible"),
}


def _reader(cuts):
    plain = loader.read_text

    def read(path):
        p = path.replace("\\", "/")
        for name, text in cuts.items():
            if p.endswith("/" + name):
                return text.encode("utf-8").decode("latin-1")
        return plain(path)
    return plain, read


def _source(name):
    with open(os.path.join(session.REPO, name), encoding="utf-8") as f:
        return f.read()


def _game(cut=None):
    import flow_ofa
    plain = None
    if cut:
        plain, loader.read_text = _reader({cut[0]: _source(cut[0]).replace(cut[1], cut[2])})
    try:
        c, _, _ = flow_ofa.game()
    finally:
        if plain:
            loader.read_text = plain
    c.lua.execute(read_text(os.path.join(HERE, "flow_keyjudge.lua")))       # setup, helpers, steps 1-6
    c.lua.execute(read_text(os.path.join(HERE, "flow_keyjudge2.lua")))      # steps 7-13, shake
    c.H.kj.setup()
    return c


def play(check, cut=None):
    c = _game(cut)
    M = c.H.kj
    for n in range(1, STEPS + 1):
        try:
            res = M.R[n]()
        except Exception as e:  # noqa: BLE001
            check(f"kj {n} the step ran", False, str(e)[:300])
            continue
        for r in res.values():
            check(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "")
    errs = c.errors()
    check("kj no Lua error", not errs, "; ".join(f"{w}: {m}" for w, m, _ in errs)[:300])
    del c
    gc.collect()


def shake(check, seed):
    """The chaos recipe: 300 random acts on the key judge (flow_keyjudge.lua M.shake)."""
    if not module_there():
        return
    c = _game()
    bad = c.H.kj.shake(seed)
    errs = c.errors()
    check(f"chaos: key judge, 300 random presses, fights, odd labels: whole (seed {seed})",
          bad is None and not errs, (txt(bad) if bad is not None else "") + "; ".join(m for _, m, _ in errs)[:300])
    del c
    gc.collect()


def module_there():
    return os.path.isfile(os.path.join(session.REPO, "UADD_OneForAll", "UADD_OneForAll.toc"))


def run_checks():
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(Check("keyjudge: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip else "") + str(detail)))
    if not module_there():
        check("stand-in", None, "UADD_OneForAll missing")
        return checks, {"keyjudge": False}
    play(check)
    return checks, {"keyjudge": True}


def prove():
    bad = 0
    for name, (f, old, new, want) in CUTS.items():
        n = _source(f).count(old)
        if n != 1:
            print(f"PROOF BAD {name}: its fix is in {f} {n} times, not once")
            bad += 1
            continue
        got = []

        def check(cname, ok, detail="", got=got):
            if not ok:
                got.append(cname)
        try:
            play(check, (f, old, new))
        except Exception as e:  # noqa: BLE001
            got.append(f"the flow stopped: {e!r}"[:200])
        hit = [g for g in got if g.startswith(want)]
        print(("proof ok  " if hit else "PROOF BAD ") + name + ": " + "; ".join(hit or got)[:300])
        bad += not hit
    print(f"{len(CUTS) - bad}/{len(CUTS)} cuts break their step")
    return bad


if __name__ == "__main__":       # alone: python3 tools/harness/flow_keyjudge.py [--prove] [--shake]
    cs, fs = run_checks()
    if "--shake" in sys.argv:
        shake(lambda n, ok, d="": cs.append(Check(n, bool(ok), str(d))), 20261210)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    if not all(x.ok for x in cs):
        sys.exit(1)
    if "--prove" in sys.argv:
        sys.exit(1 if prove() else 0)
