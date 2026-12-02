"""UADD_Mastercraft, games A (English client) and C (ruRU client) of flow_mastercraft.py, split out of it for the size
budget. Like flow_mc_hold.py they take the flow module F (its helpers: _game, _snap, _want, _diff, _errors, MODULE).
"""
import halves_mods
import hashtext
import session
from loader import lua_str, txt


def game_a(F, check, facts, p, src, temps):
    _game, _stand_in, _addon, MODULE = F._game, F._stand_in, F._addon, F.MODULE
    _snap, _want, _diff, _errors = F._snap, F._want, F._diff, F._errors
    UNKNOWN, COLOUR = F.UNKNOWN, F.COLOUR
    c, M = _game([_stand_in(), _addon("UADD"), _addon(MODULE)], "enUS", p)
    check("module on after login", M.loaded() and M.on(), "")
    M.later()
    english = {"label": p["label"], "colour": COLOUR + p["colour"] + "|r", "spaces": "  " + p["spaces"] + " ",
               "upper": p["upper"].upper(), "fit": p["fit"], "unknown": UNKNOWN, "goals:long": p["long"],
               "goals:tpl": p["tpl_en"], "goals:unknown": UNKNOWN}
    want = {"label": _want(M, p["label"]), "colour": COLOUR + _want(M, p["colour"]) + "|r",
            "spaces": "  " + _want(M, p["spaces"]) + " ", "upper": txt(M.upper(M.want(lua_str(
                hashtext.key(p["upper"]))))), "fit": _want(M, p["fit"]), "unknown": UNKNOWN,
            "goals:long": _want(M, p["long"]),
            "goals:tpl": txt(M.fill(lua_str(hashtext.key(p["tpl"])), *map(lua_str, p["tpl_vals"])) or ""),
            "goals:unknown": UNKNOWN}
    on = _snap(M)
    bad = {n: on.get(n) for n in want if on.get(n) != want[n]}
    check(f"our words on {len(want) - 2} font strings, an unknown line English", not bad, list(bad.items())[:3])
    check("font strings found: at load and in the window made later (CreateFontString hook)",
          M.hooked() >= len(want) and on.get("goals:long") == want["goals:long"], (M.hooked(), len(want)))
    good, badf, wrong = M.fonts()
    check(f"fonts: {good} Ukrainian texts in our font, none without, English ones keep Mastercraft's",
          good == len(want) - 2 and badf == 0 and wrong == 0 and M.fontCount() == good,
          (good, badf, wrong, M.fontCount()))
    path, size, cyr, _, mc_size = M.font("fit")
    check("button label shrinks to fit (3/4 of its size at least)", cyr and 9 <= size < mc_size, (size, mc_size))
    facts["words"], facts["fonts"] = int(M.count()), int(M.fontCount())
    # Tooltip: a line from Mastercraft's code, a double line, and the same line from other code.
    left, _, cyr = M.tip(lua_str(p["tip"]))
    check("tooltip line from Mastercraft: ours, in our font", txt(left or "") == _want(M, p["tip"]) and cyr,
          txt(left or ""))
    left, right, _ = M.tip(lua_str(p["tip2"]), lua_str(p["tip3"]))
    check("tooltip double line from Mastercraft: both sides ours",
          (txt(left or ""), txt(right or "")) == (_want(M, p["tip2"]), _want(M, p["tip3"])), txt(left or ""))
    check("the same tooltip line from other code stays as it is", txt(M.tipOther(lua_str(p["tip"]))) == "", "")
    boxes = M.refill(lua_str(p["tip"]))
    check("item tooltip filled again: UALL Forever's Ukrainian on every line draws (lesson 18)", not boxes, boxes)
    # Chat.
    pre = "|cff4da6ffMastercraft|r  "
    got = txt(M.print(lua_str(p["chat"])))
    check("chat line with Mastercraft's name: ours, the name kept", got == pre + _want(M, p["chat"]), got)
    got = txt(M.print(lua_str(UNKNOWN)))
    check("chat line we have no Ukrainian for stays English", got == pre + UNKNOWN, got)
    got = txt(M.say(lua_str(p["chat"])))
    check("chat line without Mastercraft's name stays as it is", got == p["chat"], got)
    # The hold key keeps our font (owner, 2026-11-27): the English in ours, each record kept, no boxes.
    M.key(True)
    n, names = _diff(_snap(M), english)
    boxes = session.cyr_boxes(c)
    check("hold key down: Mastercraft's English in our font, each record kept, no boxes",
          n == 0 and M.fontCount() == 0 and M.fontKept() == good and not boxes, (n, names, M.fontKept(), boxes[:3]))
    M.key(False)
    n, names = _diff(_snap(M), on)
    check("hold key up: our words and font again", n == 0 and M.fontCount() == good, (n, names))
    # Off and on.
    M.uadd("mastercraft off")
    n, names = _diff(_snap(M), english)
    path, size, _, mc_path, mc_size = M.font("fit")
    check("/uadd mastercraft off: Mastercraft's English, its own font and size",
          n == 0 and M.fontKept() == 0 and txt(path) == txt(mc_path) and size == mc_size, (n, names, size))
    M.uadd("mastercraft on")
    n, names = _diff(_snap(M), on)
    check("/uadd mastercraft on: our words and fonts again", n == 0 and M.fontCount() == good,
          (n, names, M.fontCount()))
    # Off while held: its own font at once, and still after the release.
    M.key(True)
    M.uadd("mastercraft off")
    n, names = _diff(_snap(M), english)
    path, size, _, mc_path, mc_size = M.font("fit")
    check("/uadd mastercraft off while held: Mastercraft's English, its own font and size",
          n == 0 and M.fontKept() == 0 and txt(path) == txt(mc_path) and size == mc_size, (n, names, size))
    M.key(False)
    n, names = _diff(_snap(M), english)
    check("off while held, let go: still its English in its own font", n == 0 and M.fontKept() == 0, (n, names))
    M.uadd("mastercraft on")
    n, names = _diff(_snap(M), on)
    check("/uadd mastercraft on after off while held: our words and fonts again",
          n == 0 and M.fontCount() == good, (n, names, M.fontCount()))
    M.uadd("mastercraft")
    check("status: on, with counts", "увімкнено: Mastercraft українською" in txt(M.lastChat(4)), txt(M.lastChat(2)))
    # No half-translated line.
    M.names(lua_str(halves_mods.NAME), lua_str("Квікс"))
    halves_mods.mc(check, M, src, temps)
    _errors(c, check, "game A")


def game_c(F, check, p):
    c, M = F._game([F._stand_in(), F._addon("UADD"), F._addon(F.MODULE)], "ruRU", p)
    M.uadd("mastercraft")
    snap = F._snap(M)
    check("ruRU client: module off, says why, Mastercraft's texts as they are",
          not M.on() and "клієнт не англійський" in txt(M.lastChat(4)) and snap.get("label") == p["label"],
          txt(M.lastChat(2)))
    F._errors(c, check, "game C (ruRU)")
