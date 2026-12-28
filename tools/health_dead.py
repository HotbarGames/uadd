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
import hashlib
import os
import re
import subprocess

from health_report import _dict, _text, installed_version

# Keys a module keeps in its settings as plain settings, not a sign (each with what it is).
SETTINGS = {
    "enabled": "the module is on or off (/uadd <key> on|off)",
    "choice": "the language picked in the addon's own picker (uk / other)",
    "cache": "game names kept from the sources for the next login",
    "codes": "the addon's language codes, kept for its picker before its window is made (Mastercraft)",
    "collectedOnce": "the name cache was filled once (Questie)",
    "titlesBack": "the waypoint titles UADD 1.6.3 had saved in our words were turned back to TomTom's once (TomTom)",
    "showEnglish": "Wuber's own language switch, in Wuber's settings, not ours: the player picked English there",
}
# Keys a module saves when it refused or gave up: what it means for the player.
SIGNS = {
    "fontNote": "its font check took the font for one the player picked and keeps English: "
                "its texts on that font draw no Ukrainian (kept only while it refuses: said in chat when it starts)",
}
ERR_AT = re.compile(r"(UADD[\w]*/[\w/]+\.lua:\d+)")
NAMED = re.compile(r"\b(?:local|field|global|method|upvalue) '([A-Za-z_]\w*)'")   # the name a Lua error names
NEAR = 15            # lines each side of the failing line where the name still counts (a line moved, not fixed)
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WHY = {"помилка під час запуску": "an error while it set up"}
N_ERRORS = re.compile(r"^(\d+) помилок$")


def installed():
    """The installed UADD's version, from the live game folder (lesson 68), or None."""
    try:
        import addons_path
        return installed_version(os.environ.get("UADD_ADDONS_DIR") or addons_path.live_dir())
    except Exception:       # noqa: BLE001 - no game folder here: the saved file's own version is used
        return None


def game_dir():
    """The live game AddOns folder (where install.bat puts UADD), or None."""
    try:
        import addons_path
        d = os.environ.get("UADD_ADDONS_DIR") or addons_path.live_dir()
        return d if os.path.isdir(d) else None
    except Exception:       # noqa: BLE001
        return None


def _git(*args):
    """git's output in this repo, or "" (no git here)."""
    try:
        r = subprocess.run(["git", *args], cwd=REPO, capture_output=True, timeout=30)
        return r.stdout.decode("utf-8", "replace") if r.returncode == 0 else ""
    except (OSError, subprocess.SubprocessError):
        return ""


def _code(line):
    """A Lua line without its comment (a `--` outside a quoted string)."""
    q, i = None, 0
    while i < len(line):
        c = line[i]
        if q:
            if c == "\\":
                i += 1
            elif c == q:
                q = None
        elif c in "\"'":
            q = c
        elif line.startswith("--", i):
            return line[:i]
        i += 1
    return line


def fixed_since(err, game, at=None):
    """Why the error `err` ("UADD_X/f.lua:N: ...", at `at` UTC seconds) cannot come from the UADD now in the game
    folder `game`, or None (it can, or nothing tells). Triage of 2026-12-21: Mastercraft's TipTitle.lua:30 error,
    fixed by c01d1a5 and installed, still shouted DEAD as the version (1.6.2) had not moved. Two signs:
      * a commit after the error changed the failing file, and the game copy is that commit's file or a later one;
      * no line within NEAR of the failing line N of the game copy holds the name the error names (local 'r'), comments
        left out (a line that only moved, as a later commit added lines above it, still holds it nearby: loud), or the
        file is gone from an installed module folder (an error from code that is not there any more).
    An error that repeats after the fix comes from the installed file: its line holds the name, and no commit is newer
    than it, so it stays loud. An error that names no name stays loud unless a commit tells."""
    m = ERR_AT.search(err or "")
    if not game or not m:
        return None
    path, n = m.group(1).rsplit(":", 1)
    if not os.path.isdir(os.path.join(game, path.split("/")[0])):
        return None
    try:
        with open(os.path.join(game, *path.split("/")), "rb") as f:
            data = f.read()
    except FileNotFoundError:
        return "%s is gone from the game copy" % path
    except OSError:
        return None
    if at:
        blob = hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()
        for line in _git("log", "--format=%H %ct", "--", path).splitlines():
            h, _, ct = line.partition(" ")
            if not ct.isdigit() or int(ct) <= at:
                break                          # newest first: the rest are older than the error
            if _git("rev-parse", "%s:%s" % (h, path)).strip() == blob:
                return "%s changed by %s after the error, and the game has it" % (path, h[:7])
    name = NAMED.search(err)
    if not name:
        return None
    lines, n = data.decode("utf-8", "replace").splitlines(), int(n)
    named = re.compile(r"(?<!\w)%s(?!\w)" % re.escape(name.group(1)))
    # Review of 16e1b18: a later commit that adds or drops lines above moves the failing line, so line N alone cannot
    # tell a fix from a move. The name anywhere within NEAR lines of N (comments left out): it may still throw, loud.
    if any(named.search(_code(s)) for s in lines[max(0, n - 1 - NEAR):n + NEAR]):
        return None
    if n > len(lines):
        return "the game copy's %s has no line %s now, and no '%s' near it" % (path, n, name.group(1))
    return "line %s of the game copy's %s no longer holds '%s', nor any line within %d of it: changed and installed " \
           "since" % (n, path, name.group(1), NEAR)


def _why(why):
    why = _text(why, 60) or "?"
    m = N_ERRORS.match(why)
    return ("after %s errors in one session" % m.group(1)) if m else WHY.get(why, why)


def signs(saved_dbs, current=None, game=None):
    """(loud, quiet): lists of (module key, line). loud: dead or off in this build; quiet: an old kill switch, or one
    whose error the UADD in `game` (the AddOns folder) can no longer throw (fixed_since)."""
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
            err = _text(off.get("err"), 300) or _text(rec.get("sample"), 300) or ""
            m = ERR_AT.search(err)
            line = "OFF since %s, %s (%s in all)%s: its texts are English for the rest of each such session" % (
                _text(off.get("when"), 20) or "?", _why(off.get("why")), errs.get(key, "?"),
                ", at " + m.group(1) if m else "")
            v = _text(rec.get("version"), 30)
            sm = ERR_AT.search(_text(rec.get("sample"), 300) or "")
            at = rec.get("at") if isinstance(rec.get("at"), (int, float)) and m and sm and sm.group(1) == m.group(1) \
                else None                      # the last error's time, when it is the same file's error
            gone = fixed_since(err, game, at) if now and v == now else None
            if gone:
                quiet.append((str(key), "fixed since the error (%s): %s" % (gone, line)))
            elif now and v == now:
                loud.append((str(key), line + " (UADD %s, installed)" % v))
            else:
                quiet.append((str(key), "old kill switch, last error in UADD %s, installed %s: %s"
                              % (v or "? (no record)", now or "?", line)))
    return sorted(set(loud)), sorted(set(quiet))


def report(saved_dbs, current=None, quiet_too=True, game=None, stale_too=False):
    """Prints the block; returns the number of loud lines (a dead or off module in this build). game: the AddOns
    folder whose UADD may have fixed an error since (game_dir()); stale_too: its fixed lines even when quiet_too is
    off (triage: a fixed kill switch is said once, quietly, never counted)."""
    loud, quiet = signs(saved_dbs, current, game)
    if loud:
        print("!!! DEAD OR OFF MODULES (%d): these draw no Ukrainian for the player. Fix these first:" % len(loud))
        for key, line in loud:
            print("  %-14s %s" % (key, line))
    if stale_too and not quiet_too:
        for key, line in quiet:
            if line.startswith("fixed since"):
                print("  (%s: %s)" % (key, line))
    if quiet_too:
        for key, line in quiet:
            print("  (%s: %s)" % (key, line))
    return len(loud)
