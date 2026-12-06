"""Word consistency across translation batches: the same English, or the same term, with different Ukrainian.

python3 tools/word_consistency.py               the report (exit 0)
python3 tools/word_consistency.py --strict      exit 1 when kind 1 finds other words that ALLOW does not list
python3 tools/word_consistency.py --follow      the check of lesson 79 (tools/test_glossary_follow.py runs it):
    kind 2's labels that differ from the glossary or the other modules, by module, with the file to fix (the
    review file in local/ when a generator builds the data from it); exit 1 on a case not in tools/word_allow.py,
    a stale entry there, or an extractor that failed. A module not installed and with no review file: NOT CHECKED.
python3 tools/word_consistency.py --follow --module UADD_X --source review --file local/x/draft_28.txt
    a translator's self-check of its own draft (EN:/UA: lines) before it reports: the same check, against the
    glossary and every module, but only the file's rows, each by line, term, our word and the row's Ukrainian.
    Exit 1 on a case.
Options: --module NAME (more than once), --top N (cases per kind, default 15; 0 = all, with kind 1's
forms-only cases), --english (print the English of all-rights-reserved addons too: for a local look only,
never paste it into a tracked file), --source review (read the English from the review files in local/
instead of the installed addons), --ui (kind 3 also for the ui.* glossary words).

Texts are translated by several agents in batches of ~150, so one English can come out two ways. Three kinds:
  1  in one module: the same English (case, spaces and trailing .:!?… aside) with two or more Ukrainian texts.
     Variants with the same words in other forms only («Хост» / «хоста») are counted apart and never strict.
  2  across modules: a short label (1-3 words, no slots or codes) with different Ukrainian in different modules
     or against the glossary; forms of one word (синій / синя) count as one. When the glossary has two meanings
     for that English (docs/GLOSSARY.md), a text that is linked to one or matches one is fine; only texts that
     fit no meaning are compared.
  3  a glossary term inside a longer English text whose Ukrainian has no form of the glossary word (words are
     compared by stem: Ukrainian inflects). A shorter term inside a longer one that also matched is skipped; in
     a text of 5+ words only a capitalised term counts. Many hits are a second meaning the glossary lacks
     (Key: a keyboard key) - read them, they are leads, not errors.

The English comes from the installed addons, through the same extractors tools/drift.py runs (their cache in
tools/.cache/drift.json is read, never written), or from the review files in local/ when an addon is not
installed. Our Ukrainian comes from the module's data (UADD_*/**/*.lua): a text is found by its key, its
English or the hash of its English (tools/hashtext.py), as the module itself finds it. The report names a text
of an all-rights-reserved addon by its key or hash only (the licence rule in CLAUDE.md), unless --english.
Files: this one (CLI, report), tools/word_match.py (stems, the three kinds), tools/word_sources.py (our data,
the English). Standard library only. Tests: python3 -m unittest tools.test_word_consistency
"""
import argparse
import collections
import functools
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
from word_match import (Fail, Pair, clusters, compatible, content_words, follow, has_word, kind1, kind2,  # noqa: E402,F401
                        kind3, norm, same_forms, short_label, stem, stem_match, strict_cases)
from word_sources import (REPO, REVIEW_UK, _unquote, installed_rows, pair, parse_data, read_review,  # noqa: E402,F401
                          review_rows, template_term)

# Kind-1 cases that are right as they are (the context differs): (module, djb2 of the normalised English) ->
# why. Hashes only, never the English. --strict ignores them.
ALLOW = {}


# ── Report ──────────────────────────────────────────────────────────────────────────────────────────────

def _arr(mod):
    import copy_scan as C
    from drift_sources import MODULES
    return MODULES.get(mod, (mod,))[0] not in C.ALLOWED


def _name(p, english):
    if english or not _arr(p.module):
        return repr(p.en[:70])
    return p.key if p.key else H.key(p.en)


def _uk(s):
    s = s.replace("\n", "\\n")
    return repr(s if len(s) <= 70 else s[:67] + "...")


def report(pairs, entries, top=15, english=False, out=print, ui=False):
    k1, k2, k3 = kind1(pairs, ALLOW), kind2(pairs, entries), kind3(pairs, entries, ui)
    by_id = {e["id"]: e for e in entries}
    show = lambda xs: xs if not top else xs[:top]  # noqa: E731
    words1, forms1 = strict_cases(k1), [c for c in k1 if c[5]]
    out(f"kind 1 (one module, one English, 2+ Ukrainian): {len(words1)} with other words, {len(forms1)} with "
        f"other forms only (case, ending, short form; listed with --top 0)"
        + (f", {len(k1) - len(words1) - len(forms1)} in ALLOW" if len(k1) > len(words1) + len(forms1) else ""))
    for score, mod, h, variants, allowed, forms in show([c for c in k1 if top == 0 or not c[5]]):
        any_p = next(iter(variants.values()))[0]
        out(f"  {mod} h:{h} {_name(any_p, english) if not _arr(mod) or english else ''}".rstrip()
            + (" [ALLOW]" if allowed else "") + (" [forms]" if forms else ""))
        for uk, ps in sorted(variants.items(), key=lambda v: -len(v[1])):
            out(f"      {len(ps)}x {_uk(ps[0].uk)}  " + ", ".join(_name(p, english) for p in ps[:4])
                + (" ..." if len(ps) > 4 else ""))
    out(f"kind 2 (short label, different Ukrainian across modules or the glossary): {len(k2)} cases")
    for score, en, variants, meanings in show(k2):
        mods = {m.split()[0] for ms in variants.values() for m in ms}
        allowed_en = english or all(m == "glossary" or not _arr(m) for m in mods)
        name = repr(en) if allowed_en else "h:" + H.djb2(norm(en))
        out(f"  {name}" + (f"  (glossary meanings: {', '.join(meanings)})" if len(meanings) > 1 else ""))
        for uk, places in sorted(variants.items(), key=lambda v: -len(v[1])):
            out(f"      {uk!r}: {', '.join(sorted(places))}")
    total3 = sum(len(v) for v in k3.values())
    out(f"kind 3 (glossary term in a longer English, its word not in our Ukrainian): {total3} texts in "
        f"{len(k3)} module/term pairs")
    for (mod, gid), ps in show(sorted(k3.items(), key=lambda kv: (-len(kv[1]), kv[0]))):
        e = by_id[gid]
        out(f"  {mod} {gid} {' / '.join(e['en'])!r} = {e['uk']!r}: {len(ps)} text(s): "
            + ", ".join(_name(p, english) for p in ps[:5]) + (" ..." if len(ps) > 5 else ""))
    return k1, k2, k3


# ── Follow: the failing check (lesson 79) ───────────────────────────────────────────────────────────────

def _sources():
    """{module without UADD_: (its generators, the git-ignored review path they build from, or None)}."""
    import modules
    out = {}
    for f, _, _, gens, _ in modules.rows():
        texts = [(HERE / g).read_text(encoding="utf-8") for g in gens]
        found = [m.group(1) for t in texts for m in [re.search(r'"local" / "([^"]+)"', t)] if m]
        out[f[5:]] = (gens, "local/" + found[0] if found else None)
    return out


@functools.lru_cache(maxsize=None)
def _lines(path):
    return path.read_text(encoding="utf-8", errors="replace").splitlines()


def review_files(review, uk):
    """The files under the review path whose lines hold our Ukrainian (the place to fix it)."""
    path = REPO / review
    files = sorted(path.rglob("*.txt")) if path.is_dir() else [path] if path.is_file() else []
    return [f.relative_to(REPO).as_posix() for f in files if any(uk in line for line in _lines(f))]


def follow_lines(got, allow, english=False):
    """(fails, stale entries, lines): the follow check's cases by module, where to fix each."""
    fails, used = follow(got["pairs"], got["entries"], allow)
    stale = sorted(k for k in allow if k not in used and k[0] in got["read"])
    src, by_mod = _sources(), collections.defaultdict(list)
    for f in fails:
        by_mod[f.module].append(f)
    out = [f"follow: {len(fails)} case(s) in {len(by_mod)} module(s)" + "".join(
        f", {m} {len(v)}" for m, v in sorted(by_mod.items(), key=lambda kv: (-len(kv[1]), kv[0])))]
    for mod in sorted(by_mod):
        gens, review = src.get(mod, ([], None))
        edit = (f"{review} (then tools/{gens[0]} build: a fix in data alone is undone by the next build)" if review
                else f"the data, made by tools/{' '.join(gens)}" if gens else f"UADD_{mod}/*.lua")
        out.append(f"UADD_{mod}: {len(by_mod[mod])} case(s); edit {edit}")
        for f in sorted(by_mod[mod], key=lambda f: (f.rule, f.uk, f.h)):
            p = f.pairs[0]
            en = f" {p.en!r}" if english or not _arr(p.module) else ""
            out.append(f"  h:{f.h} {p.key or H.key(p.en)}{en}: {_uk(p.uk)} -> {f.wanted!r} ({f.rule}) {p.where}"
                       + (f" +{len(f.pairs) - 1} more" if len(f.pairs) > 1 else ""))
            files = review_files(review, p.uk) if review else []
            if files:
                out.append("      review: " + ", ".join(files[:3]) + (" ..." if len(files) > 3 else ""))
    out += [f"stale (case gone; delete it from tools/word_allow.py): {k}" for k in stale]
    out += ["NOT CHECKED: " + s for s in got["skipped"]] + ["FAIL: " + b for b in got["broken"]]
    return fails, stale, out


def follow_run(got, english=False):
    from word_allow import ALLOW
    fails, stale, lines = follow_lines(got, ALLOW, english)
    print("\n".join(lines))
    return 1 if fails or stale or got["broken"] else 0


def file_lines(got, mod, path, allow, gloss=None):
    """(cases, lines): the follow check of one translator's draft or review file (EN:/UA: lines, # lines or not)
    against the glossary and every module's words in got. Only the file's own rows are reported, each by its
    line, the term, the word wanted and the row's Ukrainian, so its translator can fix it alone."""
    mod = mod if mod.startswith("UADD_") else "UADD_" + mod
    path = Path(path)
    gloss = gloss if gloss is not None else {e["id"]: e["uk"] for e in got["entries"]}
    where = path.name
    mine = [p._replace(where=where) for p in pair(mod, read_review(path, gloss), {}, {})]
    fails, _ = follow(got["pairs"] + mine, got["entries"], allow)
    ua_at = {}
    for n, line in enumerate(path.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
        m = REVIEW_UK.match(line)
        if m:
            ua_at.setdefault(_unquote(m.group(1), gloss), n)
    cases = []
    for f in fails:
        for p in f.pairs:
            if p.where == where and p.module == mod:
                cases.append((ua_at.get(p.uk, 0), f.en, f.wanted, f.rule, p.uk))
    cases.sort()
    out = [f"{where}: {len(cases)} case(s) of {len(mine)} row(s) with Ukrainian"
           + ("" if not cases else "; change the row's UA to a form of our word, or say why the meaning differs")]
    out += [f"  line {n}: term {en!r} -> our word {wanted!r} ({rule}); the row has {_uk(uk)}"
            for n, en, wanted, rule, uk in cases]
    return cases, out


def read_all(mods=None, source="installed"):
    """{pairs, entries, stats, notes, read, skipped, broken}: every module's pairs. skipped: modules whose addon is
    not installed and that have no review file (named, never a pass); broken: an extractor that failed."""
    import glossary
    from drift_sources import MODULES
    g = glossary.Glossary(REPO)
    gloss = {gid: e["uk"] for gid, e in g.entries.items()}
    mods = [m if m.startswith("UADD_") else "UADD_" + m for m in mods or MODULES]
    rows, notes = installed_rows(mods) if source == "installed" else ({}, [])
    got = {"pairs": [], "entries": list(g.entries.values()), "stats": [], "notes": notes, "read": [],
           "skipped": [], "broken": [n for n in notes if not n.endswith("not installed")]}
    for mod in mods:
        src = rows.get(mod)
        if src is None:
            src = review_rows(mod, gloss)
            if not src:
                got["skipped"].append(f"{mod}: {MODULES.get(mod, (mod,))[0]} not installed, no review file")
                continue
        terms, alias = parse_data(sorted((REPO / mod).rglob("*.lua")), gloss)
        ps = pair(mod, src, terms, alias)
        if not ps:
            got["broken"].append(f"{mod}: {len(src)} texts read, none paired with our Ukrainian")
        got["stats"].append(f"{mod[5:]} {len(ps)}/{len(src)}")
        got["read"].append(mod[5:])
        got["pairs"] += ps
    return got


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--strict", action="store_true")
    ap.add_argument("--follow", action="store_true", help="the failing check of lesson 79, by module")
    ap.add_argument("--module", action="append")
    ap.add_argument("--top", type=int, default=15)
    ap.add_argument("--english", action="store_true")
    ap.add_argument("--source", choices=("installed", "review"), default="installed")
    ap.add_argument("--ui", action="store_true", help="kind 3 also for the ui.* glossary words")
    ap.add_argument("--file", help="with --follow and one --module: check only this draft or review file")
    a = ap.parse_args(argv)
    if a.follow and (a.strict or a.ui or a.top != 15):
        ap.error("--follow takes only --module, --english, --source and --file")   # lesson 69
    if a.file:
        if not a.follow or len(a.module or []) != 1:
            ap.error("--file needs --follow and exactly one --module")
        if not Path(a.file).is_file():
            ap.error(f"--file: no such file: {a.file}")
        from word_allow import ALLOW as allow
        cases, lines = file_lines(read_all(None, a.source), a.module[0], a.file, allow)
        print("\n".join(lines))
        return 1 if cases else 0
    got = read_all(a.module, a.source)
    print("paired (texts with our Ukrainian / texts read): " + ", ".join(got["stats"]))
    for n in got["notes"]:
        print("note: " + n)
    if a.follow:
        return follow_run(got, a.english)
    k1, _, _ = report(got["pairs"], got["entries"], a.top, a.english, ui=a.ui)
    return 1 if a.strict and strict_cases(k1) else 0


if __name__ == "__main__":
    sys.exit(main())
