"""Steps 7-12 of flow_scrap.py (what each checks is told there): Scrap2's chat lines, its key bindings, its saved data, what
is not its own, off and on many times, and the self-test; and games B and C. Lua: flow_scrap_more.lua."""
import re

from flow_pawn_game import cyr, errors
from loader import txt

PAGES = ("new tag", "welcome 1", "welcome 3", "settings")


def lines(M):
    """{what it did: (its line in the first chat window, in the second)}."""
    return {txt(r[1]): (txt(r[2]), txt(r[3])) for r in M.chat().values()}


def bindings(M):
    return [txt(x) for x in M.bindings().values()]


def chat(check, M, en, twin):
    A = lines(M)
    ours = [k for k in A if k not in ("destroyed", "an unknown item")]
    bad = [(k, A[k]) for k in ours if A[k][0] != A[k][1] or not all(map(cyr, A[k][0].split(" / ")))]
    check(f"7 its chat lines ({len(ours)}) are ours, the same in every chat window", len(ours) == 6 and not bad, bad[:3])
    check("7 the player's tag, named as one of its own, stays as typed", f"{twin}|r" in A["the player's tag"][0],
          A["the player's tag"])
    kept = [(k, en[k], A[k]) for k in ("destroyed", "an unknown item") if not en[k][0] or A[k] != en[k]]
    check("7 whole lines stay English: one with an item link, one with an item no source knows", not kept, kept)


def bound(check, uadd, c, M, en):
    b1 = bindings(M)
    M.key(True)
    b2 = bindings(M)
    M.key(False)
    uadd(c, "scrap off")
    b3 = bindings(M)
    uadd(c, "scrap on")
    b4 = bindings(M)
    check(f"8 its key bindings' names ({len(b1)}) ours; held and off English; ours again",
          len(b1) >= 9 and all(map(cyr, b1)) and b2 == b3 == en and b4 == b1, (b1[:2], b2[:2], b3[:2]))


def many(check, F, c, M):
    M.open(F.scenes(M)[0])
    ours = F.snap(M)
    c.H.combat = True
    c.H.fire("PLAYER_REGEN_DISABLED")
    F.uadd(c, "scrap off")
    F.uadd(c, "scrap on")
    c.H.combat = False
    c.H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.5)
    check("11 off and on in a fight: ours when it ends", F.snap(M) == ours, F.differ(ours, F.snap(M)))
    for _ in range(25):
        F.uadd(c, "scrap off")
        F.uadd(c, "scrap on")
    M.wait(0.5)
    check("11 off and on 25 times: ours", F.snap(M) == ours, F.differ(ours, F.snap(M)))
    M.close()


def audit(check, c):
    c.H.call("/uadd audit scrap", c.lua.globals().SlashCmdList.UADD, "audit scrap")
    c.H.pump(6000, c.lua.eval("function() return not UADD.SelfTestBusy() end"), 0.05)
    rec = c.lua.globals().UADD.SelfTestLast()
    m = rec and rec.modules and rec.modules.scrap

    def of(k):
        got = m and m[k]
        return [txt(e if isinstance(e, str) else e.t or "") for e in got.values()] if got else []
    opened, back = of("opened"), of("back")
    shut = c.lua.eval("not (Scrap2.Frame:IsVisible() or CustomTutorials1:IsVisible() or SettingsPanel:IsVisible())")
    check("12 /uadd audit opens its window, the new tag's, the welcome window's 3 pages and the settings; all shut after",
          rec and rec.done and not rec.err and m and not m.err and not m.skip and shut and m.pages == 5
          and all(any(p in o for o in opened) for p in PAGES) and len(of("unopened")) == 2 and not back,
          (opened, m and m.pages, shut, m and (m.err or m.skip), back[:3]))
    left = [t for t in of("left") if re.search("[a-z]{3} [a-z]{3}", t)]
    check("12 the self-test finds no sentence of its windows English", not left, left[:4])


def saved(check, M):
    got = [txt(x) for x in M.saved().values()]
    check("9 nothing of ours in its saved data", not got, got[:3])


def foreign(check, M):
    n = M.foreign()
    check("10 a tooltip and a menu that are not its own: none of our work", n == 0, n)


def rows(check, F, M):
    M.open("window: items")
    n = sum(F.MARKUP.sub("", t).strip() == F.TWIN for t in F.words(F.snap(M)))
    check("1 of two tags with one name only the player's stays as typed", n == 1, n)


def fits(check, c, M):
    """Its own layout, run once more by our text, changes nothing: the page already has the height our text needs."""
    bad = []
    for i in (1, 2, 3):
        M.open(f"welcome {i}")
        more = c.lua.eval("function() local w = CustomTutorials1.widget local was = w:GetHeight() "
                          "HARNESS.ns.UADD_Scrap.Screen.Fit(w) return w:GetHeight() - was end")()
        if abs(more) > 0.5:
            bad.append((i, more))
    check("1 the welcome window's pages are laid out by our text", not bad, bad)


def rest(check, F, c, M, E):
    """Steps 7-12. F: flow_scrap."""
    chat(check, M, E["chat"], F.TWIN)
    bound(check, F.uadd, c, M, E["bindings"])
    saved(check, M)
    foreign(check, M)
    rows(check, F, M)
    fits(check, c, M)
    many(check, F, c, M)
    audit(check, c)


def waits(check, F):
    c, _ = F.game(target=False)
    F.uadd(c, "scrap")
    check("game B (no Scrap): the module waits", any("Scrap" in x and "чекає" in x for x in c.chat()), c.chat()[-3:])
    errors(c, check, "game B")
    del c
    c, M = F.game(later=())
    F.uadd(c, "scrap off")
    F.uadd(c, "scrap on")
    b = bindings(M)
    check("game C (its window and settings not installed): its key bindings ours all the same", b and all(map(cyr, b)), b[:3])
    errors(c, check, "game C")
