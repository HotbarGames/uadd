"""DEAD OR OFF MODULES: the block tools/missed.py prints first (and again last), from the saved UADD.lua alone.

Lesson 104 again (Waypoint UI, 2026-12-20): Waypoint UI drew no Ukrainian in the owner's game for about 4 weeks. Its font
check refused, saved a one-time note (UADD_DB.modules.waypointui.fontNote) and said so once in chat, never again; the
gather printed nothing about it. An experiment on the owner's saved file found two signs with no false alarm:
  * NOTE: a module's saved settings (UADD_DB.modules[key]) hold a key other than its usual settings (SETTINGS): a
    "refused, kept English" note. SIGNS says what each known one means for the player; an unknown key is still shown.
  * OFF: health.off[key] (UADD/Safe.lua, the kill switch: 5 errors, or an error while it set up) whose last error
    (health.errorsLast[key]) is in the installed UADD version: the module turns itself off in this build. An older
    one is a quiet line (the kill switch lasts one session; its record never goes away).
A third sign ("many English game names we have Ukrainian for, none Ukrainian") is left out: it also hit Dialogue UI,
What The Whisper and Syndicator, which were alive.
tools/test_health_dead.py fails when module code (UADD_*/) saves a key in its settings that is in neither SETTINGS nor
SIGNS, so a future module's silent refuse is always shown here.
Standard library only."""
import os
import re

from health_report import _dict, _text, installed_version

# Keys a module keeps in its settings as plain settings, not a sign (each with what it is).
SETTINGS = {
    "enabled": "the module is on or off (/uadd <key> on|off)",
    "choice": "the language picked in the addon's own picker (uk / other)",
    "cache": "game names kept from the sources for the next login",
    "codes": "the addon's language codes, kept for its picker before its window is made (Mastercraft)",
    "collectedOnce": "the name cache was filled once (Questie)",
}
# Keys a module saves when it refused or gave up: what it means for the player.
SIGNS = {
    "fontNote": "its font check took the font for one the player picked and keeps English: "
                "its texts on that font draw no Ukrainian (kept only while it refuses: said in chat when it starts)",
}
ERR_AT = re.compile(r"(UADD[\w]*/[\w/]+\.lua:\d+)")
WHY = {"помилка під час запуску": "an error while it set up"}
N_ERRORS = re.compile(r"^(\d+) помилок$")


def installed():
    """The installed UADD's version, from the live game folder (lesson 68), or None."""
    try:
        import addons_path
        return installed_version(os.environ.get("UADD_ADDONS_DIR") or addons_path.live_dir())
    except Exception:       # noqa: BLE001 - no game folder here: the saved file's own version is used
        return None


def _why(why):
    why = _text(why, 60) or "?"
    m = N_ERRORS.match(why)
    return ("after %s errors in one session" % m.group(1)) if m else WHY.get(why, why)


def signs(saved_dbs, current=None):
    """(loud, quiet): lists of (module key, line). loud: dead or off in this build; quiet: an old kill switch."""
    loud, quiet = [], []
    for saved in saved_dbs:
        db = _dict(_dict(saved).get("UADD_DB"))
        now = current or _text(db.get("version"), 30)
        for key, conf in sorted(_dict(db.get("modules")).items(), key=lambda kv: str(kv[0])):
            for k, v in sorted(_dict(conf).items(), key=lambda kv: str(kv[0])):
                if str(k) in SETTINGS:
                    continue
                said = SIGNS.get(str(k), "a key no check knows: read the module's code (a refuse note?), "
                                         "then add it to SIGNS or SETTINGS in tools/health_dead.py")
                loud.append((str(key), "NOTE %s = %s: %s" % (k, _text(str(v), 60), said)))
        h = _dict(db.get("health"))
        errs, last = _dict(h.get("errors")), _dict(h.get("errorsLast"))
        for key, off in sorted(_dict(h.get("off")).items(), key=lambda kv: str(kv[0])):
            off, rec = _dict(off), _dict(last.get(key))
            m = ERR_AT.search(_text(off.get("err"), 300) or _text(rec.get("sample"), 300) or "")
            line = "OFF since %s, %s (%s in all)%s: its texts are English for the rest of each such session" % (
                _text(off.get("when"), 20) or "?", _why(off.get("why")), errs.get(key, "?"),
                ", at " + m.group(1) if m else "")
            v = _text(rec.get("version"), 30)
            if now and v == now:
                loud.append((str(key), line + " (UADD %s, installed)" % v))
            else:
                quiet.append((str(key), "old kill switch, last error in UADD %s, installed %s: %s"
                              % (v or "? (no record)", now or "?", line)))
    return sorted(set(loud)), sorted(set(quiet))


def report(saved_dbs, current=None, quiet_too=True):
    """Prints the block; returns the number of loud lines (a dead or off module in this build)."""
    loud, quiet = signs(saved_dbs, current)
    if loud:
        print("!!! DEAD OR OFF MODULES (%d): these draw no Ukrainian for the player. Fix these first:" % len(loud))
        for key, line in loud:
            print("  %-14s %s" % (key, line))
    if quiet_too:
        for key, line in quiet:
            print("  (%s: %s)" % (key, line))
    return len(loud)
