"""Which agents an update run needs for what tools/drift.py found: words go to Sonnet, code to Opus.

python3 tools/drift_plan.py [drift options]   one line per module with drift, e.g.
    UADD_Foo: words, 37 new, 4 changed -> 1 sonnet agent (local/drift/UADD_Foo.txt)
    UADD_Bar: code (2 new code file(s)) + 120 texts -> opus agent for code, 1 sonnet agent for words (...)
    UADD_Baz: nothing (gone only)

The rule (update-translations skill): words only -> one Sonnet agent per module, at most BATCH texts each (more
texts: ceil(n / BATCH) agents); a module where drift shows new .lua/.xml files -> one Opus agent for the code.
Gone texts need no agent: the build drops them.

It runs `tools/drift.py --json` (options such as --module NAME are passed on) and reads its counts only, so it
prints no English. Exit 0, also when there is drift; non-zero only when drift.py failed (it crashed, or it could
not read all texts of a module): then its notes are printed too. Standard library only.
"""
import json
import math
import re
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
DRIFT = HERE / "drift.py"
BATCH = 150


def run_drift(argv):
    """(exit code, stdout, stderr) of drift.py --json with argv."""
    out = subprocess.run([sys.executable, str(DRIFT), "--json", *argv], capture_output=True, text=True,
                         cwd=str(HERE.parent))
    return out.returncode, out.stdout, out.stderr


def agents(n):
    return math.ceil(n / BATCH) if n else 0


def line(mod, info):
    """The plan for one module of drift's report."""
    new, changed = len(info.get("newTexts") or ()), len(info.get("changedTexts") or ())
    code = len(info.get("newFiles") or ())
    texts, k = new + changed, agents(new + changed)
    where = f" ({info['details']})" if info.get("details") else ""
    words = f"{k} sonnet agent{'s' if k > 1 else ''}"
    if k > 1:
        words += f" (at most {BATCH} texts each)"
    if not info.get("exact", True):
        where += "; no base.json: new = every text our data does not name, check the list first"
    if code:
        plan = "opus agent for code" + (f", {words} for words" if texts else "")
        return f"{mod}: code ({code} new code file(s)) + {texts} texts -> {plan}{where}"
    if texts:
        return f"{mod}: words, {new} new, {changed} changed -> {words}{where}"
    return f"{mod}: nothing (gone only)"


def plan(data):
    """Printable lines for drift's JSON report."""
    mods = data.get("modules") or {}
    out = [line(mod, mods[mod]) for mod in sorted(mods)]
    return out or ["no drift: no agents needed"]


def parse(stdout):
    """drift's JSON report, or None. An extractor may print its own "note:" lines before it (an uncached scan)."""
    dec = json.JSONDecoder()
    for i in [0] + [m.start() + 1 for m in re.finditer(r"\n\{", stdout)]:
        try:
            data = dec.raw_decode(stdout, i)[0]
        except ValueError:
            continue
        if isinstance(data, dict) and "modules" in data:
            return data
    return None


def main(argv=None, runner=run_drift):
    argv = sys.argv[1:] if argv is None else argv
    code, stdout, stderr = runner(argv)
    data = parse(stdout)
    if code not in (0, 1) or data is None:
        print(f"! drift.py failed (exit {code}); no plan", file=sys.stderr)
        tail = (stdout + "\n" + stderr).strip().splitlines()[-30:]
        print("\n".join(ln[:200] for ln in tail), file=sys.stderr)
        return code or 2
    print("\n".join(plan(data)))
    if data.get("incomplete"):
        print("! drift.py could not read all texts of: " + ", ".join(data["incomplete"]))
        bad = tuple(m + ":" for m in data["incomplete"])
        print("\n".join("! " + n for n in data.get("notes") or () if n.startswith(bad)))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
