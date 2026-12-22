"""Steps 20 and 21 of flow_wp.py (Waypoint UI 1.7.7), each on a running game (c, M = flow_wp._game).
20: PathLab's route step on the Navigation overlay (UADD_WaypointUI/Steps.lua): only PathLab's own step texts
are ours; another route addon's English in the same line and the destination's name above it stay as they are
(lesson 13); a step's stop name is a game name from ClassicUA / UALL Forever, else the whole step stays English
(lesson 9). 21: the settings prompt's answer buttons, the game's YES and NO globals (Words.lua Game).
The English is the installed Waypoint UI's (flow_wp_texts.picks, p["path"])."""
from loader import lua_str
from flow_wp_steps import w, t, put, cyr, latin

ZONE_EN, ZONE_UK = "Zorpwood Vale", "Зорпова долина"


def path(check, M, p):
    steps = p.get("path") or {}
    board, fly = steps.get("PATHLAB_BOARD_TRANSPORT"), steps.get("PATHLAB_FLY_TO")
    if not board or not fly:
        check("20 PathLab steps (skipped: not shipped yet)", True, "")
        return True
    M.zone(lua_str(ZONE_EN), lua_str(ZONE_UK))
    M.place(7001)                                       # installs the made-up UADD.UALL.Zone
    a = put(M, "step", board)
    b = put(M, "step", fly % ZONE_EN)
    c = put(M, "step", fly % "Fizzle Nowhere")
    other = put(M, "step", p["tab"])                    # another route addon's step, named like one of our words
    title = put(M, "title", board)                      # the destination's name (lesson 13)
    ok_a = a == w(M, board) and cyr(a)
    ok_b = cyr(b) and ZONE_UK in b and not latin(b)
    ok_c = c == fly % "Fizzle Nowhere"
    ok_o = other == p["tab"] and title == board
    check("20 PathLab step: its own step ours; a stop name from ClassicUA / UALL Forever", ok_a and ok_b, (a, b))
    check("20 PathLab step: a stop no source knows: whole English", ok_c, c)
    check("20 the step line with another addon's English, and the destination line: as they are", ok_o,
          (other, title))
    put(M, "step", board)
    M.key(True)
    held = t(M, "step")
    M.key(False)
    back = t(M, "step")
    M.uadd(lua_str("waypointui off"))
    off = t(M, "step")
    M.uadd(lua_str("waypointui on"))
    on = t(M, "step")
    ok_h = held == board and back == w(M, board) and off == board and on == w(M, board)
    check("20 PathLab step: hold key and off give its English, release and on ours", ok_h, (held, back, off, on))
    return ok_a and ok_b and ok_c and ok_o and ok_h


def answers(check, M):
    got = (put(M, "button", "Yes"), put(M, "button", "No"))
    ok = got == ("Так", "Ні")
    check("21 the settings prompt's answers (the game's YES / NO): the glossary's words", ok, got)
    return ok
