"""The passive watch's notes (UADD/Watch.lua), for the game-health report (tools/health_report.py game_health, run by
tools/missed.py with «перевірив»).

Saved format, UADD_DB.health.watch (written only while "/uadd missed on"):
  { v = UADD version (a new version starts the record again), since, last = "YYYY-MM-DD HH:MM",
    looks = texts judged, n = entries kept, more = entries past the cap (60),
    list = { ["kind|module|path"] = { kind, mod, path, font, size, text, en, n, at, maybe } } }
  kind: box (a letter its font draws as a box), english (shown English the module has words for), cut (Ukrainian cut
  where its English is not), half (a lower-case English word inside a Ukrainian text; maybe = true: a name or a
  typed note may hold one, so it only reports).
Prints plain lines; returns the problem count (box, english, cut of the installed version; not half, not an older
version's). "never looked" is told from "0 found" (lesson 63).
keyjudge(): UADD_DB.health.keyjudge, the original-text key judged on each real press (format: UADD/KeyJudge.lua's
header); its fails count as problems. Standard library only."""

ORDER = ("box", "english", "cut", "half")
WHAT = {"box": "boxes", "english": "English we have words for", "cut": "Ukrainian cut, its English not",
        "half": "an English word in Ukrainian (maybe)"}


def _watch(saved_dbs):
    for saved in saved_dbs:
        db = saved.get("UADD_DB") if isinstance(saved, dict) else None
        h = db.get("health") if isinstance(db, dict) else None
        w = h.get("watch") if isinstance(h, dict) else None
        if isinstance(w, dict):
            return w
    return None


def _n(v):
    return v if isinstance(v, (int, float)) and not isinstance(v, bool) else 0


def _s(v):
    return v if isinstance(v, str) else ""


def watch(saved_dbs, current=None):
    w = _watch(saved_dbs)
    if w is None:
        print("Watch: no record (it records only while /uadd missed on)")
        return 0
    entries = [e for e in (w.get("list") or {}).values() if isinstance(e, dict)] \
        if isinstance(w.get("list"), dict) else []
    old = bool(current and w.get("v") and w.get("v") != current)
    head = "Watch (UADD %s%s, %s to %s): %d texts judged, %d notes" % (
        _s(w.get("v")) or "?", ", older than the installed %s: may be fixed" % current if old else "",
        _s(w.get("since")) or "?", _s(w.get("last")) or "-", _n(w.get("looks")), len(entries))
    print(head)
    if _n(w.get("looks")) == 0:
        print("  never looked: no module window was shown while recording")
    rank = {k: i for i, k in enumerate(ORDER)}
    entries.sort(key=lambda e: (rank.get(_s(e.get("kind")), 9), _s(e.get("mod")), _s(e.get("path"))))
    problems = 0
    for e in entries:
        kind = _s(e.get("kind")) or "?"
        line = "  %-7s %s  %s  x%d  «%s»" % (kind, _s(e.get("mod")) or "?", _s(e.get("path")) or "?",
                                              _n(e.get("n")) or 1, _s(e.get("text")))
        if e.get("en"):
            line += "  EN «%s»" % _s(e.get("en"))
        if e.get("font"):
            line += "  (%s %s)" % (_s(e.get("font")).replace("\\", "/").rsplit("/", 1)[-1], _n(e.get("size")) or "?")
        if e.get("maybe"):
            line += "  maybe"
        print(line)
        if not old and not e.get("maybe") and kind in ("box", "english", "cut"):
            problems += 1
    if _n(w.get("more")):
        print("  %d more not kept (the cap)" % _n(w.get("more")))
    return problems


def _health(saved_dbs, name):
    for saved in saved_dbs:
        db = saved.get("UADD_DB") if isinstance(saved, dict) else None
        h = db.get("health") if isinstance(db, dict) else None
        r = h.get(name) if isinstance(h, dict) else None
        if isinstance(r, dict):
            return r
    return None


KJ_WHAT = {"held-uk": "held, stayed Ukrainian", "held-font": "held, English not in UADD's font",
           "back-en": "let go, stayed English", "back-font": "let go, Ukrainian not in UADD's font",
           "page": "a page or tab shown differently after the release"}


def keyjudge(saved_dbs):
    """UADD_DB.health.keyjudge (UADD/KeyJudge.lua's header has the format): the original-text key judged on each real
    press while /uadd missed on. Prints plain lines; returns the fail count (each kind and path once)."""
    r = _health(saved_dbs, "keyjudge")
    if r is None:
        print("Key judge: no record (it records only while /uadd missed on)")
        return 0
    fails = [f for f in (r.get("fails") or []) if isinstance(f, dict)] if isinstance(r.get("fails"), (list, dict)) \
        else []
    if isinstance(r.get("fails"), dict):
        fails = [f for f in r["fails"].values() if isinstance(f, dict)]
    print("Key judge: %d presses, %d texts of ours before, %d held, %d back; %d short, %d stopped; %d fails" % (
        _n(r.get("presses")), _n(r.get("looked")), _n(r.get("held")), _n(r.get("back")), _n(r.get("short")),
        _n(r.get("stopped")), len(fails)))
    if _n(r.get("presses")) and not _n(r.get("looked")):
        print("  nothing of ours was shown at any press")
    for f in sorted(fails, key=lambda f: (_s(f.get("kind")), _s(f.get("path")))):
        kind = _s(f.get("kind")) or "?"
        line = "  %-9s %s  x%d  «%s»  %s" % (kind, _s(f.get("path")) or "?", _n(f.get("n")) or 1, _s(f.get("text")),
                                             KJ_WHAT.get(kind, ""))
        if f.get("font") or f.get("obj"):
            line += "  (%s %s)" % (_s(f.get("font")).replace("\\", "/").rsplit("/", 1)[-1], _s(f.get("obj")))
        print(line)
    if _n(r.get("dropped")):
        print("  %d more fails not kept (the cap)" % _n(r.get("dropped")))
    return len(fails)
