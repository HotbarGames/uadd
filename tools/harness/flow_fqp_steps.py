"""The steps of flow_fqp.py, each on a running game (c, M = flow_fqp._game). The English is the installed Forever
Quest Pins' own (its L keys, read by drift_fqp.extract, found here by hash); the Ukrainian is the module's data.
Each step returns whether its first sub-check passed (the one its mutant must break); STEPS names them."""
import os
import re
import sys
from pathlib import Path

import halves
import session
from loader import lua_str, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import drift_fqp  # noqa: E402
import halves_cover  # noqa: E402
import hashtext  # noqa: E402

# The breadcrumb sentence and the line its body glues after it ("\n", since 1.1.9). The abandoned-quest chat line
# (13:8d5be727) is gone since 1.1.9: its dialog abandons nothing now.
CRUMB, HINT = "59:c29df838", "66:fa7838b2"
GOLD, DIM, END = "|cffffd100", "|cff9d9d9d", "|r"
TAG = "Forever Quest Pins:|r "
KNOWN = {"Quix Hunt": "Полювання Квікса", "Zorp Trail": "Стежка Зорпа", "Blatter Vale": "Долина Блаттер"}
STRANGER = "Wobble Moor"                             # a name UADD.UALL does not know
STEPS = {
    "login": "1 at login: its pin filters in the World Map tracking menu (Cyrillic font), setup window, settings "
             "page and tips ours, What's New its English",
    "spoiled": "1 spoiled words not used (a % spec or an escape the English lacks)",
    "menu": "2 its pin filters in the World Map tracking menu ours in a Cyrillic font (no boxes), off gives its "
            "English, on gives ours back",
    "menu order": "2 the client runs the tracking menu's modifiers in its own order (ours first, then its own, then "
                  "a Shortest Path Forever block after a divider): its rows ours in a Cyrillic font; the other "
                  "addon's row with one of its English labels stays English (lesson 72)",
    "hold": "3 hold key: tracking menu filters, setup window, breadcrumb dialog, tips, What's New and L English, "
            "back on release",
    "hold canvas": "3 hold canvas (texts with a bit glued on: the level range, \" (BETA)\", two joined sentences): "
                   "English while held, ours on release",
    "names": "4 names: the breadcrumb body (its sentence and the line glued after it) ours only when every name "
             "is known (UADD.UALL), else whole English, also with another line after it; root stubs change "
             "nothing; no Lc.NAMES key in L; every What's New line stays English (lesson 43)",
    "untitled": "4 untitled quest (its L[\"Quest \"] is our word): a breadcrumb body that is not ours "
                "is whole English (\"Quest 5\"), off too; ours when every name is known (lesson 27)",
    "off": "5 off: tracking menu filters, setup window, breadcrumb dialog, tips, What's New and L English again",
    "off canvas": "5 off canvas (level range label): English again",
    "on": "5 on again: all ours, status line says so",
    "tree": "6 settings tree: the names of its 5 pages under the main one ours, English while held and off, "
            "ours again",
    "labels": "6 tracker sort and filter names (its settings drop-downs, its tracker menu) ours, English while "
              "held and off, ours again",
    "tracker menu": "6 tracker right-click menu ours, English while held and off, ours again",
    "faults": "5 five errors turn it off, English back",
    "tips": "5 tips back after 5 errors",
}


def cyr(s): return re.search("[Ѐ-ӿ]", s or "") is not None  # noqa: E704
def bare(s): return re.sub(r"\|c[0-9a-fA-F]{8}|\|r", "", s or "")  # noqa: E704
def latin(s): return re.search("[A-Za-z]", bare(s)) is not None  # noqa: E704
def gold(s): return GOLD + s + END  # noqa: E704


def keys():
    """{hash: English} for every L key of the installed Forever Quest Pins that has a slot, and HINT."""
    rows = drift_fqp.extract(Path(session.addons_dir()) / "ForeverQuestPins")
    return {hashtext.key(r[2]): r[2] for r in rows if "%" in r[2] or hashtext.key(r[2]) == HINT}


def fill(en, *vals):
    out = en
    for v in vals:
        out = out.replace("%s", v.replace("%", "%%"), 1)
    return out.replace("%%", "%")


def body_en(K, t1, t2, zone=None, tail=None):
    """The body as Forever Quest Pins builds it: the sentence, a line break, its second line (Breadcrumbs.lua)."""
    head = fill(K[CRUMB], gold(t1), gold(t2) + (" " + DIM + "(" + zone + ")" + END if zone else ""))
    return head + "\n" + (K[HINT] if tail is None else tail)


def counts(M):
    """Cyrillic counts of each place: menu, setup, crumb, canvas, tips, news, L; and the totals they reach."""
    _, n, menu, box = M.menu()
    tshown, tips = M.tips()
    lines, news, _ = M.news()
    return {"menu": menu, "setup": M.scan("setup")[1], "crumb": M.scan("crumb")[1], "canvas": M.scan("canvas")[1],
            "tips": tips, "news": news, "left": M.left(), "boxes": box}, {"menu": n, "tips": tshown, "news": lines}


def login(check, M):
    got, full = counts(M)
    miss = {w: txt(M.scan(w)[2]) for w in ("setup", "canvas")}
    # What's New stays its English (lesson 43): lines there, none of them Cyrillic.
    ok = (M.there("canvas") and full["menu"] > 0 and got["menu"] == full["menu"] and got["setup"] > 0
          and got["canvas"] > 0 and not any(miss.values()) and got["tips"] == full["tips"] > 0
          and full["news"] > 0 and got["news"] == 0 and got["boxes"] == 0)
    check(STEPS["login"], ok, (got, full, {k: v[:120] for k, v in miss.items() if v}))
    return ok


def spoiled(check, M):
    a, b = M.badKeys()
    ok = bool(a and b) and all(M.L(k) in (None, k) and M.word(k) is None for k in (a, b))
    check(STEPS["spoiled"], ok, (txt(a), txt(b)))
    return ok


def menu(check, M):
    """Its pin filters in the World Map's tracking menu: each row ours in a Cyrillic font (a row that shows
    Cyrillic in a font without it counts as boxes), off its English, on ours again."""
    t1, n, on1, box1 = M.menu()
    M.uadd(lua_str("foreverquestpins off"))
    t_off, n_off, off, box_off = M.menu()
    left = M.left()
    M.uadd(lua_str("foreverquestpins on"))
    _, _, on2, box2 = M.menu()
    t1, t_off = txt(t1), txt(t_off)
    ok = (n > 0 and on1 == n and off == 0 and left == 0 and on2 == n and n_off == n
          and box1 == box_off == box2 == 0 and latin(t_off))
    check(STEPS["menu"], ok, f"{n} rows: on {on1}, off {off} (L left {left}), on again {on2}; boxes "
          f"{box1}/{box_off}/{box2}; {t1[:80]} / {t_off[:80]}")
    return ok


SPF_ROW = "Class quest"     # one of its labels, as another addon's row after a divider


def menu_order(check, M):
    """The menu with its modifiers in the client's order (flow_fqp_pages.lua M.clientOrder): ours before its own,
    then a Shortest Path Forever-like block. Its rows still ours, the other block's row English."""
    M.spfRow, M.clientOrder = lua_str(SPF_ROW), True
    try:
        t, n, on, box = M.menu()
        spf = txt(M.spfShown) if M.spfShown is not None else None
    finally:
        M.spfRow, M.clientOrder = None, False
    ok = n > 0 and on == n and box == 0 and spf == SPF_ROW
    check(STEPS["menu order"], ok, f"{n} rows: ours {on}, boxes {box}; the other block's row {spf!r}; {txt(t)[:80]}")
    return ok


def hold(check, M):
    before, full = counts(M)
    label0, join0 = txt(M.label()), txt(M.joinedText() or "")
    M.hold(True)
    M.wait(1)
    held, label, join = counts(M), txt(M.label()), txt(M.joinedText() or "")
    M.hold(False)
    M.wait(1)
    after, label2 = counts(M)[0], txt(M.label())
    held = held[0]
    ok = (M.shown() is False and all(held[k] == 0 for k in ("menu", "setup", "crumb", "tips", "news", "left"))
          and all(after[k] == before[k] for k in ("menu", "setup", "crumb", "tips", "news", "left")))
    check(STEPS["hold"], ok, (before, held, after))
    okc = bool(label0) and cyr(label0) and not cyr(label) and cyr(label2) and held["canvas"] == 0 \
        and after["canvas"] == before["canvas"] and cyr(join0) and not latin(join0.replace("Blizzard", "")) \
        and latin(join) and not cyr(join) and txt(M.joinedText() or "") == join0
    check(STEPS["hold canvas"], okc, (label0, label, label2, before["canvas"], held["canvas"], after["canvas"]))
    return {"hold": ok, "hold canvas": okc}


def names(check, c, M, K):
    M.known(True)
    full, half, nozone = body_en(K, "Quix Hunt", "Zorp Trail", "Blatter Vale"), \
        body_en(K, "Quix Hunt", "Zorp Trail", STRANGER), body_en(K, "Quix Hunt", "Zorp Trail")
    other = body_en(K, "Quix Hunt", "Zorp Trail", "Blatter Vale", tail="Wobbly gizmo line.")
    got = {}
    for name, en in (("full", full), ("stranger", half), ("no zone", nozone), ("other tail", other)):
        M.setBody(lua_str(en))
        got[name] = txt(M.body())
    M.rootOnly()
    M.setBody(lua_str(full))
    got["root"] = txt(M.body())
    M.known(True)
    # What's New: every line stays its English (lesson 43), the ones that quote quest names too.
    news = txt(M.newsLines()).split("\n")
    news_ok = bool(news) and not any(cyr(t) for t in news)
    got["news"] = " / ".join(t[:40] for t in news)
    ours = [got[k] for k in ("full", "no zone")]
    ok = (all(cyr(t) and not latin(t) and "\n" in t for t in ours) and all(v in got["full"] for v in KNOWN.values())
          and got["stranger"] == half and got["other tail"] == other
          and got["root"] == full and M.namesWritten() == 0 and news_ok)
    check(STEPS["names"], ok, {k: v[:90] for k, v in got.items()} | {"names in L": M.namesWritten()})
    return ok


def untitled(check, c, M, K):
    """A quest with no title: Forever Quest Pins puts our L["Quest "] word and its id into the line (lesson 27)."""
    M.known(True)
    q, en = txt(M.word(lua_str("Quest "))) + "5", "Quest 5"
    got = {}
    M.setBody(lua_str(body_en(K, q, STRANGER)))
    got["stranger"] = txt(M.body())
    M.setBody(lua_str(body_en(K, q, "Zorp Trail", "Blatter Vale")))
    got["ours"] = txt(M.body())
    M.uadd(lua_str("foreverquestpins off"))
    got["off"] = txt(M.body())
    M.uadd(lua_str("foreverquestpins on"))
    got["on"] = txt(M.body())
    ok = (got["stranger"] == body_en(K, en, STRANGER) and got["off"] == body_en(K, en, "Zorp Trail", "Blatter Vale"))
    oks = all(cyr(got[k]) and not latin(got[k]) and q in got[k] for k in ("ours", "on"))
    check(STEPS["untitled"], ok and oks, {k: v[:90] for k, v in got.items()})
    return ok


def off(check, c, M, K):
    M.known(True)
    en = body_en(K, "Quix Hunt", "Zorp Trail", "Blatter Vale")
    M.setBody(lua_str(en))
    on1 = txt(M.body())
    before, full = counts(M)
    M.uadd(lua_str("foreverquestpins off"))
    got, label, body = counts(M)[0], txt(M.label()), txt(M.body())
    ok = cyr(on1) and body == en and all(got[k] == 0 for k in ("menu", "setup", "crumb", "tips", "news", "left"))
    check(STEPS["off"], ok, (got, body[:80]))
    okc = got["canvas"] == 0 and bool(label) and not cyr(label)
    check(STEPS["off canvas"], okc, (got["canvas"], label))
    M.uadd(lua_str("foreverquestpins on"))
    again = counts(M)[0]
    M.uadd(lua_str("foreverquestpins"))
    said = "\n".join(c.chat()[-4:])
    oks = all(again[k] == before[k] for k in before) and cyr(txt(M.label())) and \
        "увімкнено: Forever Quest Pins українською" in said
    check(STEPS["on"], oks, (before, again, said[-160:]))
    return {"off": ok, "off canvas": okc}


def pages(check, M):
    """Its settings pages under the main one (Forever Quest Pins 1.1): their names in the tree, and the tracker's
    sort and filter names, read from tables its Config.lua fills at load; on, held, released, off, on again."""
    def look():
        names, n = M.catNames()
        labels, nl, lc = M.trackerLabels()
        menu, nm, mc = M.trackerMenu()
        return {"tree": (n, txt(names)[:120]), "labels": (lc, nl, txt(labels)[:120]),
                "tracker menu": (mc, nm, txt(menu)[:120])}
    count, built = M.pages()
    got = {"on": look()}
    M.hold(True)
    M.wait(1)
    got["held"] = look()
    M.hold(False)
    M.wait(1)
    got["released"] = look()
    M.uadd(lua_str("foreverquestpins off"))
    got["off"] = look()
    M.uadd(lua_str("foreverquestpins on"))
    got["on again"] = look()
    full = {"tree": count, "labels": got["on"]["labels"][1], "tracker menu": got["on"]["tracker menu"][1]}
    out = {}
    for step in ("tree", "labels", "tracker menu"):
        ok = (full[step] > 0 and all(got[w][step][0] == full[step] for w in ("on", "released", "on again"))
              and all(got[w][step][0] == 0 for w in ("held", "off")))
        if step == "tree":
            ok = ok and count == built == 5
        check(STEPS[step], ok, {w: got[w][step] for w in got} | {"pages": (count, built)})
        out[step] = ok
    return out


def faults(check, c, M):
    M.wait(4)
    M.menuThrow(True)
    for _ in range(5):
        M.menu()
    M.wait(0.3)
    M.menuThrow(False)
    got = counts(M)[0]
    said = "\n".join(c.chat()[-8:])
    ok = not M.on() and "вимкнено до кінця сесії" in said and got["menu"] == 0 and got["left"] == 0 \
        and got["news"] == 0 and got["setup"] == 0 and got["canvas"] == 0
    check(STEPS["faults"], ok, (M.on(), got, said[-200:]))
    shown, tips = M.tips()
    okt = shown > 0 and tips == 0
    check(STEPS["tips"], okt, f"{tips} of {shown} tooltips still Cyrillic")
    return {"faults": ok, "tips": okt}


def templates(M, K):
    """The halves check's templates: each text as Forever Quest Pins builds it (M.half reads "path")."""
    g = {1: "Quix Hunt", 2: "Zorp Trail", 3: "Blatter Vale"}
    crumb = K[CRUMB].replace("%s", gold("%s"))
    a, _, b = crumb.rpartition(gold("%s"))
    zoned = a + gold("%s") + " " + DIM + "(%s)" + END + b
    tail = "\n" + K[HINT].replace("%", "%%")
    tps = [halves.tpl("crumb", crumb + tail, good=g, path="crumb"),
           halves.tpl("crumb zone", zoned + tail, good=g, path="crumb")]
    head = M.head()
    if head:
        tps.append(halves.tpl("chat head", GOLD + TAG + txt(head), free={1: "Quix"}, path="chat"))
    for k, en in sorted(K.items()):
        if k in (CRUMB, HINT) or "s" not in halves_cover.kinds(en):
            continue
        if M.isFinder(lua_str(en)):     # its Quest Finder's lines: through ns.Finder.Line, names it knows as good
            good = {i: ("10-20" if en.startswith("Level ") else "Blatter Vale")
                    for i, kind in enumerate(halves_cover.kinds(en), 1) if kind == "s"}
            tps.append(halves.tpl(k, en, good=good, path="finder"))
        else:
            tps.append(halves.tpl(k, en, path=en))
    return tps
