"""Step 12 of tools/harness/flow_rarescanner.py: RareScanner's pop-up buttons (its own LibDialog copy).

  12 A pop-up whose delegate has buttons (as its Wanted intro: two buttons, labels read from its locale table at
    load, before our words are there; LibDialog reads buttons[i].text at each spawn). Spawned: each label ours, in
    our font. Module off: spawned again, each label RareScanner's English. On again: ours again.

`prove(run_checks)` (from `flow_rarescanner.py --prove`, through flow_rarescanner_explorer): mutant `buttons`
(Options.lua's pop-up walk without the button part of Popups.lua) wants the "on" step to fail.
"""
import os
import sys

import flow_rarescanner_settings  # step 14: its settings window, run and proved from here
import session
from loader import txt

LUA = r"""
local M = HARNESS.rs
-- The pop-up spawned: "label|cyr" per button, one per line; then hidden.
function M.popButtons(name)
    local f = LibStub("LibDialog-1.0RS"):Spawn(name)
    local out = {}
    for _, b in ipairs(f.buttons or {}) do
        out[#out + 1] = (b:GetText() or "") .. "|" .. (UADD.IsCyrFont((b:GetFont())) and "cyr" or "lat")
    end
    f:Hide()
    return table.concat(out, "\n")
end
"""

KEYS = ("WANTED_INTRO_SETUP", "WANTED_INTRO_LATER")
CUT = {"buttons": [("UADD_RareScanner/Options.lua", " if ns.PopupButtons then ns.PopupButtons(d, Put) end", "")]}
STEPS = {"buttons": "rs: 12 popups: a pop-up's buttons, ours in our font"}


def _rows(M):
    return [tuple(r.rsplit("|", 1)) for r in txt(M.popButtons("RS_INTRO")).split("\n") if r]


def run(check, c, M):
    c.lua.execute(LUA)
    want = [(txt(M.want(k)), "cyr") for k in KEYS]
    english = [txt(M.english(k)) for k in KEYS]
    got = _rows(M)
    check(STEPS["buttons"][4:], all(w[0] for w in want) and got == want, (got, want))
    M.uadd("rarescanner off")
    off = [r[0] for r in _rows(M)]
    check("12 popups: module off, spawned again: each button RareScanner's English", off == english, off)
    M.uadd("rarescanner on")
    again = _rows(M)
    check("12 popups: on again: each button ours in our font", again == want, again)
    if "--prove" not in sys.argv:              # its games are its own: no cut of the others' reaches them
        flow_rarescanner_settings.run(check)


def prove(run_checks):
    """The mutant cuts the fix in memory (loader.read_text serves the cut copy; the file is never changed) and
    wants its step to fail. True when it does."""
    import loader
    plain, good = loader.read_text, True
    for name, cuts in CUT.items():
        texts = {}
        for rel, old, new in cuts:
            if rel not in texts:
                with open(os.path.join(session.REPO, *rel.split("/")), encoding="utf-8") as f:
                    texts[rel] = f.read()
            assert texts[rel].count(old) == 1, (name, old, texts[rel].count(old))
            texts[rel] = texts[rel].replace(old, new)
        cut = {"/" + rel: t.encode("utf-8").decode("latin-1") for rel, t in texts.items()}

        def read(p, cut=cut):
            q = p.replace("\\", "/")
            return next((t for tail, t in cut.items() if q.endswith(tail)), None) or plain(p)
        loader.read_text = read
        try:
            cs, _ = run_checks()
        finally:
            loader.read_text = plain
        failed = [x for x in cs if x.name == STEPS[name] and not x.ok]
        detail = failed[0].detail[:200] if failed else ""
        print(("proof ok  " if failed else "PROOF BAD ") + f"rs popups {name}: " + detail)
        good = good and bool(failed)
    return flow_rarescanner_settings.prove() and good
