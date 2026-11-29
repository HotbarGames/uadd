"""Part of flow_fxpb.py (game A): off and on again, then off while the hold key is held (also in combat)."""
import session
from flow_fxpb_words import BOTH_EN, CAMP_EN
from loader import txt

HELD = 0.4          # the hold key counts after 0.25 s
FRIZ = "Fonts\\FRIZQT__.TTF"


def checks(check, _eq, c, M, Cyr, want, REL, S):
    """want: flow_fxpb.want. REL: the text of the reload question (shown by M.askReload). S: the seed."""
    # Off: exact English and fonts; on again.
    M.askReload()
    M.uadd("fxpb off")
    _eq(check, "off: popup exact English", M.popup("text")[0], REL)
    check("off: popup font back", txt(M.popup("text")[1]) == FRIZ, M.popup("text")[1])
    M.popupHide()
    _eq(check, "off: own justify kept after its font object is back", M.justify("pageDesc"), "LEFT")
    check("off: font object's font back", txt(M.font("pageDesc")[0]) == FRIZ, M.font("pageDesc"))
    _eq(check, "off: bar text exact English", M.text("underLeft"), want(M, 5000, "en")[1])
    _eq(check, "off: label exact English", M.text("lock"), "Lock Bar")
    _eq(check, "off: Completed and Rested exact English", M.text("underRight"), BOTH_EN)
    _eq(check, "off: camp countdown exact English", M.text("camp"), CAMP_EN)
    own = "Interface\\AddOns\\ForeverXPbar\\Fonts\\BigNoodleToo.ttf"
    check("off: their own font exact", [(txt(p), s, txt(fl)) for p, s, fl in (M.font("underRight"), M.font("camp"))] == [(own, 12, ""), (own, 10, "OUTLINE")], f"{M.font('underRight')} {M.font('camp')}")
    _eq(check, "off: #476 exact English", M.text("since"), "+3 levels since you started")
    p, size, flags = M.font("underLeft")
    check("off: exact font (file, size, flags)", (txt(p), size, txt(flags)) == ("Interface\\AddOns\\ForeverXPbar\\Fonts\\BigNoodleToo.ttf", 14, ""), f"{p} {size} {flags!r}")
    check("off: no font of ours left", M.fontCount() == 0, M.fontCount())
    check("off: chat AddMessage put back", M.chatPutBack(), "")
    M.tick(5001)
    _eq(check, "off: a tick stays English", M.text("underLeft"), want(M, 5001, "en")[1])
    M.uadd("fxpb on")
    M.tick(5002)
    _eq(check, "on again: tick Ukrainian", M.text("underLeft"), want(M, 5002, "uk")[1])
    _eq(check, "on again: label Ukrainian", M.text("lock"), S["Lock Bar"])
    check("on again: guard", not session.cyr_boxes(c), session.cyr_boxes(c)[:3])
    # Off while Shift is held: its own fonts back all the same; then off while held in combat (the off waits for
    # combat's end and runs outside the slash command: U.FontsForced in Screen.lua).
    for combat in (False, True):
        what = "off while held" + (" in combat" if combat else "")
        M.askReload()
        M.key(True)
        M.wait(HELD)
        if combat:
            M.combat(True)
        M.uadd("fxpb off")
        if combat:
            M.wait(0.1)
            M.combat(False)
        M.wait(0.1)
        _eq(check, what + ": bar text exact English", M.text("underLeft"), want(M, 5002, "en")[1])
        _eq(check, what + ": Completed and Rested exact English (its own bullet back)", M.text("underRight"), BOTH_EN)
        p, size, flags = M.font("underLeft")
        check(what + ": exact font (file, size, flags), no record", (txt(p), size, txt(flags)) == (own, 14, "")
              and M.kept("underLeft")[0] is False, f"{p} {size} {flags!r} {M.kept('underLeft')}")
        check(what + ": their own font exact", [(txt(p), s, txt(fl)) for p, s, fl in (M.font("underRight"), M.font("camp"))] == [(own, 12, ""), (own, 10, "OUTLINE")], f"{M.font('underRight')} {M.font('camp')}")
        check(what + ": font object's font back", txt(M.font("pageDesc")[0]) == FRIZ, M.font("pageDesc"))
        _eq(check, what + ": popup exact English", M.popup("text")[0], REL)
        check(what + ": popup font back, no record", txt(M.popup("text")[1]) == FRIZ and M.popupKept()[0] is False,
              f"{M.popup('text')[1]} {M.popupKept()}")
        check(what + ": no font of ours left", M.fontCount() == 0, M.fontCount())
        M.key(False)
        M.wait(0.1)
        check(what + ", released: its own font", txt(M.font("underLeft")[0]) == own and M.fontCount() == 0,
              f"{M.font('underLeft')} {M.fontCount()}")
        M.popupHide()
        M.uadd("fxpb on")
        M.tick(5002)
        _eq(check, what + ", on again: tick Ukrainian", M.text("underLeft"), want(M, 5002, "uk")[1])
        check(what + ", on again: our font", Cyr(M.font("underLeft")[0]), M.font("underLeft"))
    check("off while held: guard", not session.cyr_boxes(c), session.cyr_boxes(c)[:3])
