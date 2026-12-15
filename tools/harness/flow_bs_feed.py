"""Part of flow_bs.py: the stand-in's feed (Lua code) built from the installed BugSack. Keys only here; the English
never reaches a tracked file."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import bs_source as G  # noqa: E402
from hashtext import djb2  # noqa: E402

ROLES = {"today": "0e2d9ee6", "nobugs": "60fc61d4", "loc": "71531c39", "sent": "3034da1b", "pop": "45e5f276",
         "send": "7c8c4f2f", "filtered": "47e42d96"}
WORD = "0f6321ef"


def _q(s):
    """A Lua string literal (every byte outside plain ASCII as a decimal escape)."""
    return '"' + "".join(chr(b) if 32 <= b < 127 and b not in (34, 92) else "\\%d" % b
                         for b in s.encode("utf-8")) + '"'


def _list(keys):
    return "{" + ",".join(_q(k) for k in keys) + "}"


def feed():
    """The stand-in's feed (Lua code): its locale table and which key each part of its window shows."""
    a = G.addon_dir()
    en = G.english(a)
    used, words = G.uses(a)
    by_hash = {}
    for k, v in en.items():
        by_hash.setdefault(djb2(v), k)
    role = {r: by_hash[h] for r, h in ROLES.items()}
    roles = set(role.values())
    win, tips = [], []
    for key, kind, f, _ in used:
        if f == "sack.lua" and kind == "window" and key not in roles and key not in win and key in en:
            win.append(key)
        if f == "sack.lua" and kind == "tip" and key in en:
            tips.append(key)
    # Since 12.1.13: no filter label and no session label tooltip (its two lines gone); the send popup's texts are
    # in its window file now (roles pop and filtered).
    assert len(win) == 7 and len(tips) == 3, (len(win), len(tips))
    lines = {}
    for key, kind, f, line in used:
        if f == "config.lua" and kind in ("option", "tip") and key in en:
            lines.setdefault(line, []).append((kind, key))
    opts = [(v[0][1], v[1][1]) for _, v in sorted(lines.items()) if len(v) >= 2 and v[0][0] == "option"
            and v[1][0] == "tip"]
    rows = [v[0][1] for _, v in sorted(lines.items()) if len(v) == 1 and v[0][0] == "option"]
    assert len(opts) == 7 and len(rows) == 2, (len(opts), len(rows))
    word = words[0][0]
    assert djb2(word) == WORD
    body = ",".join("[%s]=%s" % (_q(k), _q(v)) for k, v in en.items())
    return ("BugSackStandInFeed = { L = {%s}, role = {%s}, win = { buttons = %s, tabs = %s }, "
            "tips = { send = %s, wipe = %s }, opts = {%s}, rows = %s, word = %s }") % (
        body, ",".join("%s=%s" % (r, _q(k)) for r, k in role.items()), _list(win[0:4]),
        _list(win[4:7]), _q(tips[0]), _list(tips[1:3]), ",".join(_list(p) for p in opts), _list(rows), _q(word))
