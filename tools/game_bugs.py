"""How many module fixes came from something the owner saw in the game: read from the commit messages, 0 tokens.

python3 tools/game_bugs.py [--weeks 6]     fixes per week, then the modules with the most
tools/ledger.py summary prints line(). Before 2026-12-23 only `ledger.py bug` counted them, by hand, and nobody ran it:
it said 0 for the last 5 runs while the history held 12 such commits in one week.

A commit counts when it changes a module's Lua (UADD/, UADD_*/) and its message names the owner's find ("the owner's
check", "the owner saw", "owner's shot"). A message about a case that waits for the owner or was closed by the owner's
check does not count. It is a floor: a fix whose message leaves the owner out is not seen.
Standard library only.
"""
import argparse
import collections
import datetime
import re
import subprocess
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
NOT = "".join(f"(?<!{w} )(?<!{w} the )" for w in ("closed by", "before", "until", "for"))
FIND = re.compile(NOT + r"\bowner(?:'s)?[ -](?:[\w/-]+ ){0,3}?(?:saw|sees|found|check|shots?|screenshots?|look|saved data|audit"
                  r"|session|report(?:s|ed)?|run)\b", re.I)


def found(message):
    """Does this commit message name something the owner saw in the game?"""
    return bool(FIND.search(re.sub(r"\s+", " ", message)))


def fixes(repo=REPO, weeks=6, today=None):
    """[(date, short hash, {module folders})] of the last `weeks` weeks, newest first."""
    since = (today or datetime.date.today()) - datetime.timedelta(weeks=weeks)
    out = subprocess.run(["git", "-C", str(repo), "log", f"--since={since.isoformat()}T00:00:00Z", "--date=short", "--name-only",
                          "--format=%x01%ad%x02%h%x02%B%x02", "--", "UADD/*.lua", "UADD_*/*.lua"],
                         capture_output=True, text=True, encoding="utf-8", check=False).stdout
    got = []
    for c in out.split("\x01")[1:]:
        date, sha, message, files = c.split("\x02")
        if found(message):
            got.append((datetime.date.fromisoformat(date), sha, {f.split("/")[0] for f in files.split("\n") if "/" in f}))
    return got


def per_week(got, weeks, today):
    """Counts of the last `weeks` 7-day spans, oldest first; the last one ends today."""
    n = [0] * weeks
    for date, _sha, _mods in got:
        back = (today - date).days // 7
        if 0 <= back < weeks:
            n[weeks - 1 - back] += 1
    return n


def line(repo=REPO, weeks=6, today=None):
    today = today or datetime.date.today()
    got = fixes(repo, weeks, today)
    mods = collections.Counter(m for _d, _s, ms in got for m in ms)
    top = ", ".join(f"{m} {n}" for m, n in sorted(mods.items(), key=lambda x: (-x[1], x[0]))[:5])
    return (f"fixes after the owner saw it in the game (commits, at least), last {weeks} weeks, oldest first: "
            f"{' '.join(map(str, per_week(got, weeks, today)))}" + (f"; most: {top}" if top else ""))


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--weeks", type=int, default=6)
    print(line(weeks=ap.parse_args().weeks))
