"""Parts of the game-health report (tools/health_report.py game_health, run by tools/missed.py) kept here for size:
  * box_chars(): UADD_DB.health.boxchars {"<font>|U+XXXX": {n, ch, font, size, mod, where, at, all}}, the characters
    the per-character detector (UADD/BoxChars.lua) saw drawn as boxes. Printed first and loudest: each one stops the
    release. health.boxcharsMore: found ones past its cap of 50 keys.
  * box_look(): health.boxlook {texts, mods, since, last, version}: what it looked at, so "0 found" is told from
    "never looked" (lesson 63).
  * errors_report(): health.errors {key: count} and errorsLast {key: {at, version, sample}} (UADD/Safe.lua U.Fault;
    "core": an error of no module). Loud like the guard's repairs; quiet when last seen in an older UADD.
  * char_fixes(): health.charfix, the characters UADD/CharFix.lua fixed (a look-alike, another font, dropped). Quiet.
Standard library only."""
import re

from health_report import SAMPLE, _dict, _last, _num, _split, _text, _when


def _healths(saved_dbs):
    for saved in saved_dbs:
        db = saved.get("UADD_DB") if isinstance(saved, dict) else None
        h = db.get("health") if isinstance(db, dict) else None
        if isinstance(h, dict):
            yield h


def collect_errors(saved_dbs):
    """(errors {key: count} added up over the files, last {key: newest errorsLast record})."""
    errs, last = {}, {}
    for h in _healths(saved_dbs):
        for key, n in _dict(h.get("errors")).items():
            if _num(n):
                errs[str(key)] = errs.get(str(key), 0) + _num(n)
        for key, rec in _dict(h.get("errorsLast")).items():
            rec, old = _last(rec), last.get(str(key))
            if rec and (old is None or (rec["at"] or 0) >= (old["at"] or 0)):
                last[str(key)] = rec
    return errs, last


def errors_report(errs, last=None, current=None, dated=False):
    """Prints module errors (UADD/Safe.lua U.Fault): loud while they may still happen, like the guard's repairs.
    `current`, `dated`: as health_report.report. Returns the number counted as problems."""
    last = last or {}
    now, old, undated = _split(errs, last, current, dated)
    total = sum(now.values())
    if total:
        print("!!! GAME HEALTH: UADD code failed %d times (each one leaves its text English; 5 in a session turn a "
              "module off). Fix this first:" % total)
        for key, n in sorted(now.items(), key=lambda kv: -kv[1]):
            print("  errors %s = %d%s" % (key, n, ": an error of no module (core)" if key == "core" else ""))
            if last.get(key):
                print("    last: " + _when(last[key]))
    for key, n in sorted(old.items(), key=lambda kv: -kv[1]):
        print("errors %s = %d, last in UADD %s (installed: %s): may be fixed; last: %s"
              % (key, n, last[key]["version"], current, _when(last[key])))
    for key, n in sorted(undated.items(), key=lambda kv: -kv[1]):
        print("errors %s = %d, all counted by an older UADD (no record of when; installed: %s): may be fixed"
              % (key, n, current or "?"))
    return total


def _cp(key, e):
    m = re.search(r"\|U\+([0-9A-Fa-f]{4,6})$", str(key))
    if m:
        return int(m.group(1), 16)
    ch = e.get("ch")
    return ord(ch) if isinstance(ch, str) and len(ch) == 1 else None


def box_chars(saved_dbs):
    """Prints, first and loudly, each character UADD/BoxChars.lua saw drawn as a box: the character, its code point,
    the font, the module, where, how often. Returns how many (each one stops the release)."""
    found, more = {}, 0
    for h in _healths(saved_dbs):
        more += _num(h.get("boxcharsMore"))
        for key, e in _dict(h.get("boxchars")).items():
            e = _dict(e)
            cp = _cp(key, e)
            if cp is None:
                continue
            font = _text(e.get("font"), 60) or str(key).rsplit("|", 1)[0] or "?"
            rec = found.setdefault((font, cp), {"n": 0, "at": 0, "font": font, "cp": cp})
            rec["n"] += _num(e.get("n")) or 1
            if _num(e.get("at")) >= rec["at"]:
                size = e.get("size")
                rec.update(at=_num(e.get("at")), mod=_text(e.get("mod"), 30), where=_text(e.get("where"), SAMPLE),
                           size=size if isinstance(size, (int, float)) and not isinstance(size, bool) else None,
                           all=e.get("all") is True)
    if not found and not more:
        return 0
    print("!!! BOXES: UADD saw %d characters drawn as boxes in the game. Each one stops the release: put it in "
          "docs/OPEN-BOXES.md now." % (len(found) + (1 if more else 0)))
    for r in sorted(found.values(), key=lambda r: (-r["n"], r["font"], r["cp"])):
        ch = chr(r["cp"]) if 0x20 < r["cp"] < 0x110000 and r["cp"] != 0x7F else "?"
        print("  %s U+%04X in %s%s, module %s, %d times%s" % (
            ch, r["cp"], r["font"], " %g" % r["size"] if r.get("size") else "", r.get("mod") or "?", r["n"],
            " (the font lacks that whole script)" if r.get("all") else ""))
        print("    where: %s; last: %s" % (r.get("where") or "?", _when({"at": r["at"] or None}) or "?"))
    if more:
        print("  ... and %d more over the cap of 50 (not kept)" % more)
    return len(found) + (1 if more else 0)


def box_look(saved_dbs, installed=False):
    """Prints what the per-character detector looked at (health.boxlook), so "no boxes" is told from "never
    looked". `installed`: the installed UADD has the detector; with no record then, says so (else silent: an older
    UADD). Returns nothing: looking is not a problem."""
    healths = list(_healths(saved_dbs))
    looks = [_dict(h.get("boxlook")) for h in healths if isinstance(h.get("boxlook"), dict)]
    if not looks:
        if installed and healths:               # a UADD that ran (it keeps health) with the detector, yet no look
            print("box detector: installed, but no record of any look (no Ukrainian text drawn since, or the game "
                  "was not logged out): no boxes found proves nothing")
        return
    texts, mods, last = 0, {}, {}
    for lk in looks:
        texts += _num(lk.get("texts"))
        for key, n in _dict(lk.get("mods")).items():
            mods[str(key)] = mods.get(str(key), 0) + _num(n)
        if _num(lk.get("last")) >= _num(last.get("at")):
            last = {"at": _num(lk.get("last")) or None, "version": _text(lk.get("version"), 30)}
    per = ", ".join("%s %d" % kv for kv in sorted(mods.items(), key=lambda kv: -kv[1])[:12])
    print("box detector looked at %d texts%s; last: %s" % (texts, " (" + per + ")" if per else "", _when(last) or "?"))


HOW = {"same": "a look-alike", "font": "another of our fonts", "drop": "dropped"}


def char_fixes(saved_dbs):
    """Prints, quietly, each character UADD/CharFix.lua kept from drawing a box (health.charfix {"U+XXXX": {how, n,
    mod, ch, font, at}}, charfixMore past its cap): no box reached the player, so not a problem. Returns how many."""
    found, more = {}, 0
    for h in _healths(saved_dbs):
        more += _num(h.get("charfixMore"))
        for key, e in _dict(h.get("charfix")).items():
            m = re.match(r"U\+([0-9A-Fa-f]{4,6})$", str(key))
            if not m:
                continue
            e, cp = _dict(e), int(m.group(1), 16)
            rec = found.setdefault(cp, {"n": 0, "at": 0})
            rec["n"] += _num(e.get("n")) or 1
            if _num(e.get("at")) >= rec["at"]:
                rec.update(at=_num(e.get("at")), how=HOW.get(e.get("how"), "?"), mod=_text(e.get("mod"), 30),
                           font=_text(e.get("font"), 60))
    if not found and not more:
        return 0
    print("characters our font lacks, fixed in the game (no box shown): %d" % (len(found) + (1 if more else 0)))
    for cp, r in sorted(found.items(), key=lambda kv: (-kv[1]["n"], kv[0])):
        ch = chr(cp) if 0x20 < cp < 0x110000 and cp != 0x7F else "?"
        print("  %s U+%04X: %s%s, module %s, %d times; last: %s" % (
            ch, cp, r["how"], " (" + r["font"] + ")" if r.get("font") else "", r.get("mod") or "?", r["n"],
            _when({"at": r["at"] or None}) or "?"))
    if more:
        print("  ... and %d more over the cap of 50 (not kept)" % more)
    return len(found) + (1 if more else 0)
