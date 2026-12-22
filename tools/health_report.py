"""The game-health part of tools/missed.py: what UADD's guard (UADD/Guard.lua, UADD/BoxGuard.lua) had to repair in
the game, and the font facts the in-client probe recorded (UADD_DB.health.probe, UADD/Probe.lua).
  * UADD_DB.health.guard: {kind: count}, counted over all sessions; health.guardLast: {kind: {at, version,
    sample}}: when the kind last happened (time()), in which UADD version, and one sample (a frame and its text).
  * A guard repair means UADD broke the game for a moment (boxes, a dead key): it is printed first and loudly,
    to fix before any missed text. A kind whose last repair was in an older UADD than the one installed now
    may be fixed already: it is printed quietly and is not counted.
  * The counts never go back to 0. A UADD that keeps guardLast (UADD/Guard.lua since 2026-11-26) writes a record
    with each repair, so when the installed one does, a count with no record was made by an older UADD: it is
    quiet too (2026-11-27: 209 tooltip repairs from 2026-11-20..23, lesson 18 again, shouted after the fix).
  * UADD_DB.health.selftest: the newest /uadd selftest run (UADD/SelfTest.lua), per module (selftest()).
  * The boxed characters (printed first), module errors and the box detector's looks: tools/health_boxes.py.
  * --audit [module] [UADD.lua ...]: each module's newest /uadd audit run (UADD/SelfTestAudit.lua, health.audits):
    tools/health_audit.py.
Standard library only."""
import math
import os
import re
import time

KINDS = {
    "tip": "a tooltip line would show boxes: its font was fixed",
    "line": "a text showed boxes: its font was fixed",
    "tipfail": "a tooltip line may show boxes: no Cyrillic font took",
    "linefail": "a text may show boxes: no Cyrillic font took",
    "box": "a text drew boxes (its width): our font again or the file by hand fixed it",
    "boxfail": "a text drew boxes and nothing fixed it: its English is back for the session",
    "font": "UADD code changed a shared game font: put back",
    "focus": "a hidden edit box held the keyboard: freed",
}
SAMPLE = 120          # characters of a sample shown
VERSION = re.compile(r"^\s*##\s*Version:\s*(\S+)", re.M)


def _num(v):
    if isinstance(v, bool) or not isinstance(v, (int, float)) or not math.isfinite(v) or v < 0:
        return 0
    return int(v)


def _text(v, cap):
    if not isinstance(v, str):
        return None
    v = re.sub(r"[\x00-\x1f\x7f]+", " ", v).strip()
    return v[:cap] or None


def _last(rec):
    """One guardLast record, made safe: {at, version, sample}, or None when it holds nothing usable."""
    if not isinstance(rec, dict):
        return None
    out = {"at": _num(rec.get("at")) or None, "version": _text(rec.get("version"), 30),
           "sample": _text(rec.get("sample"), SAMPLE)}
    return out if any(out.values()) else None


def collect(saved_dbs):
    """saved_dbs: parsed files ({global: value}). Returns (guard {kind: count}, [probe dicts], last {kind: record}):
    the counts added up over the files, and per kind the newest guardLast record."""
    guard, probes, last = {}, [], {}
    for saved in saved_dbs:
        db = saved.get("UADD_DB") if isinstance(saved, dict) else None
        health = db.get("health") if isinstance(db, dict) else None
        if not isinstance(health, dict):
            continue
        g = health.get("guard")
        for kind, n in (g.items() if isinstance(g, dict) else ()):
            if _num(n):
                guard[str(kind)] = guard.get(str(kind), 0) + _num(n)
        gl = health.get("guardLast")
        for kind, rec in (gl.items() if isinstance(gl, dict) else ()):
            rec, old = _last(rec), last.get(str(kind))
            if rec and (old is None or (rec["at"] or 0) >= (old["at"] or 0)):
                last[str(kind)] = rec
        if isinstance(health.get("probe"), dict):
            probes.append(health["probe"])
    return guard, probes, last


def installed_version(addons_dir):
    """The UADD version installed in an AddOns folder (its UADD.toc), or None."""
    try:
        with open(os.path.join(addons_dir, "UADD", "UADD.toc"), encoding="utf-8-sig", errors="replace") as f:
            m = VERSION.search(f.read())
    except (OSError, TypeError):
        return None
    return m.group(1) if m else None


def installed_dates(addons_dir, file="Guard.lua", word="guardLast"):
    """True when the UADD installed in an AddOns folder writes a dated record (guardLast; Safe.lua: errorsLast)."""
    try:
        with open(os.path.join(addons_dir, "UADD", file), encoding="utf-8", errors="replace") as f:
            return word in f.read()
    except (OSError, TypeError):
        return False


def game_health(parsed):
    """Print the full report (boxed characters first, errors, guard, box looks, selftest) for parsed saved files;
    return the problem count."""
    import addons_path      # UADD's own install, not a translated addon (lesson 68): never the pin (no UADD)
    a = os.environ.get("UADD_ADDONS_DIR") or addons_path.live_dir()
    import health_boxes     # the boxed characters, the errors, the box detector's looks (kept there for size)
    current = installed_version(a)
    n = health_boxes.box_chars(parsed)
    errs = health_boxes.collect_errors(parsed)
    n += health_boxes.errors_report(*errs, current=current, dated=installed_dates(a, "Safe.lua", "errorsLast"))
    n += report(*collect(parsed), current=current, dated=installed_dates(a))
    health_boxes.box_look(parsed, installed=installed_dates(a, "BoxChars.lua", "boxlook"))
    health_boxes.char_fixes(parsed)     # quiet: each was fixed in the game, not a problem
    import health_watch     # the passive watch's notes (UADD/Watch.lua, only while /uadd missed on)
    n += health_watch.watch(parsed, current=current) + health_watch.keyjudge(parsed)
    import health_lost      # why a text we had words for ended English (UADD/Lost.lua, only while /uadd missed on)
    n += health_lost.lost(parsed, current=current)
    return n + selftest(parsed)


def _split(counts, last, current, dated):
    """(now, old, undated): counts last seen in the installed UADD (or with no version), in another one, and counts
    with no record while the installed UADD writes one (made by an older UADD)."""
    now, old, undated = {}, {}, {}
    for kind, n in counts.items():
        v = (last.get(kind) or {}).get("version")
        if dated and kind not in last:
            undated[kind] = n
        else:
            (old if current and v and v != current else now)[kind] = n
    return now, old, undated


def _when(rec):
    bits = []
    if rec.get("at"):
        bits.append(time.strftime("%Y-%m-%d %H:%M UTC", time.gmtime(rec["at"])))
    if rec.get("version"):
        bits.append("UADD " + rec["version"])
    if rec.get("sample"):
        bits.append("sample: " + rec["sample"])
    return ", ".join(bits)


def report(guard, probes, last=None, current=None, dated=False):
    """Prints the guard's repairs (loud) and the probe's facts. `current`: the UADD version installed now; a kind
    last seen in another version is printed quietly. `dated`: the installed UADD writes guardLast
    (installed_dates), so a kind with no record is from an older UADD: quiet. Returns the number of repairs that
    may still happen."""
    last = last or {}
    now, old, undated = _split(guard, last, current, dated)
    total = sum(now.values())
    if total:
        print("!!! GAME HEALTH: UADD's guard had to repair the game %d times. Fix this first:" % total)
        for kind, n in sorted(now.items(), key=lambda kv: -kv[1]):
            print("  guard %s = %d: %s" % (kind, n, KINDS.get(kind, "a kind this tool does not know")))
            if last.get(kind):
                print("    last: " + _when(last[kind]))
        print("  (UADD/Guard.lua and UADD/BoxGuard.lua name each kind; a 'fail' kind means the repair did not work.)")
    for kind, n in sorted(old.items(), key=lambda kv: -kv[1]):
        print("guard %s = %d, last in UADD %s (installed: %s): may be fixed; last: %s"
              % (kind, n, last[kind]["version"], current, _when(last[kind])))
    for kind, n in sorted(undated.items(), key=lambda kv: -kv[1]):
        print("guard %s = %d, all counted by an older UADD (no record of when; installed: %s): may be fixed"
              % (kind, n, current or "?"))
    for p in probes:
        facts = ", ".join("%s=%s" % (k, p[k]) for k in sorted(p) if k not in ("build", "at"))
        print("font probe (build %s): %s" % (p.get("build", "?"), facts or "no facts"))
    return total


# ── /uadd selftest (UADD/SelfTest.lua): UADD_DB.health.selftest, the newest run of all files ──────────────────────
ST_KINDS = (("boxes", "BOXES"), ("cut", "cut"), ("english", "English"))
ST_CHECKS = (("hold", "key"), ("offon", "off/on"))
ST_CAP = 10


def _list(v):
    """A saved Lua list: a Python list, or a dict keyed 1..n (how a parser may give it back)."""
    if isinstance(v, list):
        return v
    if isinstance(v, dict):
        return [v[k] for k in sorted(k for k in v if isinstance(k, int))]
    return []


def _dict(v):
    return v if isinstance(v, dict) else {}


def selftest(saved_dbs):
    """Prints the newest /uadd selftest run: per module its counts and samples, loudly when it found problems.
    Returns the number of problems (boxes, cut, English, a failed key or off/on check, an error; one more for a run
    that stopped or did not finish, and one for the run's own error)."""
    recs = [h["selftest"] for h in (_dict(_dict(s).get("UADD_DB")).get("health") for s in saved_dbs)
            if isinstance(h, dict) and isinstance(h.get("selftest"), dict)]
    if not recs:
        return 0
    rec = max(recs, key=lambda r: _num(r.get("at")))
    mods, problems, out, skipped = _dict(rec.get("modules")), 0, [], {}
    for key in sorted(mods, key=str):
        m = _dict(mods[key])
        if m.get("skip"):
            skipped.setdefault(_text(m.get("skip"), 30) or "?", []).append(str(key))
            continue
        counts = _dict(m.get("counts"))
        n = {k: _num(counts.get(k)) for k in ("boxes", "cut", "english", "errors")}
        res = {k: _text(_dict(m.get(k)).get("result"), 10) or "-" for k, _ in ST_CHECKS}
        err = _text(m.get("err"), 300)
        bad = sum(n.values()) + sum(r == "fail" for r in res.values()) + (1 if err else 0)
        problems += bad
        sweep = m.get("how") == "sweep"             # no recipe: what it showed (UADD/SelfTestSweep.lua)
        other = _num(_dict(m.get("offon")).get("other"))
        out.append("  %s%s%s: %d texts, %s; boxes %d, cut %d, English %d, errors %d, key %s, off/on %s%s"
                   % ("!!! " if bad else "", key, " (swept)" if sweep else "", _num(m.get("checked")),
                      ("%d windows shown" % _num(m.get("roots"))) if sweep else ("%d pages" % _num(m.get("pages"))),
                      n["boxes"], n["cut"], n["english"], n["errors"], res["hold"], res["offon"],
                      (" (%d another's)" % other) if other else ""))
        for kind, word in ST_KINDS:
            out += ["    %s: %s" % (word, s) for s in map(lambda v: _text(v, SAMPLE), _list(m.get(kind))[:ST_CAP]) if s]
        for kind, word in ST_CHECKS:
            lines = _list(_dict(m.get(kind)).get("lines"))[:ST_CAP]
            out += ["    %s: %s" % (word, s) for s in map(lambda v: _text(v, SAMPLE), lines) if s]
        if err:
            out.append("    error: " + err)
    state = "done" if rec.get("done") is True else "stopped: " + (_text(rec.get("stopped"), 30) or "not finished")
    if rec.get("done") is not True:                     # a run that stopped (a fight) or never finished checked less
        problems += 1
    if _text(rec.get("err"), 300):
        state += "; error: " + _text(rec.get("err"), 300)
        problems += 1
    when = _when({"at": _num(rec.get("at")) or None, "version": _text(rec.get("version"), 30)})
    print("%sselftest (%s, client %s): %s, %d problems"
          % ("!!! " if problems else "", when or "no date", _text(rec.get("client"), 30) or "?", state, problems))
    for line in out:
        print(line)
    for why, keys in sorted(skipped.items()):
        print("  %s: %s" % (why, ", ".join(keys)))
    if any(_num(_dict(_dict(m).get("counts")).get("boxes")) for m in mods.values()):
        print("  BOXES stop the release: each case goes into docs/OPEN-BOXES.md now.")
    return problems


def main(argv):
    """python3 tools/health_report.py --audit [module] [UADD.lua ...]: each module's newest /uadd audit run
    (tools/health_audit.py)."""
    import health_audit
    return health_audit.main(argv)


if __name__ == "__main__":
    import sys
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    sys.exit(main(sys.argv[1:]))
