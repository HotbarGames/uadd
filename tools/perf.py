"""UADD's CPU record from normal play (UADD/Perf.lua, UADD_DB.perf): per saved session, all addons' average and
peak, UADD's sum and its share (also without the testers-only name net), each UADD folder, the top addons, and UADD's call counts as per-second rates.
The record is kept only for a session in which the tester switch "/uadd missed on" was on (owner, 2026-12-10); counts
are per second of that switch being on (cs), old records per second of the session (s).

python3 tools/perf.py [UADD.lua ...]   (no file: WTF/Account/*/SavedVariables/UADD.lua, as tools/missed.py;
                                        $UADD_WTF_DIR: another WTF folder)
Prints to stdout only. Exit 0: a session shown; 1: files read, no session in them; 2: no file read.
Standard library only.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from missed_read import find_files  # noqa: E402
from svread import parse  # noqa: E402

TOP = 15
COUNTS = [("tip", "tooltip lines (Lines.lua)"), ("fill", "tooltip fills (TipMissed.lua)"),
          ("chat", "chat lines (ChatHook)"), ("set", "walked texts set (Walk.lua OnSet)"),
          ("frame", "new frames (Widgets.lua RunFrame)"), ("font", "new font strings (Widgets.lua RunFont)"),
          ("bgTick", "BoxGuard ticks"), ("bgSweep", "BoxGuard sweeps"), ("bgCheck", "BoxGuard checks")]
SLOWEST = [("bgMs", "BoxGuard tick"), ("walkMs", "Walk pass")]
# Path families timed by UADD itself (Perf.lua U.PerfNote, from UADD 1.4.2): key -> its calls N, total T, slowest
# (key, label key.."Of"), most ms in one game frame F with its calls Fn. frameMs / fontMs: before 2026-12-13 one call
# per handler, labelled with its module (its own clock reads were most of its time); since, one call per new frame or
# text, all handlers timed together, labelled "all N handlers".
PATHS = [("holdMs", "original-text key switches (Original.lua; \"again\": TellAgain)"), ("cmdMs", "/uadd commands"),
         ("netMs", "NameNet steps"), ("frameMs", "new-frame handlers"), ("fontMs", "new-text handlers"),
         ("tipMs", "tooltip line hooks"), ("fanMs", "tooltip lines, whole fan (TipFan.lua: shared work + all modules)"),
         ("walkMs", "Walk passes"), ("bgMs", "BoxGuard ticks")]
HITCHES = [("h50", 50), ("h100", 100), ("h500", 500)]
METRICS = [("a", "avg"), ("r", "recent"), ("p", "peak"), ("e", "encounter")]


def num(v):
    """A finite number >= 0 from the saved data, else None."""
    if isinstance(v, bool) or not isinstance(v, (int, float)) or not math.isfinite(v) or v < 0:
        return None
    return v


def items(t):
    """The array part of a parsed Lua table (dict keyed 1, 2...), in order; holes skipped."""
    if not isinstance(t, dict):
        return []
    return [t[k] for k in sorted(k for k in t if isinstance(k, int)) if isinstance(t[k], dict)]


def ms(v):
    return "-" if v is None else "%.3f" % v


def pct(a, b):
    return "-" if a is None or not b else "%.1f%%" % (100.0 * a / b)


def row_line(r, width=34):
    name = r.get("n") if isinstance(r.get("n"), str) else "?"
    return "    %-*s " % (width, name) + " ".join("%s %8s" % (label, ms(num(r.get(k)))) for k, label in METRICS)


def total(rows, key):
    vals = [num(r.get(key)) for r in rows]
    vals = [v for v in vals if v is not None]
    return sum(vals) if vals else None


def table(s, key):
    return s.get(key) if isinstance(s.get(key), dict) else {}


def carried(now, base):
    """True when a peak equals the one read as UADD loaded: an earlier session's (WoW Forever's profiler keeps its
    peaks over a /reload, docs/LESSONS12.md lesson 86)."""
    p, p0 = num(now.get("p")), num(base.get("p"))
    return p is not None and p0 is not None and p > 0 and abs(p - p0) < 0.001


def path_lines(cnt):
    out = []
    for k, label in PATHS:
        n = num(cnt.get(k + "N"))
        if not n:
            continue
        who = cnt.get(k + "Of")
        out.append("    %s: %d calls, %s ms in all, slowest %s ms%s, most in one frame %s ms (%d calls)"
                   % (label, n, ms(num(cnt.get(k + "T"))), ms(num(cnt.get(k))),
                      " (%s)" % who if isinstance(who, str) else "", ms(num(cnt.get(k + "F"))),
                      num(cnt.get(k + "Fn")) or 0))
    return out


def hitch_line(name, row, base):
    """Frames over 50/100/500 ms (the client's counters, cumulative over a /reload: minus those at load)."""
    have = [(k, lim) for k, lim in HITCHES if num(row.get(k)) is not None]
    if not have:
        return []
    now = ", ".join("over %d ms %d" % (lim, num(row.get(k)) - (num(base.get(k)) or 0)) for k, lim in have)
    at = ", ".join("%d" % num(base.get(k)) for k, _ in have if num(base.get(k)) is not None)
    return ["    %s frames %s (this session%s)" % (name, now, "; at load " + at if at else "")]


def net_line(s, a, all_a, secs):
    """UADD's sum without the name net (UADD/NameNet.lua). The net runs only for testers ("/uadd missed on", the same
    switch as this record) and the profiler bills it to the UADD folder, so a player's UADD is the sum without it.
    Its steps' ms (netMsT) are spread over the session's frames: seconds * 1000 / the game's average frame ms."""
    net, frame = num(table(s, "cnt").get("netMsT")), num(table(s, "app").get("a"))
    if net is None or a is None or not frame or not secs:
        return []
    per = net * frame / (secs * 1000.0)
    rest = max(a - per, 0.0)
    return ["    UADD sum without the name net (tester only, billed to the UADD folder): avg %s = %s of all addons "
            "(the net %s ms a frame)" % (ms(rest), pct(rest, all_a), ms(per))]


def session_lines(s):
    out = []
    secs = num(s.get("s")) or 0
    d = s.get("d") if isinstance(s.get("d"), str) else "?"
    v = s.get("v") if isinstance(s.get("v"), str) else "?"
    out.append("  ended %s, %d min, UADD %s" % (d, round(secs / 60), v))      # d: date() at logout or /reload
    al = s.get("all") if isinstance(s.get("all"), dict) else {}
    app = s.get("app") if isinstance(s.get("app"), dict) else {}
    out.append("    all addons:  " + "  ".join("%s %s" % (label, ms(num(al.get(k)))) for k, label in METRICS))
    out.append("    application: " + "  ".join("%s %s" % (label, ms(num(app.get(k)))) for k, label in METRICS)
               + "  (all addons = %s of it, avg)" % pct(num(al.get("a")), num(app.get("a"))))
    uadd = items(s.get("uadd"))
    a, r, p = total(uadd, "a"), total(uadd, "r"), total(uadd, "p")
    out.append("    UADD sum (%d folders): avg %s = %s of all addons; recent %s = %s; peak sum %s (all-addon peak %s)"
               % (len(uadd), ms(a), pct(a, num(al.get("a"))), ms(r), pct(r, num(al.get("r"))), ms(p),
                  ms(num(al.get("p")))))
    out.extend(net_line(s, a, num(al.get("a")), secs))
    all0, uadd0 = table(s, "all0"), table(s, "uadd0")
    if carried(al, all0):
        out.append("    all-addon peak %s ms carried from before this session (a /reload keeps it)" % ms(num(al.get("p"))))
    out.extend(hitch_line("all addons:", al, all0))
    core_row = next((r for r in uadd if r.get("n") == "UADD"), {})
    out.extend(hitch_line("UADD folder:", core_row, uadd0))
    out.append("    UADD folders, by avg:")
    for row in sorted(uadd, key=lambda x: -(num(x.get("a")) or 0)):
        out.append(row_line(row))
    out.append("    top %d addons, by avg:" % TOP)
    for row in items(s.get("top"))[:TOP]:
        out.append(row_line(row))
    cnt = s.get("cnt") if isinstance(s.get("cnt"), dict) else {}
    csecs = num(s.get("cs"))          # seconds the recorder was on (from UADD 1.4.2); older records: the session
    csecs = secs if csecs is None else csecs
    rates = ["%s %.1f" % (label, (num(cnt.get(k)) or 0) / max(csecs, 1)) for k, label in COUNTS if num(cnt.get(k))]
    out.append("    per second: " + ("; ".join(rates) if rates else "no counts"))
    slow = []
    for k, label in SLOWEST:
        if num(cnt.get(k)) is not None:
            who = cnt.get(k + "Of")         # whose pass (Perf.lua U.Timed's `what`), from UADD 1.4.2
            slow.append("%s %s ms%s" % (label, ms(num(cnt.get(k))), " (%s)" % who if isinstance(who, str) else ""))
    if slow:
        out.append("    slowest: " + "; ".join(slow))
    out.extend(path_lines(cnt))
    up, us = num(cnt.get("memUp")), num(cnt.get("memS"))
    if up is not None and us:
        out.append("    Lua memory grew %.1f KB a minute (all addons, while recording)" % (up * 60.0 / us))
    p30 = num(cnt.get("peak30"))
    core = num(core_row.get("p"))
    if carried(core_row, uadd0):
        out.append("    UADD folder peak %s ms carried from before this session (a /reload keeps it): not this "
                   "session's; read the path timers above" % ms(core))
    elif p30 is not None:
        when = "" if core is None else (" = the session's: load or login work" if abs(core - p30) < 0.01
                                         else " (session %s: the peak came later, in play)" % ms(core))
        out.append("    UADD folder peak 30 s after login: %s ms%s" % (ms(p30), when))
    return out


def report(files):
    """(lines, sessions shown, files read)."""
    lines, shown, read = [], 0, 0
    for label, path in files:
        try:
            with open(path, "rb") as f:
                saved = parse(f.read())
        except Exception as e:      # noqa: BLE001 - any broken file: say so (never its path: the account is private)
            lines.append("%s: cannot read (%s)" % (label, type(e).__name__))
            continue
        read += 1
        db = saved.get("UADD_DB") if isinstance(saved, dict) else None
        sessions = items(db.get("perf")) if isinstance(db, dict) else []
        if not sessions:
            lines.append("%s: no CPU record yet. It is kept only with the tester switch on: turn on /uadd missed on "
                         "in the game, play a minute or more, then log out or /reload" % label)
            continue
        for i, s in enumerate(sessions, 1):
            lines.append("%s, session %d of %d:" % (label, i, len(sessions)))
            lines.extend(session_lines(s))
            shown += 1
    return lines, shown, read


def main(argv):
    files = find_files(argv)
    if not files:
        print("No UADD.lua found under WTF/Account/*/SavedVariables. Log out of the game first, "
              "or set UADD_WTF_DIR to the WTF folder.")
        return 2
    lines, shown, read = report(files)
    print("\n".join(lines))
    if not read:
        return 2
    return 0 if shown else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
