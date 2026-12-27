"""What of BetterBlizzFrames the Forever game can show, for tools/coverage_src.py (group: one addon, many editions).

The addon ships a folder per game edition and one locale table for all of them, so a plain scan lists texts of the
other editions. Here, per text:
  global   read only from the files its Forever TOC loads (scan_addon.scan's `toc`)
  locale   every key of the table, with a mark in `where`:
             no mark    a loaded file reads it (tools/bbf_source.py's own reader), or has it as a string (named): it
                        needs a row of ours, else it is a GAP
             NEWSFILE   it stands only in the "what changed" blocks (bbf_rules.NEWS, lesson 43)
             UNREAD     no file the Forever TOC loads has the key: only another edition's code, or none, reads it
So a new key an update draws is a GAP at once, and an UNREAD one becomes a GAP on the day a loaded file reads it.
Test: python3 -m unittest tools.test_coverage_bbf
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bbf_rules as R  # noqa: E402
import bbf_source as S  # noqa: E402
import luatok  # noqa: E402
from bbf_reader import Reader  # noqa: E402

FOLDER, TOC = S.FOLDER, S.TOC
# game globals whose text our module looks up by its English where the addon draws it (popup buttons, menu headings):
# the global -> its English
SAYS = {"YES": "Yes", "NO": "No", "FACTION_ALLIANCE": "Alliance", "FACTION_HORDE": "Horde"}


def named(addon):
    """(strings, strings in news) of the loaded files' code that can be a locale key, outside and inside the news
    blocks: a whole string (not a piece of a glued one) with "_" in it anywhere, any other only in a file that reads
    L by a variable ("On" is a frame's or a saved value's name elsewhere)."""
    out, news = set(), set()
    for f in S.files(addon):
        lines, rd = S.lines_of(addon, f), Reader(Path(addon) / f)
        blocks = [b for b in (S.block(lines, start) for nf, start in R.NEWS if nf == f) if b]
        by_var = any(key is None and pattern is None for key, pattern, *_ in rd.reads)
        for i, (kind, v, line) in enumerate(rd.t):
            if kind == luatok.STR and (by_var or "_" in v) and not (rd.glue(i - 1, -1) or rd.glue(i + 1, 1)):
                (news if any(a <= line <= b for a, b in blocks) else out).add(v)
    return out, news


def mark(root, rows):
    """coverage_src's rows (kind, key, English, where) of this addon, marked as the header says."""
    read = S.places(root, S.locale(root))[0]
    words, news = named(root)
    out = []
    for kind, key, en, where in rows:
        if kind == "global":
            en = SAYS.get(key)
        elif kind == "locale" and key in read:
            _g, f, line = read[key][0][:3]
            where = "%s:%d" % (f, line)
        elif kind == "locale" and key not in words:
            where += " NEWSFILE" if key in news else " UNREAD"
        out.append((kind, key, en, where))
    return out
