"""FIX DID NOT TAKE for tools/triage.py (lesson 107): a commit to a module's folder (UADD_<Folder>/) after which the
module still shows English rows, seen in a game session that loaded after the fix reached the game, on a frame whose word (5+
letters, not generic, not the addon's own name) is in the commit's changed lines of that folder or its message. Also
each row marked "fixed <hash>" and seen in a session loaded after it. A fix reaches the game with its push (the hook
installs it), often an hour after its commit: reached(). Standard library only."""
import os
import re
import subprocess
import time

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GENERIC = {"Frame", "Button", "Text", "Title", "Header", "String", "Scroll", "Container", "Window", "Panel",
           "Status", "Content", "Foreground", "Footer", "Label", "Tooltip", "Popup"}
WINDOW_DAYS = 30       # fix commits looked at: since the first session load kept, at most this far back
MAX_FOLDERS = 4        # a commit touching more module folders is a sweep, not a fix (commits())


def root(p):
    """The frame a path starts at: the part after the last " < ", letters before the first ".", digits cut."""
    comp = (p or "").split(" < ")[-1]
    m = re.match(r"[A-Za-z_]+", comp.split(".")[0])
    return re.sub(r"\d+$", "", m.group(0)) if m else ""


def words(p, folder=""):
    """Frame words of a path that can name it in a commit: capitalised, 5+ letters, not generic, not a part of the
    module's folder name (the addon's own name is in all its frames: "Auctionator" named 14 rows in every commit)."""
    own = folder.lower()
    return [t for t in re.findall(r"[A-Z][a-z]{4,}", root(p)) if t not in GENERIC and t.lower() not in own]


def after(r, when, loads, start=""):
    """True when row r was seen in a session that loaded after `when` (UTC "YYYY-MM-DD HH:MM"). A row of an older
    build has only its first-seen day: a later day, and only for a commit made after the record began (`start`, the
    earliest first-seen day; a row first seen on the record's first day may be much older)."""
    if r["l"]:
        begun = max((x for x in loads if x <= r["l"]), default=None)
        return (begun or r["l"]) > when
    return r["d"] > when[:10] >= start


def git(*args):
    r = subprocess.run(["git", *args], cwd=REPO, capture_output=True, text=True, encoding="utf-8", errors="replace")
    return r.stdout if r.returncode == 0 else ""


def folders():
    """{module key: "UADD_<Folder>"}, from each folder's RegisterModule / MissedModule calls."""
    out = {}
    for name in sorted(os.listdir(REPO)):
        d = os.path.join(REPO, name)
        if not name.startswith("UADD_") or not os.path.isdir(d):
            continue
        src = ""
        for fn in sorted(os.listdir(d)):
            if fn.endswith(".lua"):
                with open(os.path.join(d, fn), encoding="utf-8", errors="replace") as f:
                    src += f.read() + "\n"
        for m in re.finditer(r"(?:RegisterModule|MissedModule)\s*,?\s*\(?\s*(\"(\w+)\"|([A-Za-z_][\w.]*))", src):
            key = m.group(2) or (_value(m.group(3), src) if m.group(3) else None)
            if key:
                out.setdefault(key, name)
    return out


def _value(ident, src, depth=0):
    """The string a name is set to in src ("local KEY, X = "k", ..." or "ns.KEY = "k""), one name deep."""
    for d in re.finditer(r"^\s*(?:local\s+)?([\w.]+(?:\s*,\s*[\w.]+)*)\s*=\s*([^\n]+)", src, re.M):
        names = [x.strip() for x in d.group(1).split(",")]
        if ident not in names:
            continue
        vals = [a or b or c.strip() for a, b, c in re.findall(r"\"([^\"]*)\"|'([^']*)'|([^,]+)", d.group(2))]
        i = names.index(ident)
        v = vals[i] if i < len(vals) else ""
        if re.fullmatch(r"[a-z0-9]+", v) and ('"%s"' % v in d.group(2) or "'%s'" % v in d.group(2)):
            return v
        if depth == 0 and re.fullmatch(r"[A-Za-z_][\w.]*", v):
            return _value(v, src, 1)
    return None


def commits(folder, since):
    """[(hash, UTC "YYYY-MM-DD HH:MM", subject)]: the fix commits to folder since `since` (UTC), oldest first.
    Left out: a commit that touches more than MAX_FOLDERS module folders (a release, a glossary or update sweep:
    all 9 fixes of the 45 owner reports touched 1 to 4), and the one that made the module (its TOC added)."""
    out = []
    log = git("log", "--reverse", "--full-diff", "--name-status", "--since=%s +0000" % since,
              "--format=%x01%h\t%ct\t%s", "--", folder + "/")
    for block in log.split("\x01")[1:]:
        head, _, files = block.partition("\n")
        h, ct, subj = (head.split("\t", 2) + ["", ""])[:3]
        status = [x.split("\t") for x in files.splitlines() if "\t" in x]
        touched = {p.split("/")[0] for st in status for p in st[1:] if p.startswith("UADD_")}
        made = any(st[0] == "A" and st[-1] == "%s/%s.toc" % (folder, folder) for st in status)
        if h and ct.isdigit() and len(touched) <= MAX_FOLDERS and not made:
            out.append((h, reached(h), subj))
    return out


def utc(ct):
    return time.strftime("%Y-%m-%d %H:%M", time.gmtime(int(ct)))


def commit_time(h):
    ct = git("show", "-s", "--format=%ct", h).strip()
    return utc(ct) if ct.isdigit() else None


def pushes():
    """[(UTC time, hash)], oldest first: each move of origin/main this clone's reflog knows."""
    out = re.findall(r"^(\w+)\t.*@\{(\d+)", git("reflog", "show", "origin/main", "--date=unix", "--format=%H%x09%gd"), re.M)
    return [(utc(t), h) for h, t in reversed(out)]


def reached(h):
    """When commit h reached the game (UTC): the first push of origin/main that contains it, as each push installs
    main; the commit time when the reflog has no such push (none kept, made before its first line, not pushed)."""
    made, moves = commit_time(h), pushes()
    if made and moves and made >= moves[0][0]:
        for when, tip in moves:
            if when >= made and git("merge-base", h, tip).strip() == git("rev-parse", h + "^{commit}").strip():
                return when
    return made


def touched(h):
    """The top folders whose code a commit changed ("UADD" is the core). A TOC (every release bumps them all) or a
    text page fixes no text on screen."""
    names = git("show", "--name-only", "--format=", h).splitlines()
    return {p.split("/")[0] for p in names if "/" in p and not p.endswith((".toc", ".md", ".txt"))}


def cannot_fix(rows, h, core=False):
    """Why these rows cannot be marked "fixed h", or "": h must change the code of each row's module, or, said on
    purpose (core: the --core flag), of the core that draws for every module."""
    got, fmap = touched(h), folders()
    out = [r for r in rows if fmap.get(r["mod"]) not in got]
    ids = ", ".join("%s (%s)" % (r["id"], r["mod"]) for r in out)
    if out and "UADD" not in got:
        return "refused: %s changed no code of the module or the core for: %s" % (h, ids)
    if out and not core:
        return ("refused: %s changed no code of the module, only the core, for: %s. These rows stay open (ours-fix), "
                "unless you can name the core line in that commit that draws this very text: only then --core") % (h, ids)
    return "refused: --core is not needed, %s changed each row's module" % h if core and not out else ""


def source_has(word):
    """Upper case does not matter: a frame may draw a name in capitals."""
    import coverage_src
    return word.lower() in {w.lower() for w in coverage_src.ui_words() | coverage_src.game_names()}


def named(rows):
    """Why these rows cannot be marked name-no-source, or "": UALL Forever or ClassicUA has the name, so the English on
    screen is ours to fix (2026-12-31: a blind test hid 19 such rows in every full run, and 2 of our own 6 were wrong)."""
    out = [r for r in rows if source_has(r["text"])]
    return "refused: UALL Forever or ClassicUA has the name, so it is ours-fix: %s" % ", ".join(
        "%s (%s)" % (r["id"], r["text"]) for r in out) if out else ""


def haystack(h, folder):
    """The lines a commit changed in folder (no context, no file names) and its message, lower case."""
    diff = git("show", "-U0", "--format=", h, "--", folder + "/")
    lines = [x[1:] for x in diff.splitlines() if x[:1] in "+-" and not x.startswith(("+++", "---"))]
    return ("\n".join(lines) + "\n" + git("show", "-s", "--format=%B", h)).lower()


def not_taken(rows, verdicts, loads, fmap, now=None):
    """(b): [(module, commit, time, subject, [rows])]: fixes after which the module still shows rows of a frame the
    fix named. A row shows under its latest such commit only; a verdict given after that commit quiets it."""
    first = min(loads) if loads else None
    floor = time.strftime("%Y-%m-%d %H:%M", time.gmtime((now or time.time()) - WINDOW_DAYS * 86400))
    since = max(first, floor) if first else floor
    start = min((r["d"] for r in rows if re.match(r"^\d{4}-\d\d-\d\d$", r["d"])), default="")
    latest = {}                                     # row id -> (commit time, module, hash, subject)
    by_mod = {}
    for r in rows:
        by_mod.setdefault(r["mod"], []).append(r)
    for mod, rs in sorted(by_mod.items()):
        folder = fmap.get(mod)
        if not folder:
            continue
        for h, when, subj in commits(folder, since):
            seen = [r for r in rs if r["path"] and after(r, when, loads, start)
                    and not _quiet(verdicts.get(r["id"]), when)]
            if not seen:
                continue
            hay = haystack(h, folder)
            for r in seen:
                if any(w.lower() in hay for w in words(r["path"], folder)):
                    latest[r["id"]] = max(latest.get(r["id"], ("",)), (when, mod, h, subj))
    for r in rows:                                  # (d) a "fixed <hash>" row seen after that commit's install
        v = verdicts.get(r["id"])
        if v and v[0].startswith("fixed "):
            h = v[0].split()[1]
            when = reached(h)
            if when and after(r, when, loads, start):
                latest[r["id"]] = max(latest.get(r["id"], ("",)), (when, r["mod"], h, "marked fixed by this commit"))
    groups = {}
    by_id = {r["id"]: r for r in rows}
    for rid, (when, mod, h, subj) in latest.items():
        groups.setdefault((mod, when, h, subj), []).append(by_id[rid])
    return [(mod, h, when, subj, sorted(rs, key=lambda r: (root(r["path"]), r["text"])))
            for (mod, when, h, subj), rs in sorted(groups.items())]


def _quiet(v, when):
    """A verdict given after the commit (any kind: the lead saw the row then) quiets the pair; a "fixed <hash>"
    row is judged by that commit alone (the loop after)."""
    return bool(v) and (v[0].startswith("fixed ") or v[1] > when)
