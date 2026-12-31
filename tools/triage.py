"""python3 tools/triage.py: what the player's saved UADD.lua says needs us, after a play session (lesson 107).

Lesson 107: a fix is done when the player's data shows it, not when the checks pass. Of 45 owner reports
(2026-12-02..20), 6 were fixes that did not take, and 8 were already in the saved data days before the report;
tools/missed.py listed them among hundreds of rows. This tool sorts the rows, so the lead finds those first.

It reads the files tools/missed.py reads (or the UADD.lua paths given) and the git log, then prints:
  (a) DEAD OR OFF MODULES (tools/health_dead.py): a module that draws no Ukrainian in the installed UADD.
  (b) FIX DID NOT TAKE (tools/triage_fix.py): a commit to a module's folder after which the module still shows
      English rows of a frame the commit names, seen in a session loaded after it reached the game (its push,
      else the commit time); and each row marked "fixed <hash>" seen in a session loaded after that.
  (c) NEW ROWS (tools/triage_rows.py): rows without a verdict, grouped by module and frame, each with a stable id;
      "new" ones were seen after the last triage. A module's STAY texts and the shared tooltips' rows are left out.
  (d) Verdicts: local/triage.tsv (git-ignored: id, verdict, date). A row with a verdict is not shown in (c);
      a "fixed <hash>" row seen after that commit's install goes to (b).
Exit: 3 while (a) has a line, else 1 while (b) has a line or (c) a row, 0 when none, 2: no file read.

  python3 tools/triage.py [UADD.lua ...] [--module KEY]   the report (--module: every row of one module)
  python3 tools/triage.py --mark ID|KEY ... VERDICT        VERDICT: ours-fix, on-purpose, not-ours,
                                                           name-no-source, or fixed HASH (KEY: all its rows in (c)).
                                                           HASH must change the row's module; a fix made only in the
                                                           core: fixed HASH --core
  python3 tools/triage.py --brief                          one line for a hook, fast: new rows since the last triage
Account folders are never printed. Standard library only."""
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import health_dead  # noqa: E402
import missed  # noqa: E402
import triage_fix as fix  # noqa: E402
from triage_rows import load, loads_of, rows_of, watch_rows  # noqa: E402

VERDICTS = os.path.join(REPO, "local", "triage.tsv")
STATE = os.path.join(REPO, "local", "triage.last")
KINDS = ("ours-fix", "on-purpose", "not-ours", "name-no-source")
SHOW = 12              # rows per module on screen in (c); --module KEY shows all


# ── Verdicts and state ─────────────────────────────────────────────────────────────────────────

def read_verdicts(path=None):
    """{id: (verdict, date)}: the last line per id wins."""
    out = {}
    try:
        with open(path or VERDICTS, encoding="utf-8") as f:
            for line in f:
                parts = line.rstrip("\n").split("\t")
                if len(parts) >= 3 and parts[0] != "id":
                    out[parts[0]] = (parts[1], parts[2])
    except FileNotFoundError:
        pass
    return out


def write_verdicts(pairs, path=None):
    path = path or VERDICTS
    os.makedirs(os.path.dirname(path), exist_ok=True)
    new = not os.path.exists(path)
    stamp = time.strftime("%Y-%m-%d %H:%M", time.gmtime())
    with open(path, "a", encoding="utf-8") as f:
        if new:
            f.write("id\tverdict\tdate\n")
        for rid, verdict in pairs:
            f.write("%s\t%s\t%s\n" % (rid, verdict, stamp))


def read_state(path=None):
    """(last triage UTC "YYYY-MM-DD HH:MM" or "", the newest UADD.lua mtime it read, or 0)."""
    try:
        with open(path or STATE, encoding="utf-8") as f:
            when, mtime = (f.read().split("\t") + ["", ""])[:2]
            return when.strip(), float(mtime or 0)
    except (FileNotFoundError, ValueError):
        return "", 0.0


def write_state(mtime, path=None):
    path = path or STATE
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write("%s\t%s\n" % (time.strftime("%Y-%m-%d %H:%M", time.gmtime()), mtime))


# ── Printing ───────────────────────────────────────────────────────────────────────────────────

def show_row(r):
    seen = r["l"] or r["d"]
    return "    %s  %-11s %s x%-4d «%s»%s%s" % (r["id"], r["kind"], seen, int(r["n"] or 0),
                                               r["text"].replace("\n", "\\n")[:100],
                                               "  @" + r["path"] if r["path"] else "", "  (older addon)" if r["older"] else "")


def new_rows(rows, verdicts):
    return [r for r in rows if r["id"] not in verdicts]


def is_new(r, last):
    return not last or (r["l"] > last if r["l"] else r["d"] > last[:10])


def report(rows, verdicts, last, module=None):
    """(c): prints the rows without a verdict; returns their count."""
    rest = new_rows(rows, verdicts)
    fresh = sum(1 for r in rest if is_new(r, last))
    mods = {}
    for r in rest:
        mods.setdefault(r["mod"], []).append(r)
    print("NEW ROWS: %d without a verdict in %d modules (%d new since the last triage%s)" % (
        len(rest), len(mods), fresh, ", " + last + " UTC" if last else ": none before"))
    for mod in sorted(mods, key=lambda k: (-len(mods[k]), k)):
        if module and mod != module:
            continue
        rs = sorted(mods[mod], key=lambda r: (not is_new(r, last), fix.root(r["path"]) or "~", r["kind"],
                                              -int(r["n"] or 0)))
        print("  %s (%d)" % (mod, len(rs)))
        shown = rs if module else rs[:SHOW]
        frame = None
        for r in shown:
            f = fix.root(r["path"]) or "(no frame path)"
            if f != frame:
                print("   %s" % f)
                frame = f
            print(("  *" if is_new(r, last) else "   ") + show_row(r)[3:])
        if len(rs) > len(shown):
            print("    ... and %d more: python3 tools/triage.py --module %s" % (len(rs) - len(shown), mod))
    return len(rest)


def brief(files):
    """One line, fast: nothing read when the files are no newer than the last triage."""
    last, seen_mtime = read_state()
    mtime = max((os.path.getmtime(p) for _, p in files), default=0)
    if mtime <= seen_mtime:
        return 0
    mods, parsed, _ = load(files)
    verdicts = read_verdicts()
    rows = rows_of(mods, watch_rows(parsed), {})        # no STAY lists: they read the addons (slow)
    n = sum(1 for r in rows if r["id"] not in verdicts and is_new(r, last))
    print("UADD.lua newer than last triage: %d new rows (python3 tools/triage.py)" % n)
    return 1 if n else 0


def mark(args, rows):
    """--mark ID|KEY ... VERDICT: returns the exit code."""
    core, full, targets = "--core" in args, None, None
    args = [a for a in args if a != "--core"]
    if len(args) >= 3 and args[-2] == "fixed":
        targets = args[:-2]
        full = fix.git("rev-parse", "--verify", "--short", args[-1] + "^{commit}").strip()
        if not full:
            print("not a commit here: %s" % args[-1])
            return 2
        verdict = "fixed " + full
    elif len(args) >= 2 and args[-1] in KINDS:
        verdict, targets = args[-1], args[:-1]
    if not targets or (core and not full):
        print("usage: --mark ID|KEY ... (%s | fixed HASH [--core])" % " | ".join(KINDS))
        return 2
    by_id = {r["id"]: r for r in rows}
    verdicts = read_verdicts()
    pick = []
    for t in targets:
        if t in by_id:
            pick.append(t)
        elif any(r["mod"] == t for r in rows):
            pick += [r["id"] for r in rows if r["mod"] == t and r["id"] not in verdicts]
        else:
            print("no row or module %s in the saved file" % t)
            return 2
    chosen = [by_id[rid] for rid in dict.fromkeys(pick)]
    why = fix.cannot_fix(chosen, full, core) if full else fix.named(chosen) if verdict == "name-no-source" else ""
    if why:
        print(why)
        return 2
    write_verdicts([(rid, verdict) for rid in dict.fromkeys(pick)])
    print("marked %d rows: %s" % (len(dict.fromkeys(pick)), verdict))
    return 0


def main(argv):
    module, marking, quick = None, None, False
    args = list(argv)
    if "--brief" in args:
        args.remove("--brief")
        quick = True
    if "--module" in args:
        i = args.index("--module")
        if i + 1 >= len(args):
            print("--module needs a module key")
            return 2
        module = args[i + 1]
        del args[i:i + 2]
    if "--mark" in args:
        i = args.index("--mark")
        marking, args = args[i + 1:], args[:i]
    bad = [a for a in args if a.startswith("--") or not a.endswith(".lua")]
    if bad or (quick and (module or marking is not None)):
        print("refused: %s (lesson 69: only UADD.lua paths, --module KEY, --mark ..., --brief alone)" %
              " ".join(bad or ["--brief with other options"]))
        return 2
    files = missed.find_files(args)
    if not files:
        print("No UADD.lua found under WTF/Account/*/SavedVariables. Log out of the game first, "
              "or set UADD_WTF_DIR to the WTF folder.")
        return 2
    if quick:
        return brief(files)
    mods, parsed, problems = load(files)
    for p in problems:
        print(p)
    if len(problems) == len(files):
        return 2
    rows = rows_of(mods, watch_rows(parsed), missed.stay_sets())
    if marking is not None:
        return mark(marking, rows)
    if module and not any(r["mod"] == module for r in rows):
        print("no rows of module %s" % module)
        return 2
    print("Read: " + ", ".join(label for label, _ in files))
    last, _ = read_state()
    verdicts = read_verdicts()
    loads = loads_of(parsed)
    current, game = health_dead.installed(), health_dead.game_dir()
    # game: an OFF whose error the installed UADD fixed since is one quiet line, not counted (2026-12-21)
    dead = health_dead.report(parsed, current, quiet_too=False, game=game, stale_too=True)
    if not dead:
        print("DEAD OR OFF MODULES: none")
    fixes = fix.not_taken(rows, verdicts, loads, fix.folders())
    print("FIX DID NOT TAKE: %d%s" % (len(fixes), "" if loads else
                                       " (no session load times in the file yet: rows are matched by day)"))
    for mod, h, when, subj, rs in fixes:
        print("  %s  %s %s UTC  %s: %d rows seen after it" % (mod, h, when, subj[:70], len(rs)))
        for r in rs[:SHOW]:
            print(show_row(r))
        if len(rs) > SHOW:
            print("    ... and %d more" % (len(rs) - SHOW))
    left = report(rows, verdicts, last, module)
    if left:
        print("Verdicts: python3 tools/triage.py --mark ID|KEY ... %s | fixed HASH" % " | ".join(KINDS))
    if not module:
        write_state(max(os.path.getmtime(p) for _, p in files))
    if dead:
        health_dead.report(parsed, current, quiet_too=False, game=game)
        return 3
    return 1 if fixes or left else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
