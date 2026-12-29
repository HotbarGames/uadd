"""Every module's line-by-line tooltip hook keeps its answers by text, or says why not (docs/LESSONS6.md, lesson 53).

A refilled tooltip (a hovered bag item, about 5 fills a second) asks each hook again for every line. U.TipLines
with `memo` (UADD/Lines.lua, U.MemoMaybe) and Mastercraft's own U.TextMemo answer a line seen before at once.
This static check reads every module Lua (UADD_*/**/*.lua, comments left out):
  * each U.TipLines({...}) call passes `memo =`;
  * each file that hooks a tooltip line by line (hooksecurefunc(tip, "AddLine" / "AddDoubleLine")) uses
    U.TextMemo or U.MemoMaybe;
  * else the file is in EXEMPT with its reason; an EXEMPT file that needs no entry any more fails too.
The whole hover's cost (all modules, cold and warm, missed off and on) is bounded in tools/test_tip_switch.py.
Mutants: `memo` cut from a module (in memory, the file on disk unchanged), a new call without it, an EXEMPT entry
dropped or a stale one added: each makes the check fail.

python3 -m unittest tools.test_tip_memo_all
"""
import os
import re
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import wip  # noqa: E402 - a module another session is still writing is skipped (never under CI=true)

# Files with a line-by-line tooltip hook and no kept answers, on purpose.
EXEMPT = {
    "UADD_DeleteCheapestItem/Module.lua":
        "its Maybe reads only the tooltip's owner (lesson 12), never the words: kept by text, a line of another "
        "owner's tooltip would get Translate (flow_dci step 4 fails with memo, 2026-11-30)",
    "UADD_LootTriage/Module.lua":
        "its Maybe reads the tooltip's line count and its run of lines and updates them on every call: the same "
        "text means another thing in another place (flow_lt step 3 fails with memo, 2026-11-30)",
    "UADD_RoadToSixty/Chat.lua":
        "its words' gate is kept by text (U.MemoMaybe in the file), but its Maybe also reads the tooltip's owner "
        "(MapName: a game name alone in its map window's tooltip): kept by text, a zone seen first on another "
        "tooltip would stay English on the map, or one seen on the map would be tried on every other tooltip",
    "UADD_LiminalPassage/Chat.lua":
        "its Maybe also reads the tooltip's owner (RowTitle: a line equal to the hovered row's title, a game name): "
        "kept by text, a zone name once seen on a row would be tried on every other tooltip, or one seen elsewhere "
        "first would stay English on the row",
    "UADD_ShortestPathForever/Chat.lua":
        "its words' gate is kept by text (U.MemoMaybe in the file), but its Maybe also reads the tooltip's owner (Pin: "
        "a game name alone on one of its map pins): kept by text, a town seen first on another tooltip would stay "
        "English on the pin, or one seen on a pin would be tried on every other tooltip",
    "UADD_Scrap/Tips.lua":
        "its Maybe is only the tooltip's owner (one flag, set at SetOwner: Scrap's own rows and buttons) and then a "
        "table look-up: kept by text, a line seen first on another tooltip would stay English on Scrap's",
}

MENTION = re.compile(r"TipLines")
DEFINED = re.compile(r"function\s+[\w.:]*TipLines|TipLines\s*=\s*function")
OPEN = re.compile(r"[\"']?\]?\s*([({])")             # U.TipLines( / U.TipLines{ / U["TipLines"](
HOOKCALL = re.compile(r"\bhooksecurefunc\s*\(")
LINE = re.compile(r"[\"'](AddLine|AddDoubleLine)[\"']")
ASSIGN = re.compile(r"\.(AddLine|AddDoubleLine)\s*=(?!=)")
OTHER = re.compile(r"\b(OnTooltipSetItem|TooltipDataProcessor)\b")
KEPT = re.compile(r"\b(TextMemo|MemoMaybe)\s*\(")
MEMO = re.compile(r"\bmemo\s*=(?!=)(?!\s*(nil|false)\b)")
COMMENT = re.compile(r"--\[(=*)\[.*?\]\1\]|--[^\n]*", re.S)


def modules():
    out = []
    for d in sorted(os.listdir(REPO)):
        if not d.startswith("UADD_") or not os.path.isdir(os.path.join(REPO, d)) or d not in wip.skip([d], "test_tip_memo_all"):
            continue
        for root, _, files in os.walk(os.path.join(REPO, d)):
            for f in sorted(files):
                if f.endswith(".lua"):
                    out.append(os.path.relpath(os.path.join(root, f), REPO).replace(os.sep, "/"))
    return out


def disk(rel):
    with open(os.path.join(REPO, rel), encoding="utf-8") as f:
        return f.read()


def Args(src, start):
    """The text between the call's ( at start and its matching ), strings skipped."""
    depth, i, q = 0, start, None
    while i < len(src):
        c = src[i]
        if q:
            if c == "\\":
                i += 1
            elif c == q:
                q = None
        elif c in "\"'":
            q = c
        elif c in "({":
            depth += 1
        elif c in ")}":
            depth -= 1
            if depth == 0:
                return src[start:i + 1]
        i += 1
    return src[start:]


def Split(args):
    """The top-level arguments of Args()'s text, as strings."""
    out, depth, q, cur, i = [], 0, None, "", 1
    body = args[1:-1]
    for i, c in enumerate(body):
        if q:
            cur += c
            if c == q and body[i - 1] != "\\":
                q = None
        elif c in "\"'":
            q, cur = c, cur + c
        elif c in "({":
            depth, cur = depth + 1, cur + c
        elif c in ")}":
            depth, cur = depth - 1, cur + c
        elif c == "," and depth == 0:
            out.append(cur.strip())
            cur = ""
        else:
            cur += c
    out.append(cur.strip())
    return out


def scan(src):
    """(found kinds, gap texts) of one file's source, comments already cut."""
    found, gaps = [], []
    for m in MENTION.finditer(src):
        if DEFINED.search(src[max(0, m.start() - 40):m.end() + 20]):
            continue
        found.append("TipLines")
        o = OPEN.match(src, m.end())
        if not o:
            gaps.append("TipLines alias or odd use (not a call)")
        elif not MEMO.search(Args(src, o.start(1))):
            gaps.append("TipLines without memo")
    hooks = set()
    for m in HOOKCALL.finditer(src):
        a = Split(Args(src, m.end() - 1))
        if len(a) >= 2:
            lit = LINE.fullmatch(a[1])
            if lit:
                hooks.add(lit.group(1))
            elif len(a) >= 3 and re.search("tip", a[0], re.I) and not re.fullmatch(r"[\"'][^\"']*[\"']", a[1]):
                hooks.add("method in a variable")
    hooks.update(m.group(1) for m in ASSIGN.finditer(src))
    hooks.update(m.group(1) for m in OTHER.finditer(src))
    if hooks:
        found.append("hook")
        if not KEPT.search(src):
            gaps.append("line hook (%s) without U.TextMemo" % ", ".join(sorted(hooks)))
    return found, gaps


def sites(read=disk):
    """{file: [kind, ...]} of every line-by-line tooltip hook site, and its list of sites with no kept answers."""
    found, gaps = {}, {}
    for rel in modules():
        f, g = scan(COMMENT.sub("", read(rel)))
        if f:
            found[rel] = f
        if g:
            gaps[rel] = g
    return found, gaps


def problems(read=disk, exempt=None):
    exempt = EXEMPT if exempt is None else exempt
    _, gaps = sites(read)
    out = ["%s: %s, and not in EXEMPT" % (f, "; ".join(k)) for f, k in sorted(gaps.items()) if f not in exempt]
    out += ["%s: in EXEMPT, but needs no entry (remove it)" % f for f in sorted(exempt) if f not in gaps]
    return out


def cut(rel, old, new):
    """A reader with one file changed in memory; the old text must be there."""
    def read(r):
        s = disk(r)
        if r != rel:
            return s
        if old not in s:
            raise AssertionError("mutant: %r not in %s" % (old, rel))
        return s.replace(old, new, 1)
    return read


class Static(unittest.TestCase):
    def test_1_every_site_kept_or_exempt(self):
        self.assertEqual(problems(), [])

    def test_2_scan_sees_the_sites(self):
        found, _ = sites()
        calls = sum(k.count("TipLines") for k in found.values())
        self.assertGreaterEqual(calls, 6, found)          # OFA, R2S, TomTom, WT, DCI, LT
        for f in ("UADD_Mastercraft/Tooltip.lua", "UADD_Auctionator/Tooltip.lua"):
            self.assertIn("hook", found.get(f, []), f)
        self.assertFalse(any(f.startswith("UADD/") for f in found))

    def test_3_core_wraps_maybe(self):
        self.assertRegex(disk("UADD/Lines.lua"), r"U\.MemoMaybe\(o\.memo, Maybe\)")

    def test_4_reasons(self):
        for f, why in EXEMPT.items():
            self.assertTrue(os.path.isfile(os.path.join(REPO, f)), f)
            self.assertGreater(len(why), 40, f)


class Mutants(unittest.TestCase):
    def fails(self, read=disk, exempt=None, name=None):
        out = problems(read, exempt)
        self.assertTrue(out, "the check passed the mutant")
        if name:
            self.assertTrue(any(p.startswith(name) for p in out), out)

    def test_ofa_memo_cut(self):
        f = "UADD_OneForAll/Chat.lua"
        self.fails(cut(f, "memo = W,", ""), name=f)

    def test_r2s_exempt_dropped(self):
        f = "UADD_RoadToSixty/Chat.lua"
        self.fails(exempt={k: v for k, v in EXEMPT.items() if k != f}, name=f)

    def test_wt_memo_cut(self):
        f = "UADD_WhatsTraining/Module.lua"
        self.fails(cut(f, "memo = ns.Words, ", ""), name=f)

    def test_tomtom_memo_cut(self):
        f = "UADD_TomTom/Module.lua"
        self.fails(cut(f, "memo = ns.Words, ", ""), name=f)

    def test_memo_only_in_a_comment(self):
        f = "UADD_OneForAll/Chat.lua"
        self.fails(cut(f, "memo = W,", "-- memo = W,\n"), name=f)

    def test_mc_memo_cut(self):
        f = "UADD_Mastercraft/Tooltip.lua"
        self.fails(cut(f, "U.TextMemo()", "{}"), name=f)

    def test_new_call_without_memo(self):
        f = "UADD_TomTom/Module.lua"
        self.fails(cut(f, "ns.Tips = U.TipLines(",
                       'local more = U.TipLines({ tips = { "GameTooltip" }, words = ns.Words })\nns.Tips = U.TipLines('),
                   name=f)

    def test_dci_exempt_dropped(self):
        f = "UADD_DeleteCheapestItem/Module.lua"
        self.fails(exempt={k: v for k, v in EXEMPT.items() if k != f}, name=f)

    def test_lt_exempt_dropped(self):
        f = "UADD_LootTriage/Module.lua"
        self.fails(exempt={k: v for k, v in EXEMPT.items() if k != f}, name=f)

    def test_auc_memo_cut(self):                 # kept since 2026-12-10 (docs/LESSONS11.md, lesson 84 again)
        f = "UADD_Auctionator/Tooltip.lua"
        self.fails(cut(f, "UADD.TextMemo()", "{}"), name=f)

    def snippet(self, lua, want):
        f, g = scan(COMMENT.sub("", lua))
        self.assertTrue(g, "the scanner passed %r" % lua)
        self.assertTrue(any(want in x for x in g), g)

    def test_snippet_shapes(self):
        for lua, want in [
            ("local t = U.TipLines{ tips = {} }", "without memo"),
            ('local t = U["TipLines"]({ tips = {} })', "without memo"),
            ("local TL = U.TipLines\nlocal t = TL({})", "alias"),
            ("local t = U.TipLines({ memo = nil })", "without memo"),
            ("local t = U.TipLines({ memo = false })", "without memo"),
            ('hooksecurefunc(GetTip(a, b), "AddLine", f)', "AddLine"),
            ('hooksecurefunc(tip, m, f)', "variable"),
            ('local m = "AddLine"; hooksecurefunc(tip, m, f)', "variable"),
            ("tip.AddLine = function() end", "AddLine"),
            ("tip.AddDoubleLine = f", "AddDoubleLine"),
            ("GameTooltip:HookScript('OnTooltipSetItem', f)", "OnTooltipSetItem"),
            ("TooltipDataProcessor.AddTooltipPostCall(1, f)", "TooltipDataProcessor"),
        ]:
            self.snippet(lua, want)

    def test_snippet_clean(self):
        for lua in ["local t = U.TipLines({ memo = W })", "local t = U.TipLines{ memo = W }",
                    'hooksecurefunc(tip, "AddLine", f) local m = U.TextMemo()',
                    "function U.TipLines(o) end", 'hooksecurefunc("Foo", f)', 'hooksecurefunc(tip, "SetX", f)']:
            self.assertEqual(scan(COMMENT.sub("", lua))[1], [], lua)

    def test_stale_exempt(self):
        f = "UADD_OneForAll/Chat.lua"
        self.fails(exempt=dict(EXEMPT, **{f: "x"}), name=f)


if __name__ == "__main__":
    unittest.main()
