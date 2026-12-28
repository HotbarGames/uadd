"""Why a text we had Ukrainian for ended English on screen (UADD/Lost.lua, docs/LESSONS16.md lesson 108), for the
game-health report (tools/health_report.py game_health, run by tools/missed.py with «перевірив»).

Saved format, UADD_DB.health.lost (written only while "/uadd missed on"):
  { v = UADD version (a new version starts the record again), since, last, n = rows kept, more = rows past the cap,
    fonts = "<UADD_CyrFont made>/<button copies made>" (each capped at 64),
    list = { ["why|mod|len:hash"] = { why, mod, en, path, n, at, l, px = "<ours>/<room>/<English>" px, "?" unknown } } }
Prints plain lines, the reasons the player can see fixed first; returns the problem count (rows of the installed
version; "route", "later" and "zz" rows only report: a game name no source has stays English by rule, lesson 9, and a
"not now" is asked again). Standard library only.
"""

ORDER = ("cap", "font", "button", "box", "back", "width", "nobuff", "other", "odd", "tries",
         "zz", "later", "route")
WHAT = {"cap": "UADD's 64 font objects used up", "font": "a Cyrillic font did not take",
        "button": "a protected button, or a state that kept its font", "box": "the box guard gave it up",
        "back": "the addon's SetText kept its English", "width": "ours did not fit its room",
        "nobuff": "its card shows no buff", "other": "the title is not its card's buff",
        "odd": "the title is no bare game name", "tries": "the name's source said not now to the last try",
        "zz": "its snooze button was not set in time", "later": "the name's source said not now",
        "route": "no source has the name"}
CAP = 64
REPORT = ("route", "later", "zz")   # report only: no source has the name (lesson 9), or it was asked again later


def _n(v):
    return v if isinstance(v, (int, float)) and not isinstance(v, bool) else 0


def _s(v):
    return v if isinstance(v, str) else ""


def _record(saved_dbs):
    for saved in saved_dbs:
        db = saved.get("UADD_DB") if isinstance(saved, dict) else None
        h = db.get("health") if isinstance(db, dict) else None
        r = h.get("lost") if isinstance(h, dict) else None
        if isinstance(r, dict):
            return r
    return None


def lost(saved_dbs, current=None):
    r = _record(saved_dbs)
    if r is None:
        print("Lost: no record (it records only while /uadd missed on, when ours ended English)")
        return 0
    rows = [e for e in r["list"].values() if isinstance(e, dict)] if isinstance(r.get("list"), dict) else []
    old = bool(current and r.get("v") and r.get("v") != current)
    fonts = _s(r.get("fonts"))
    print("Lost (UADD %s%s, %s to %s): %d texts we had words for ended English; font objects %s of %d" % (
        _s(r.get("v")) or "?", ", older than the installed %s: may be fixed" % current if old else "",
        _s(r.get("since")) or "?", _s(r.get("last")) or "-", len(rows), fonts or "?", CAP))
    if any(p.isdigit() and int(p) >= CAP for p in fonts.split("/")):
        print("  FONT CAP REACHED: later labels stay English (UADD/Font.lua, UADD/ButtonFont.lua)")
    rank = {k: i for i, k in enumerate(ORDER)}
    rows.sort(key=lambda e: (rank.get(_s(e.get("why")), 9), _s(e.get("mod")), _s(e.get("en"))))
    problems = 0
    for e in rows:
        why = _s(e.get("why")) or "?"
        line = "  %-6s %s  x%d  «%s»  %s" % (why, _s(e.get("mod")) or "?", _n(e.get("n")) or 1, _s(e.get("en")),
                                           WHAT.get(why, ""))
        if e.get("path"):
            line += "  (%s)" % _s(e.get("path"))
        if _s(e.get("px")):                         # a fit's numbers (lesson 5 again): ours / room / English, px
            line += "  ours/room/en %s px" % _s(e.get("px"))
        print(line)
        if not old and why not in REPORT:
            problems += 1
    if _n(r.get("more")):
        print("  %d more not kept (the cap)" % _n(r.get("more")))
    return problems
