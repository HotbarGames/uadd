"""Part of flow_auc.py (game A): the hold key (English in our font, record kept) and off while it is held."""
import flow_auc_head
from loader import txt

HELD = 0.4              # the hold key counts after 0.25 s
FONT = ("Interface\\AddOns\\Auctionator\\Fonts\\StandIn.ttf", 13, "OUTLINE")


def _eq(check, name, got, want):
    got = txt(got)
    check(name, got == want, f"{got!r} | want {want!r}")


def _font(M, *where):
    p, size, flags = M.font(*where)
    return txt(p), size, txt(flags)


def hold_key(check, M, Cyr, u, uo):
    M.key(True)
    M.wait(HELD)
    _eq(check, "Shift: button exact English", M.text("text", "searchButton"), "Search")
    # Held: the English stays in our font (its file draws Latin too), the record of its own font kept (the owner,
    # 2026-11-27, docs/LESSONS5.md "the hold key keeps our font"); off gives its own font back (game_a).
    check("Shift: button English in our font, its own font's record kept",
          Cyr(M.font("text", "searchButton")[0]) and M.kept("text", "searchButton") == (True, True),
          f"{M.font('text', 'searchButton')} {M.kept('text', 'searchButton')}")
    _eq(check, "Shift: row cell exact English", M.text("cell", "shop", 2, 2), "Yes")
    flow_auc_head.held(check, M)
    _eq(check, "Shift: date exact English", M.text("cell", "history", 1, 1), "Tuesday, February 25")
    _eq(check, "Shift: tooltip exact English", M.text("tip", 4, "Right"), "|cffffffff3 days|r")
    _eq(check, "Shift: popup exact English", M.text("popup", "text"), "The price of " + txt(M.link()) +
        " looks a bit low. Are you sure you want to post at that price?")
    _eq(check, "Shift: menu exact English", M.text("menu", 1), "Name")
    M.key(False)
    M.wait(0.1)
    _eq(check, "Shift up: button Ukrainian", M.text("text", "searchButton"), uo("Search"))
    _eq(check, "Shift up: row cell Ukrainian", M.text("cell", "shop", 2, 2), u("UNDERCUT_YES"))
    _eq(check, "Shift up: date Ukrainian", M.text("cell", "history", 1, 1), "Вівторок, 25 лютого")
    _eq(check, "Shift up: tooltip Ukrainian", M.text("tip", 4, "Right"), "|cffffffff" + u("X_DAYS") % "3" + "|r")
    _eq(check, "Shift up: popup Ukrainian", M.text("popup", "text"), u("CONFIRM_POST_LOW_PRICE") % txt(M.link()))
    _eq(check, "Shift up: menu Ukrainian", M.text("menu", 1), uo("Name"))
    M.menuHide()
    M.popupHide()


def off_held(check, M, Cyr, uo):
    """Off while Shift is held: its own fonts back all the same; then off while held in combat (the off waits for
    combat's end and runs outside the slash command: U.FontsForced in Screen.lua)."""
    for combat in (False, True):
        what = "off while held" + (" in combat" if combat else "")
        M.key(True)
        M.wait(HELD)
        if combat:
            M.combat(True)
        M.uadd("auctionator off")
        if combat:
            M.wait(0.1)
            M.combat(False)
        M.wait(0.1)
        for where, en in ((("text", "searchButton"), "Search"), (("text", "skipLabel"), "Skip"),
                          (("header", "price"), "Price"), (("cell", "history", 1, 1), "Tuesday, February 25")):
            _eq(check, f"{what}: {where[1]} exact English", M.text(*where), en)
            check(f"{what}: {where[1]} exact font, no record", _font(M, *where) == FONT and M.kept(*where)[0] is False,
                  f"{M.font(*where)} {M.kept(*where)}")
        check(what + ": no font of ours left", M.fontCount() == 0, M.fontCount())
        M.key(False)
        M.wait(0.1)
        check(what + ", released: its own font", _font(M, "text", "searchButton") == FONT and M.fontCount() == 0,
              f"{M.font('text', 'searchButton')} {M.fontCount()}")
        M.uadd("auctionator on")
        M.results(4)
        _eq(check, what + ", on again: button Ukrainian", M.text("text", "searchButton"), uo("Search"))
        check(what + ", on again: our font", Cyr(M.font("text", "searchButton")[0]), M.font("text", "searchButton"))
