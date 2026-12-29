"""The `--prove` run of a harness flow with its cuts side by side: the same cuts, the same verdicts, less waiting.

    python3 tools/prove_fast.py flow_wub [flow_ofa ...]     every cut
    python3 tools/prove_fast.py flow_wub --cuts             the cuts, not the flow's steps without a cut
    python3 tools/prove_fast.py flow_wub --step hold        only the cuts of a step (or whose name holds the word)

A flow's own `--prove` plays its cuts one after another, a fresh game each: 2 to 10 minutes for a long list. Here each
group of cuts gets a process of its own (8 at most, within the budget of slots.py). The flow's own mutants(check) or
prove() judges them; it is only given a shorter MUTANTS table, so nothing is judged in another way. The flow's steps
without a cut (what `--prove` plays first) run beside them.
A cut with no answer is a FAIL, so a flow this cannot split never passes by saying nothing. Exit code 0: all good.
Test: python3 -m unittest tools.test_prove_fast
"""
import contextlib
import importlib
import inspect
import io
import multiprocessing
import os
import re
import sys
from concurrent.futures import ProcessPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "harness")]
import slots  # noqa: E402

WORKERS = 8
GROUP = 4          # cuts in one group at most: they share the run of their step without a cut
WHOLE = {}         # {flow: its whole MUTANTS table}: a worker plays several groups and shortens the table for each


def cutter(module):
    """The module's own judge of its cuts: ("mutants", f), ("prove", f) or None when it has none this can split."""
    if not isinstance(getattr(module, "MUTANTS", None), dict):
        return None
    for name, given in (("mutants", 1), ("prove", 0)):
        f = getattr(module, name, None)
        if inspect.isfunction(f) and f.__module__ == module.__name__:
            need = [p for p in inspect.signature(f).parameters.values() if p.default is p.empty]
            if len(need) == given:
                return name, f
    return None


def family(flow):
    """The flow and the flow files it imports that have cuts of their own (flow_bbf runs flow_bbf_real's too)."""
    main = importlib.import_module(flow)
    with open(main.__file__, encoding="utf-8") as f:
        names = re.findall(r"^\s*(?:import|from)\s+(flow_\w+)", f.read(), re.M)
    return [flow] + [n for n in dict.fromkeys(names) if n != flow and cutter(importlib.import_module(n))]


def groups(table):
    """The names of the cuts in groups of GROUP at most, those of one step together."""
    by = {}
    for name, cut in table.items():
        by.setdefault(str(cut[-1]), []).append(name)
    return [names[i:i + GROUP] for names in by.values() for i in range(0, len(names), GROUP)]


def play(job):
    """[(name, good, detail)] of one group of cuts, or of the flow's steps with no cut (names None)."""
    flow, names = job
    with slots.held():
        module, said, got = importlib.import_module(flow), io.StringIO(), []

        def check(name, ok, detail=""):
            got.append((str(name), ok is None or bool(ok), str(detail)))
        try:
            with contextlib.redirect_stdout(said):
                if names is None:
                    checks = module.run_checks()[0]
                    got = [(x.name, bool(x.ok), str(x.detail)) for x in checks]
                else:
                    table = WHOLE.setdefault(flow, module.MUTANTS)
                    module.MUTANTS = {n: table[n] for n in names}
                    kind, f = cutter(module)
                    if kind == "mutants":
                        f(check)
                    else:
                        good = f()
                        good = good == 0 if isinstance(good, int) and not isinstance(good, bool) else bool(good)
                        got.append((" / ".join(names), good, said.getvalue().strip()))
        except BaseException as e:  # noqa: BLE001  a process that dies silently would look like a pass
            got.append((f"{flow}: {names or 'steps'}", False, f"threw {type(e).__name__}: {e}"))
        return job, got


def missing(names, got):
    """The cuts no answer names."""
    text = "\n".join(n + "\n" + d for n, _, d in got)
    return [n for n in names if n not in text]


def run(flow, only="", steps=True):
    """(answers, number of cuts) of a flow."""
    jobs, count = [], 0
    for name in family(flow):
        module = importlib.import_module(name)
        if not cutter(module):
            raise SystemExit(f"{name}: no table of cuts this can split; run python3 tools/harness/{name}.py --prove")
        table = {n: c for n, c in module.MUTANTS.items() if not only or only == c[-1] or only in n}
        count += len(table)
        jobs += [(name, g) for g in groups(table)]
    if only and not count:
        raise SystemExit(f"{flow}: no cut of a step or with a name like {only!r}")
    if steps and not only:
        jobs.insert(0, (flow, None))
    out = []
    with ProcessPoolExecutor(WORKERS, mp_context=multiprocessing.get_context("fork")) as ex:
        for (name, names), got in ex.map(play, jobs):
            out += got + [(f"{name}: cut {n}", False, "no answer about it") for n in missing(names or [], got)]
    return list(dict.fromkeys(out)), count


def main(args):
    only, steps = "", "--cuts" not in args
    args = [a for a in args if a != "--cuts"]
    if "--step" in args:
        at = args.index("--step")
        only = args[at + 1]
        args = args[:at] + args[at + 2:]
    bad = 0
    for flow in args:
        out, count = run(flow, only, steps)
        failed = [x for x in out if not x[1]]
        for name, _, detail in failed:
            print(f"FAIL  {name}  [{detail[:600]}]")
        print(f"{flow}: {count} cuts, {len(out) - len(failed)}/{len(out)} ok")
        bad += len(failed)
    return 1 if bad or not args else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
