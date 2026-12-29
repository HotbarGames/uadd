"""UADD_Scrap on the real Scrap2 (the addon Scrap, its window and its settings), run from the pinned copy at test time
(scrap_client.py): none of its code or English is in this repo. The scenes (each window, page, menu, tooltip and pop-up,
opened as the player does): flow_scrap.lua. The mutants: flow_scrap_cuts.py.

  * Game E (no UADD_Scrap): every scene's English and its fonts: what the hold key and "off" must give back.
  * Game A (the module on): in every scene 1 all of it ours, in a Cyrillic font (left: names the player or Scrap2's
    supporters typed, item names no source has, the addon's own name)  2 hold key: the exact English  3 released: ours
    4 "/uadd scrap off": the exact English and fonts, also when opened again (an open menu's rows keep our font until it
    shuts: they are locked)  5 on again: ours  6 no locked menu row was written wrong.
    Then (flow_scrap_more.py) 7 its chat lines, the same in every chat window; a line with an item link stays English; the
    player's tag as typed  8 its key bindings' names  9 nothing of ours in its saved data  10 other tooltips and menus
    cost nothing  11 off and on 25 times, begun in a fight  12 the self-test (/uadd audit) opens its windows.
  * Game B: no Scrap (the module waits); game C: Scrap without its window and its settings.
Skipped by name when the pin has no Scrap2 (lesson 63).
"""
import gc
import os
import re
import sys

import boxes
import flow_scrap_more
import halves_mods
import scrap_client
import session
from flow_pawn_game import cyr, errors
from scrap_client import ScrapClient, installed

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import scrap_source as G  # noqa: E402
from flow import Check  # noqa: E402
from loader import Addon, lua_str, read_text, txt  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE, TARGET = "UADD_Scrap", "Scrap"
TAG, TWIN, LIST = "Quix", "Bank", "Quix list"           # the player's: a tag, a tag named as one of Scrap2's own, a list
SAVED = {TARGET: """
Scrap2Account = { welcome = 3, lists = { Default = {}, ["%s"] = {} }, tags = {
    [1000] = { id = 1000, name = "%s", atlas = "banker", color = { r = 1, g = 0.5, b = 0, a = 1 } },
    [1001] = { id = 1001, name = "%s", atlas = "banker", color = { r = 0, g = 0.5, b = 1, a = 1 } } } }
Scrap2Character = { [1000] = true, [1001] = true }""" % (LIST, TAG, TWIN)}
UNKNOWN = "Wobbly Gizmo 3"                              # an item no source knows
ITEMS = {f"Wobbly Gizmo {i}": f"Хитка штука {i}" for i in (1, 2, 4)}
# Shown as it is by its own code: the addon's name, its author's pages, a web address.
OWN = re.compile(r"^(Scrap2?|Patreon|PayPal|Jaliborc|https?://\S+)$")
MARKUP = re.compile(r"\|T[^|]*\|t|\|A[^|]*\|a|\|c[0-9a-fA-F]{8}|\|cn[A-Za-z0-9_]+:|\|r|\|W|\|w|\|H[^|]*\|h|\|h")
CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.scrapcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_Scrap" and cut.file and path:sub(-#cut.file) == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
"""
ITEM_LUA = "function(names) UADD.UALL.Item = function(n) return names[n], false end end"
STEPS = {1: "all of it ours, in a Cyrillic font", 2: "hold key: its exact English", 3: "released: ours again",
         4: "off: its exact English and fonts, also opened again", 5: "on again: ours", 6: "no locked menu row written wrong"}


def addon_dir():
    return str(G.addon_dir())


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _ours(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(module=True, target=True, cut=None, later=scrap_client.LATER):
    """A started session; (client, the scenes' table or None)."""
    addons = [Addon(TARGET, scrap_client.folder(TARGET), session.FLAVOR)] if target else []
    c = ScrapClient(addons + [_ours("UADD")] + ([_ours(MODULE)] if module else []), SAVED if target else None, later=later)
    c.lua.execute(CUT_LUA)
    if cut:
        k = c.H.scrapcut
        k.file, k.old, k.new = cut[0], lua_str(cut[1]), lua_str(cut[2])
        c.H.boxQuiet = True
    if target:
        for f in ("flow_scrap.lua", "flow_scrap_more.lua"):
            c.lua.execute(read_text(os.path.join(HERE, f)))
    c.start()
    if module:
        c.lua.eval(ITEM_LUA)(c.lua.table_from({lua_str(k): lua_str(v) for k, v in ITEMS.items()}))
    c.H.pump(20)
    return c, c.H.scrapflow


def uadd(c, msg):
    c.H.call("/uadd " + msg, c.lua.globals().SlashCmdList.UADD, msg)
    c.H.pump(4)


def snap(M):
    """The open scene's texts, sorted (its frames are pooled: their order changes): [(text, font file, in an edit box)]."""
    return sorted((txt(r[1]), txt(r[2] or ""), bool(r[3])) for r in M.snap().values())


def words(rows):
    return [r[0] for r in rows]


def held(rows):
    """While the key is held our font stays, and it has no "•": the core shows a dash in its place (lesson 51)."""
    return sorted(t.replace("•", "—") for t in words(rows))


def scenes(M, only=None):
    names = [txt(n) for n in M.NAMES.values()]
    return [n for n in names if only is None or n in only]


def supporters():
    """The names on its supporters' page, read from the installed copy now."""
    text = txt(read_text(os.path.join(scrap_client.folder(TARGET), "config", "options.lua")))
    m = re.search(r"^local PATRONS = (.*)$", text, re.M)
    return {re.sub(r"\\(.)", r"\1", s).strip() for s in re.findall(r"'((?:[^'\\]|\\.)*)'", m.group(1) if m else "")}


def left(rows, names):
    """The texts of a scene that are English and should not be."""
    out = []
    for t, _, edit in rows:
        plain = MARKUP.sub("", t).strip()
        if edit or cyr(t) or not re.search("[A-Za-z]{2}", plain) or plain in names or OWN.match(plain):
            continue
        out.append(t)
    return out


def differ(a, b):
    """What is only in one of two sorted lists."""
    return [("gone", [x for x in a if x not in b][:3], "new", [x for x in b if x not in a][:3])] if a != b else []


def english(only=None):
    """Game E: {scene: rows}, and what the rest of the checks compare with."""
    c, M = game(module=False)
    E = {}
    for n in scenes(M, only):
        M.open(n)
        E[n] = snap(M)
    out = {"scenes": E, "chat": flow_scrap_more.lines(M), "bindings": flow_scrap_more.bindings(M), "answers": M.answers,
           "errors": [f"{w}: {m[:200]}" for w, m, _ in c.errors()]}
    del c, M
    gc.collect()
    return out


def one(c, M, n, want, names):
    """One scene, steps 1-6: {step: what is wrong}."""
    IsCyr, bad = c.lua.globals().UADD.IsCyrFont, {}
    M.open(n)
    ours = snap(M)
    wrong = [r for r in ours if cyr(r[0]) and not IsCyr(r[1])]
    bad[1] = left(ours, names) or wrong[:2] or (left(want, names) and not any(map(cyr, words(ours))) and "nothing ours")
    M.key(True)
    bad[2] = differ(held(want), held(snap(M)))
    M.key(False)
    bad[3] = differ(ours, snap(M))
    uadd(c, "scrap off")
    menu = len(M.rows()) > 0
    bad[4] = differ(words(want), words(snap(M))) if menu else differ(want, snap(M))
    M.open(n)
    bad[4] = bad[4] or differ(want, snap(M))
    M.close()
    uadd(c, "scrap on")
    M.open(n)
    bad[5] = differ(ours, snap(M))
    comp = c.H.compositor
    bad[6] = [txt(x) for x in comp.bad.values()][:2]
    comp.bad = c.lua.table()
    return {k: v for k, v in bad.items() if v}


def shown(check, c, M, E):
    names = supporters() | {TAG, TWIN, LIST, UNKNOWN}
    bad = {k: {} for k in STEPS}
    for n in scenes(M, E["scenes"]):
        for k, v in one(c, M, n, E["scenes"][n], names).items():
            bad[k][n] = v
    for k, what in STEPS.items():
        check(f"{k} {what} ({len(E['scenes'])} scenes)", not bad[k], (len(bad[k]), list(bad[k].items())[:4]))


def run(check, facts, prove=False):
    if not module_there() or not installed():
        halves_mods.scrap(check, None)
        facts["note"] = "SKIP: no Scrap2 or no module here"
        return
    E = english()
    check("game E: no Lua errors", not E["errors"], E["errors"][:3])
    check("game E: the settings page's answers open", (E["answers"] or 0) >= 5, E["answers"])
    c, M = game()
    shown(check, c, M, E)
    flow_scrap_more.rest(check, sys.modules[__name__], c, M, E)
    halves_mods.scrap(check, c)
    errors(c, check, "game A")
    facts["scenes"], facts["texts"] = len(E["scenes"]), sum(map(len, E["scenes"].values()))
    del c, M
    gc.collect()
    flow_scrap_more.waits(check, sys.modules[__name__])
    gc.collect()
    if prove:
        import flow_scrap_cuts
        flow_scrap_cuts.mutants(check, sys.modules[__name__], E)


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks, facts = [], {}
    run(lambda name, ok, detail="": checks.append(Check("scrap: " + name, bool(ok), str(detail))), facts, prove)
    return checks, facts


if __name__ == "__main__":       # alone: python3 tools/harness/flow_scrap.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    boxes.segment("scrap", lambda name, ok, detail="": cs.append(Check("scrap: " + name, bool(ok), str(detail))))
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail[:1500]}]" if x.detail and not x.ok else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
