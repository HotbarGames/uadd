"""The /uadd audit part of the health report (tools/health_report.py --audit), kept here for size: each module's newest
audit run (UADD/SelfTestAudit.lua; UADD_DB.health.audits keeps one per module), the English left with its frame path
(the module's STAY words dropped), the cut and wrapped texts, the texts not back after the audit's hold, the pages it
opened and what it could not open.
python3 tools/health_report.py --audit [module] [UADD.lua ...]
Standard library only."""
from health_report import SAMPLE, _dict, _list, _num, _text, _when


def stay_words(key):
    """{text or hash key}: what module `key` keeps English on purpose, read from tools/ rules (<key>_rules.py STAY,
    missed.py's STAY_LISTS). Hash keys ("Code.6213e134" or "6213e134") match a text by hashtext.key."""
    out = set()
    try:
        rules = __import__("%s_rules" % key)
        out |= {str(k) for k in getattr(rules, "STAY", ()) or ()}
        out |= {str(k) for k in getattr(rules, "STAY_ENGLISH", ()) or ()}
    except Exception:       # noqa: BLE001 - a module with no rules file: nothing from it
        pass
    try:
        import missed
        s = missed.stay_sets().get(key) or {}
        out |= set(s.get("texts") or ()) | set(s.get("keys") or ())
    except Exception:       # noqa: BLE001
        pass
    return out


def _stays(text, stay):
    if not stay:
        return False
    if text in stay or text.strip() in stay:
        return True
    try:
        import hashtext
        h = hashtext.key(text.strip())
    except Exception:       # noqa: BLE001
        return False
    return h in stay or ("Code." + h) in stay


def newest(saved_dbs):
    """{module key: (run record, module part)}: each module's newest audit. Read from health.audits (one entry per
    module, UADD/SelfTest.lua KeepAudit), the old one-run slot health.audit and the shared health.selftest when it was
    an audit; a run that skipped the module (off, not shown) only when no real audit of it is saved."""
    best = {}
    for s in saved_dbs:
        h = _dict(_dict(s).get("UADD_DB")).get("health")
        if not isinstance(h, dict):
            continue
        recs = [r for r in _dict(h.get("audits")).values() if isinstance(r, dict)]
        recs += [h[slot] for slot in ("audit", "selftest") if isinstance(h.get(slot), dict) and h[slot].get("audit")]
        for rec in recs:
            for key, m in _dict(rec.get("modules")).items():
                m = _dict(m)
                rank = (not m.get("skip"), _num(rec.get("at")))
                if str(key) not in best or rank > best[str(key)][0]:
                    best[str(key)] = (rank, rec, m)
    return {k: (rec, m) for k, (_, rec, m) in best.items()}


def audit(saved_dbs, only=None, stay_of=stay_words):
    """Prints each module's newest /uadd audit run (its time, version, client, state): the English left (frame path,
    text) without its STAY words, the cut and wrapped texts, the pages it opened and what it could not open. Returns
    the number of problems."""
    runs = newest(saved_dbs)
    if only:
        runs = {k: v for k, v in runs.items() if k == only}
    if not runs:
        print("audit: no /uadd audit run%s saved (it is saved only with /uadd missed on, after /reload or logout)"
              % (" of " + only if only else ""))
        return 0
    problems = 0
    print("audit: the newest run of each module (%d)" % len(runs))
    for key in sorted(runs):
        rec, m = runs[key]
        when = _when({"at": _num(rec.get("at")) or None, "version": _text(rec.get("version"), 30)})
        state = "done" if rec.get("done") is True else "stopped: " + (_text(rec.get("stopped"), 30) or "not finished")
        run = "%s, client %s, %s" % (when or "no date", _text(rec.get("client"), 30) or "?", state)
        if m.get("skip"):
            print("  %s (%s): %s" % (key, run, _text(m.get("skip"), 30)))
            continue
        stay = stay_of(str(key))
        left, dropped = [], 0
        for e in _list(m.get("left")):
            e = _dict(e)
            t = _text(e.get("t"), SAMPLE)
            if not t:
                continue
            if _stays(t, stay):
                dropped += 1
                continue
            left.append(e)
        clips = [_dict(e) for e in _list(m.get("clip"))]
        counts = _dict(m.get("counts"))
        more_left = max(0, _num(counts.get("left")) - len(_list(m.get("left"))))
        more_clip = max(0, _num(counts.get("clip")) - len(clips))
        backs = [_dict(e) for e in _list(m.get("back"))]
        unmeasured = _num(counts.get("clipOpen"))     # maybe cut, its English never read (hold cap, a fight)
        n = len(left) + more_left + len(clips) + more_clip + unmeasured + max(len(backs), _num(counts.get("back")))
        problems += n
        print("  %s%s (%s): %d texts, %d tooltips; English left %d, cut or wrapped %d%s"
              % ("!!! " if n else "", key, run, _num(m.get("checked")), _num(m.get("tips")), len(left) + more_left,
                 len(clips) + more_clip, (" (%d STAY dropped)" % dropped) if dropped else ""))
        if unmeasured:
            print("    maybe cut, not measured: %d Ukrainian texts (past the 5 key holds a module, or a fight)" % unmeasured)
        opened = [s for s in map(lambda v: _text(v, 40), _list(m.get("opened"))) if s]
        if opened:
            print("    opened: " + ", ".join(opened) + ((" (%d screenshots)" % _num(m.get("shots"))) if m.get("shots") else ""))
        for s in map(lambda v: _text(v, 80), _list(m.get("unopened"))):
            if s:
                print("    NOT OPENED (no pass): " + s)
        for e in left:
            print("    English: %s  @ %s%s" % (_text(e.get("t"), SAMPLE), _text(e.get("p"), 120) or "?",
                                             " (%s)" % _text(e.get("k"), 20) if e.get("k") else ""))
        if more_left:
            print("    ... and %d more English" % more_left)
        for e in clips:
            print("    %s: %s  @ %s [%s]" % (_text(e.get("k"), 10) or "cut", _text(e.get("t"), SAMPLE) or "?",
                                         _text(e.get("p"), 120) or "?", _text(e.get("w"), 80) or ""))
        if more_clip:
            print("    ... and %d more cut" % more_clip)
        for e in backs:
            print("    NOT BACK after the hold: %s  @ %s [%s]" % (_text(e.get("t"), SAMPLE) or "?",
                                                              _text(e.get("p"), 120) or "?", _text(e.get("w"), 80) or ""))
    return problems


def main(argv):
    """python3 tools/health_report.py --audit [module] [UADD.lua ...]: the newest audit run."""
    if "--audit" not in argv:
        import health_report
        print(health_report.__doc__)
        return 2
    args = [a for a in argv if a != "--audit"]
    only = args.pop(0) if args and not args[0].lower().endswith(".lua") else None
    from missed_read import find_files
    from svread import parse
    parsed = []
    for _, path in find_files(args):
        try:
            with open(path, "rb") as f:     # svread.parse reads bytes (a str here crashed with TypeError)
                parsed.append(parse(f.read()))
        except (OSError, ValueError) as e:
            print("cannot read %s: %s" % (path, type(e).__name__))
    if not parsed:
        print("audit: no UADD.lua saved file found")
        return 1
    return 1 if audit(parsed, only) else 0
