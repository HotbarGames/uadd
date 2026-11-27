"""Step 16 of flow_wp.py: the hold key and Waypoint UI's own font objects (the owner, 2026-11-27, docs/LESSONS5.md
"Lesson 32 again, the hold key keeps our font"). Held: the English in UADD's Cyrillic file, its record kept, also when
the module's own give-back (Fonts.Off, not inside U.FontsForced) runs while held. Released: ours in ours. Off, and off
while held: the object's own file (the game font's) back, no record. Mutants holdback and holdrecord (flow_wp.lua
CUTS) each cut one part of UADD_WaypointUI/Fonts.lua and want this step to fail."""
from flow_wp_steps import put, t
from loader import lua_str, txt

STEP = "16 hold key and fonts"


def hold(check, M, p):
    game = txt(M.gamePath()).lower()

    def own(): return (txt(M.font(lua_str("footer"))[0]) or "").lower() == game  # noqa: E704

    def st(): return t(M, "dist"), M.cyr(lua_str("footer")), M.rec(lua_str("footer"))  # noqa: E704
    put(M, "dist", "21 yds")
    on = st()
    M.key(True)
    held = st()
    M.fontsBack()
    kept = st()
    M.key(False)
    rel = st()
    M.uadd(lua_str("waypointui off"))
    off = st() + (own(),)
    M.uadd(lua_str("waypointui on"))
    again = st()
    M.key(True)
    M.uadd(lua_str("waypointui off"))
    offheld = st() + (own(),)
    M.key(False)
    M.uadd(lua_str("waypointui on"))
    uk, en = ("21 ярд", True, True), ("21 yds", True, True)
    ok_held = on == uk and held == en and kept == en and rel == uk
    check(f"{STEP}: held, the English in our Cyrillic file, its record kept (also through its own give-back); "
          "released, ours", ok_held, (on, held, kept, rel))
    gone = ("21 yds", False, False, True)
    ok_off = off == gone and again == uk and offheld == gone
    check(f"{STEP}: off, and off while held: its own file back, no record; on again ours", ok_off,
          (off, again, offheld))
    return ok_held and ok_off
