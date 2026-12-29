"""UADD_Mastercraft: the Crafters start page of Mastercraft 2.5.4 (UADD_Mastercraft/HomePage.lua). The page is the real
one: the pinned Tabs/CraftersHome.lua, on a stand-in for what Mastercraft lends it (flow_mc_home.lua); its sentences
are read from the pinned code by their place there, never kept here. A second game without our module is the control.

  words   on: each string of Mastercraft's own is ours (the ">" cut off its end, "1,234 <word>", the wide dots, the texts
          it reads from its older page's strings, already ours); names, the server and recipes byte for byte as they
          were, also a player named like one of our words; no string half and half; every text the page asks its
          language table for is in our data.
  layout  buttons as wide as our words need, icon and label in the middle, the pill, no text cut, nothing on its
          neighbour: at the first look, on, held, off, on again, and after a page hidden while the words changed.
  held    the control's English, in our font; off: its English, font, size and widths, the same as the control's.
  fight   no fill in combat, one after it. Frames that are not the page fill nothing.
Alone: python3 tools/harness/flow_mc_home.py [--prove]; --prove also runs MUTANTS, each must fail its step.
"""
import gc
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import session  # noqa: E402
from loader import Client, lua_str, read_text, txt  # noqa: E402

LATIN, CYR = re.compile(r"[A-Za-z]"), re.compile("[\u0400-\u04ff]")
DOT = " \u00b7 "
RECIPE, REALM = "Wobbly Gizmo Cloth", "Quuxrealm - Blorp"
# strings that hold a name, a recipe or a number: never ours, whatever they say
KEPT = re.compile(r"^(bar\.server|me\.name|favs\.rows\.\d\.name|top\.rows\.\d\.(name|pos)|watch\.rows\.\d\.(name|pos)"
                  r"|(orders|asks)\.rows\.\d\.name|.*\.num|.*count\.n)$")
F_ = "HomePage.lua"
# name: (file in UADD_Mastercraft, the fix's text, what replaces it, the step that must fail)
MUTANTS = {
    "page": (F_, 'rawget(f, "server") and rawget(f, "req")', "false", "words full: every own string ours"),
    "cut": (F_, 'Mark(Get(card, "head", "more"), Own, Cut)', 'Mark(Get(card, "head", "more"), Own)',
            "words full: every own string ours"),
    "file": (F_, "then fs:SetFont(file, size, flags) end", "then return end", "words off: a class no source names"),
    "behind": (F_, "then t[key] = raw end", "then t[key] = v end", "held full: the control's English"),
    "note": (F_, 'Back(D, "note", Get(c, "hubProfile", "note"))', "", "tooltip held: the control's English"),
    "pair": (F_, 'Mark(Get(card, "empty"), Own, Pair)', 'Mark(Get(card, "empty"), Own)', "words off: every own string ours"),
    "dot": ("Screen.lua", "ns.LineHeld(fs, Font)", "", "held full: no box"),
    "real": (F_, "t[key] = ns.LineReal(fs, v)", "t[key] = v", "filled while held: the page's own dots"),
    "names": (F_, 'Mark(Get(fav, "none"), Own)',
              'Mark(Get(fav, "none"), Own) for i = 1, 3 do Mark(Get(fav, "rows", i, "name"), Own) end',
              "words full: names, server, recipes as they were"),
    "first": (F_, "        C_Timer.After(0, LayAll)\n        C_Timer.After(1, LayAll)\n", "", "layout first look"),
    "sync": (F_, "    sync()\n    LayAll()\n", "    sync()\n", "layout held full"),
    "stale": (F_, "if p.stale then LayAll() end", "", "layout shown again"),
    "orders": (F_, "p.D.orders = e end", "end", "orders: an offer between two fills stays"),
    "combat": (F_, "if U.AfterCombat(After) then waiting = true return end", "", "fight: no fill in combat"),
    "once": (F_, "if waiting or next", "if next", "fight: one fill after it"),
}


def _lua(v):
    if isinstance(v, str):
        return '"' + "".join(f"\\{b:03d}" for b in v.encode()) + '"'
    if isinstance(v, dict):
        return "{" + ",".join(f"{k}={_lua(x)}" for k, x in v.items()) + "}"
    return "{" + ",".join(map(_lua, v)) + "}" if isinstance(v, list) else str(v)


def _source(F):
    """(the page's code, {name: its English}) from the pinned Mastercraft; a name with no text: the page changed."""
    d = os.path.join(str(F.addon_dir()), "Tabs")
    tab = read_text(os.path.join(d, "Crafters.lua"))

    def one(rx):
        m = re.search(rx, tab)
        return m.group(1) if m else ""
    S = '"([^"]+)"'
    T = {"nobody": one(r'Tile\("online",[^\n]*, ' + S + r"\)"), "ordersEmpty": one(r"rows = data\.lines, empty = " + S),
         "asksEmpty": one(r"asks = \{[^\n]*empty = " + S), "watchEmpty": one(r"watch = \{ rows = \{\}, empty = " + S),
         "topEmpty": one(r"tc\.empty:SetText\(shown and " + S), "noNote": one(r"hp\.note:SetText\(ns\.L\(" + S + r"\)\)"),
         "noProf": one(r"or ns\.L\(" + S + r'\)\) \.\. "\|r"\)\)'),
         "offWeek": one(r"tc\.empty:SetText\([^\n]*\(ns\.L\(" + S) + ": " + one(r"tc\.empty:SetText\([^\n]*: \" \.\. ns\.L\(" + S),
         "known": one(r"all < #peers and " + S), "zone": one(r'known in[^"]*" or ' + S), "offers": one(r"ns\.L\(\(\"(Off[^\"]+)\"\)"),
         "forNote": one(r"hp\.note:SetText\(ns\.L\(" + S + r"\) \.\.")}
    for k, table in (("status", "STATUS_WORD"), ("quiet", "QUIET_WORD")):
        for i, s in enumerate(re.findall(S, one(r"local " + table + r" = \{((?:[^}])*)\}"))):
            T[f"{k}{i}"] = s
    return read_text(os.path.join(d, "CraftersHome.lua")), T


def _full(E):
    line = DOT.join(["Level 38 Priest", "Tailoring |cffffffff225|r", "Enchanting |cffffffff150|r"])
    return {"name": "Crafters", "server": REALM, "status": E["status0"], "line": line,
            "note": E["forNote"] + ': "Shop, just now"', "nobody": E["nobody"], "topEmpty": E["topEmpty"],
            "n": 1300, "avail": 1234, "busy": 7, "zone": E["known"] % 12,
            "orders": [{"name": RECIPE, "right": E["offers"] % 2, "gold": "true"}, {"name": "Unknown recipe", "right": "just now"}],
            "ordersEmpty": E["ordersEmpty"], "favs": [{"name": "Shop", "state": "open"}, {"name": "Майстри", "state": "busy"}],
            "asks": [{"name": RECIPE, "right": "2h 5m ago"}], "asksEmpty": E["asksEmpty"],
            "top": [{"name": "Requests", "sub": "Tailoring", "right": "12 crafts", "icon": 1, "state": "open"},
                    {"name": "Quaxxa", "right": "1 craft", "state": "open"}],
            "watch": [{"name": RECIPE, "right": "3 available"}, {"name": "Shop", "right": "2 busy"}],
            "watchEmpty": E["watchEmpty"]}


def _bare(E, **more):
    line = "Level 5 Mage" + DOT + "|cff8c8c8c" + E["noProf"] + "|r"
    return dict({"name": "Quaxxa", "server": REALM, "status": E["status1"], "line": line, "note": E["noNote"],
                 "nobody": E["nobody"], "topEmpty": E["topEmpty"], "n": 0, "avail": 0, "busy": 0, "zone": "",
                 "orders": [], "ordersEmpty": E["ordersEmpty"], "favs": [], "asks": [], "asksEmpty": E["asksEmpty"],
                 "top": [], "watch": [], "watchEmpty": E["watchEmpty"]}, **more)


def _game(F, code, data, module=True, cut=None):
    c = Client([F._stand_in(), F._addon("UADD")] + ([F._addon(F.MODULE)] if module else []), None, "enUS")
    c.lua.execute(read_text(os.path.join(HERE, "flow_mastercraft.lua")))
    if cut:
        import mc_prove
        c.lua.execute(mc_prove.CUT_LUA)
        m = c.H.mccut
        m.addon, m.file, m.old, m.new = map(lua_str, (F.MODULE,) + tuple(cut))
        c.H.boxQuiet = True
    c.start()
    c.H.pump(60)
    c.lua.execute(read_text(os.path.join(HERE, "flow_mc_home.lua")))
    T = c.H.mcHome
    for en, uk in (("Priest", "Жрець"), ("Mage", "Маг")):      # what a name source gives for the classes
        c.H.mc.names(lua_str(en), lua_str(uk))
    return c, T, bool(T.build(lua_str(code), lua_str(data)))


def _snap(T):       # {place: (text, font file, size, cyr or own, box)}
    return {r[0]: tuple(r[1:]) for r in (x.split("\1") for x in txt(T.snap()).split("\2")) if len(r) == 6}


def _plain(s):
    return re.sub(r"\|c[0-9a-fA-F]{8}|\|r", "", s)


def _diff(a, b, n):       # the places whose first n values are not the same in both
    return [(k, a.get(k, ())[:n], b.get(k, ())[:n]) for k in sorted(set(a) | set(b)) if a.get(k, ())[:n] != b.get(k, ())[:n]][:4]


def steps(check, F, cut=None):
    code, E = _source(F)
    check("home: each text found in the pinned Mastercraft by its place", all(E.values()), [k for k, v in E.items() if not v])
    if not all(E.values()):
        return False
    scenes = {"full": _full(E), "bare": _bare(E), "off": _bare(E, topEmpty=E["offWeek"], status=E["status2"])}
    scenes["off"]["line"] = scenes["off"]["line"].replace("Mage", "Druid")
    lua = {k: _lua(v).replace('gold="true"', "gold=true") for k, v in scenes.items()}
    c0, T0, ok0 = _game(F, code, lua["full"], module=False)
    c, T, ok = _game(F, code, lua["full"], cut=cut)
    check("home: the real page runs in both games", ok and ok0, (ok, ok0))
    M = c.H.mc

    def own(snap):
        return {k: v for k, v in snap.items() if not KEPT.match(k)}

    c.H.pump(3)
    check("layout first look: right with our words, before any refresh", not txt(T.layout()), txt(T.layout()))
    c.H.pump(60)
    for name in scenes:
        if name != "full":
            T0.fill(lua_str(lua[name]))
            T.fill(lua_str(lua[name]))
        c.H.pump(5)
        base, on = _snap(T0), _snap(T)
        size0 = txt(T0.sizes())
        if name == "off":                        # its class has no name in any source: that line whole English
            # (its size may be a step smaller: our button beside it is wider)
            check("words off: a class no source names keeps the whole line English, in its own font",
                  on["me.line"][:2] == base["me.line"][:2], (on["me.line"], base["me.line"]))
            on.pop("me.line"), base.pop("me.line")
        left = [(k, v[0]) for k, v in own(on).items() if not CYR.search(v[0]) and LATIN.search(_plain(base[k][0]))]
        check(f"words {name}: every own string ours", not left and set(on) == set(base) and len(own(on)) > 15, left or len(on))
        half = [(k, v[0]) for k, v in own(on).items() if LATIN.search(_plain(v[0]).replace("Mastercraft", ""))]
        check(f"words {name}: no string half ours, half English", not half, half)
        kept = [(k, v[0], base[k][0]) for k, v in on.items() if KEPT.match(k) and v[0] != base[k][0]
                and base[k][0] != "Unknown recipe"]
        check(f"words {name}: names, server, recipes as they were", not kept, kept)
        bad = [(k, v) for k, v in on.items() if CYR.search(v[0]) and not KEPT.match(k) and v[3] != "cyr" or v[4]]
        check(f"fonts {name}: Ukrainian in our font, no box", not bad, bad)
        check(f"layout on {name}: nothing cut, off its middle or on its neighbour", not txt(T.layout()), txt(T.layout()))
        if name == "full":
            check("layout on full: a button grows with our longer word", T.width("shop") > T0.width("shop"), T.width("shop"))
            check("words full: a recipe it does not know is our word", CYR.search(on["orders.rows.2.name"][0]), "")
            tip = txt(T.tip()).split("\2")
            check("tooltip on: ours, the player's note as typed", len(tip) == 2 and all(CYR.search(x) for x in tip)
                  and "Shop, just now" in tip[1] and not LATIN.search(tip[1].replace("Shop, just now", "")), tip)
        M.key(True)
        held = {k: (v[0].replace("\u2022", "\u00b7"),) + v[1:] if k == "me.line" else v     # its dots, which our font lacks
                for k, v in _snap(T).items()}
        held = {k: v for k, v in held.items() if k in on}
        lost = [k for k, v in held.items() if v[3] != on[k][3]]
        check(f"held {name}: still in our font where our words were", not lost, lost)
        check(f"held {name}: the control's English", not _diff(base, held, 1), _diff(base, held, 1))
        boxes = [(k, v) for k, v in held.items() if v[4]]
        raw = txt(T.raw())
        check(f"held {name}: the English kept is the page's own, its dots too", "\u00b7" in raw and "\u2014" not in raw, raw)
        check(f"held {name}: no box", not boxes, boxes)
        check(f"layout held {name}: right with the English", not txt(T.layout()), txt(T.layout()))
        if name == "full":
            check("tooltip held: the control's English", txt(T.tip()).split("\2")[1:] == [scenes[name]["note"]],
                  txt(T.tip()))
        old = [txt(T.old()).split("\1")]
        M.key(False)
        old += [txt(T.old()).split("\1")]
        check(f"older page's line: no box held {name}", LATIN.search(_plain(old[0][0])) and not old[0][1] + old[1][1], old)
        again = {k: v for k, v in _snap(T).items() if k in on}
        check(f"let go {name}: ours again, laid out right", not _diff(on, again, 5) and not txt(T.layout()),
              _diff(on, again, 5) or txt(T.layout()))
        M.uadd(lua_str("mastercraft off"))
        c.H.pump(40)
        off = {k: v for k, v in _snap(T).items() if k in on}
        check(f"off {name}: the control's English, font and size", not _diff(base, off, 4), _diff(base, off, 4))
        check(f"off {name}: the older page's line exact", txt(T.old()) == txt(T0.old()), (txt(T.old()), txt(T0.old())))
        check(f"off {name}: the control's widths",txt(T.sizes()) == size0, (txt(T.sizes()), size0))
        M.uadd(lua_str("mastercraft on"))
        c.H.pump(60)
        again = {k: v for k, v in _snap(T).items() if k in on}
        check(f"on again {name}: ours, laid out right", not _diff(on, again, 5) and not txt(T.layout()),
              _diff(on, again, 5) or txt(T.layout()))

    # every text the page asks its language table for, and each status and place line it may be handed
    ask = [s for s in txt(T.said()).split("\2") if LATIN.search(_plain(s)) and s != E["offWeek"]]   # (that one: glued)
    ask += [v for k, v in E.items() if k.startswith(("status", "quiet"))] + [E["zone"] % 3, "2 busy", "just now", "5 crafts"]
    none = [s for s in ask if not CYR.search(txt(M.uk(lua_str(s)) or ""))]
    check("words: each text the page can show is in our data", len(ask) > 25 and not none, none)
    # the page hidden while the words change: laid out when it shows
    T.fill(lua_str(lua["bare"]))
    T.show(False)
    M.uadd(lua_str("mastercraft off"))
    c.H.pump(40)
    T.show(True)
    c.H.pump(3)
    T0.fill(lua_str(lua["bare"]))
    check("layout shown again: hidden while the words changed, right when it shows", txt(T.sizes()) == txt(T0.sizes()), txt(T.sizes()))
    M.uadd(lua_str("mastercraft on"))
    c.H.pump(60)
    T.fill(lua_str(lua["full"]))
    M.key(True)
    T.fill(lua_str(lua["full"]))                 # Mastercraft fills it while the key is held
    check("filled while held: the page's own dots kept", txt(T.raw()).count("\u00b7") == 2, txt(T.raw()))
    M.key(False)
    T.orders(lua_str(E["offers"] % 9))           # an offer between two fills, then the key: the newer orders stay
    M.key(True)
    M.key(False)
    got = _snap(T).get("orders.rows.1.right", ("",))[0]
    check("orders: an offer between two fills stays, in our words", "9" in got and CYR.search(got), got)
    during, after = T.fight()
    check("fight: no fill in combat", during == 0, during)
    check("fight: one fill after it", after == 1, after)
    M.uadd(lua_str("combat off"))                # the key on in a fight too: no fill comes then to put the line right
    c.H.combat = True
    M.key(True)
    held = _snap(T)
    check("fight held: English, no box", not any(v[4] for v in held.values()) and "Priest" in held["me.line"][0], held["me.line"])
    M.key(False)
    check("fight let go: ours again", "Priest" not in _snap(T)["me.line"][0], _snap(T)["me.line"])
    c.H.combat = False
    c.H.fire("PLAYER_REGEN_ENABLED")
    check("frames that are not the page fill nothing", T.others(40) == 0, "")
    errs = c.errors() + c0.errors()
    check("home steps: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))
    was = bool(c.H.mccut.wasCut) if cut else True
    del c, c0, T, T0, M
    gc.collect()
    return was


def run(check, F, src):
    steps(check, F)


def mutants(check, F, src):
    for name, (f, old, new, step) in MUTANTS.items():
        k = read_text(os.path.join(session.REPO, F.MODULE, f)).count(old)
        if k != 1:
            check(f"mutant home-{name}: its fix is in {f} once", False, f"found {k} times")
            continue
        got = []
        was = steps(lambda what, ok, detail="": got.append((what, ok)), F, (f, old, new))
        bad = [w for w, ok in got if not ok]
        check(f"mutant home-{name}: {f} fix cut, '{step}' fails", was and any(step in w for w in bad),
              f"cut={was}; failed: {bad}")


if __name__ == "__main__":       # alone: python3 tools/harness/flow_mc_home.py [--prove]
    import flow_mastercraft as F
    out = []

    def check(name, ok, detail=""):
        out.append((name, bool(ok), str(detail)))
    if not F.rows():
        print("skipped: Mastercraft is not installed")
        sys.exit(1)
    run(check, F, None)
    if "--prove" in sys.argv:
        mutants(check, F, None)
    for name, ok, detail in out:
        print(("ok    " if ok else "FAIL  ") + "mc: " + name + (f"  [{detail}]" if detail else ""))
    print(f"{sum(ok for _, ok, _ in out)}/{len(out)} passed")
    sys.exit(0 if all(ok for _, ok, _ in out) else 1)
