"""The extra steps ("m...") of flow_lt_mut.py: steps flow_lt.steps lacks, each run on a fresh game with or without
a cut. Each takes (q, c, M, E, en). No English of LootTriage here (no licence): every text is read at run time."""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import flow_lt as F  # noqa: E402
from flow_pawn_game import cyr  # noqa: E402
from loader import lua_str, txt  # noqa: E402

ZORP = "Зорп"                      # the made-up Ukrainian game name of flow_lt.lua
LINKED = {"Code.13c59ccc": 2, "Code.8ffcf1a4": 1, "Code.64358fe7": 1}   # its templates with a link: its slot
SUFFIX = ("Code.7866be7e", "Code.673bcf4b")             # pieces of ours in brackets (a quest line's tail)


def fill(t, vals):
    it = iter(vals)
    return re.sub(r"%[sd]", lambda m: next(it, ""), t)


def piece(en):
    return en.get("Code.ca207745", "").replace("%d", "7")


def linked(en, name, rest=None):
    """{key: line} for its templates with a link: the link named name, the other slot our piece (or rest)."""
    out = {}
    for k, at in LINKED.items():
        if k in en:
            v = [rest if rest is not None else piece(en)] * 2
            v[at - 1] = F_link(name)
            out[k] = fill(en[k], v)
    return out


def F_link(name):
    return "|cff1eff00|Hitem:4711::::::::60:::::|h[" + name + "]|h|r"


def tr(M, s):
    return txt(M.tr(lua_str(s)))


def ours_tip(M):
    """A tooltip line of its own file that comes out ours (English, Ukrainian)."""
    for r in F.rows():
        if {f for f, _ in r[3]} & set(F.TIPS) and "%" not in r[1] and "\n" not in r[1]:
            o = tr(M, r[1])
            if cyr(o):
                return r[1], o
    return None, None


def m_link(q, c, M, E, en):
    known = {k: tr(M, s) for k, s in linked(en, M.ITEM).items()}
    lost = {k: (s, tr(M, s)) for k, s in linked(en, "Quix Gizmo").items()}
    # the game's own links have a named colour since the triage of 2026-12-28 ("|cnIQ0:"): the same lines ours
    named = [tr(M, s.replace("|cff1eff00", "|cnIQ0:")) for s in linked(en, M.ITEM).values()]
    q("m1 a link UALL lacks: line whole English; one it knows: ours, a named colour too",
      any(cyr(o) and ZORP in o for o in known.values())
      and len(named) == len(known) and [o.replace("|cnIQ0:", "|cff1eff00") for o in named] == list(known.values()) and lost and all(o == s for s, o in lost.values()),
      [o for _, o in lost.values()][:2])


def m_quest(q, c, M, E, en):
    tail = next((en[k] for k in SUFFIX if k in en and "%" not in en[k]), None)
    head = next((r[1] for r in F.rows() if {f for f, _ in r[3]} & set(F.TIPS) and "%" not in r[1]
                 and r[1].startswith("LootTriage: ")), None)   # a quest line follows a line with its prefix
    lost ="  Quix Wobbly Hunt" + (tail or "")
    out = lines = None
    if head and tail:
        lines = F.lines(M.tip(lua_str(head), lua_str(lost), lua_str("  " + txt(M.QUEST) + tail)))
        out = lines[1]
    q("m2 an unknown quest with our tail in brackets: line whole English; a known one ours",
      tail and out == lost and cyr(lines[2]) and ZORP in lines[2], lines)


def m_font(q, c, M, E, en):
    c.lua.execute("UADD.CyrOnLocked = function() return nil end UADD.CyrOnOwn = function() return nil end")
    M.uadd("lt off")
    M.uadd("lt on")
    S = F.snap(M)
    bad, n = M.fonts()
    bad = [txt(b) for b in bad.values()]
    same = {k: S[k] for k in S if k[0] in "WXDC" and S[k] != E[k]}
    m = F.menu(M, True)
    M.closeMenu()
    q("m4 our font cannot be set: its window, dropdown, menu and What's New stay English",
      not same and not bad and m and all(not cyr(t) for t, _, _ in m), bad[:3] or list(same)[:5] or m)


def m_blocks(q, c, M, E, en):
    line, _ = ours_tip(M)
    s = (line or "") + "\n\nQuix wobbly gizmo."
    out = tr(M, s)
    q("m8 a tip with one block not ours: whole English", line and out == s, out[:200])


def m_late(q, c, M, E, en):
    c.lua.execute(r"""
        local A = UADD.UALL
        local item = A.Item
        A.Item = function(name, ...)
            if name == "Quix Later" then return LtMutLate and "\208\151\208\190\209\128\208\191" or nil end
            return item(name, ...)
        end""")
    got = []
    for k, s in linked(en, "Quix Later").items():
        c.lua.execute("LtMutLate = false")
        a = tr(M, s)
        c.lua.execute("LtMutLate = true")
        got.append((s, a, tr(M, s)))
    q("m9 a route that answers late: first show English, the next ours",
      got and all(a == s for s, a, _ in got) and any(cyr(b) and ZORP in b for _, _, b in got),
      [b for _, _, b in got][:2])


def m_ends(q, c, M, E, en):
    outs = [(s, tr(M, s)) for k, s in linked(en, M.ITEM, rest="").items() if LINKED[k] == 1]
    q("m10 a link with its number left out: ours", outs and any(cyr(o) and ZORP in o for _, o in outs)
      and all(F.whole(o, s) for s, o in outs), [o for _, o in outs][:2])


def m_row(q, c, M, E, en):
    r = M.drawRow()
    was = txt(r.Text.GetText(r.Text))
    M.uadd("lt off")
    b = r.Button.GetFontString(r.Button)
    now = (txt(r.Text.GetText(r.Text)), txt(b.GetText(b)))
    M.uadd("lt on")
    q("m11 a drawn panel row: English right after off", cyr(was) and now == (E["R:text"], E["R:button"]),
      (was, now))


def m_again(q, c, M, E, en):
    M.wait(4)                                    # past the settle time: an error counts (as flow_lt step 12)
    M.fault(5)
    for _ in range(3):
        M.lt("")
    M.wait(0.3)                                  # U.TurnOff runs one frame later
    was = M.on()
    M.uadd("lt on")
    w = M.stand().win
    w.Refresh()                                  # its own redraw: its English on every label
    now = [txt(x.fs.GetText(x.fs)) for x in w.labels.values()]
    q("m12 off for errors, then on: its next redraw ours (lesson 19)", not was and now and all(cyr(x) for x in now),
      now[:3])


NEW = {"m1": m_link, "m2": m_quest, "m4": m_font, "m8": m_blocks, "m9": m_late, "m10": m_ends, "m11": m_row,
       "m12": m_again}
