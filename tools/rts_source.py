"""Reads Road to Sixty's texts for UADD_RoadToSixty: a thin config over tools/lua_literals.py.

Road to Sixty is all rights reserved: nothing here names its English. v1 scope only (design section 12): the map
window, the History and Characters panel, the options, the minimap tooltip, the Stats screen, the prints and the
popups. Left out and English: the later parts (gear screens, friends, the pops, the per-kind journal lines),
diagnostics, the friends channel protocol, machine keys, and its What's New (lesson 43, tools/news_texts.py): the
frame, its entries (WhatsNewData.lua, never read) and its changelog print. WhatsNew.lua is read only for its /rts
help line (a Command line, shown with the other commands) and for texts it shares with another file.
`python3 tools/rts_source.py all` prints every literal of those files and why it is left out (for a look,
never into a tracked file); with no argument it prints the rows.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import lua_literals as LL  # noqa: E402
import news_texts as N  # noqa: E402
import rts_rules as R  # noqa: E402

FOLDER, TOC = "RoadToSixty", "RoadToSixty.toc"
# The v1 files in TOC order. Journal and FriendsPanel only inside INCLUDE.
# PeopleTip.lua (1.24.0, another player's tooltip) first: its glued rows' shared pieces (a space, a colour's end) are
# then placed at its lines, so those rows land in its batch.
V1 = ["PeopleTip.lua", "Core.lua", "Map.lua", "Panel.lua", "Options.lua", "MinimapButton.lua", "WhatsNew.lua", "Screens.lua",
      "Style.lua", "StatsScreen.lua", "Range.lua", "RangeBar.lua", "LevelShot.lua", "Journal.lua", "LevelChat.lua",
      "FriendsPanel.lua", "Parties.lua", "Deaths.lua", "Gathering.lua", "GearScreen.lua", "SocialScreen.lua",
      "Friends.lua", "Health.lua", "Recorder.lua"]
# Line ranges (first, last) left out: later parts, diagnostics, game globals, the sync lines. Line numbers of
# Road to Sixty 1.21.0 (2026-12-02).
EXCLUDE = {
    "Core.lua": [(160, 192), (393, 414)],       # error prints (diagnostics); the moved-journey login print
    "Map.lua": [(1074, 1080), (2728, 2745)],    # the line merge's diagnostics; performance diagnostics
    # per-kind lines (later), but the travel, level and death ones (2026-12-01, the owner's shots:
    # UADD_RoadToSixty/Journal.lua reads them) and the flight's title; the History filter labels are ours
    "Panel.lua": [(524, 530), (532, 565), (569, 571), (573, 575), (577, 690)],
    "Options.lua": [(176, 192)],                # diagnostics line
    "Style.lua": [(150, 180)],                  # journal kind keys
    "StatsScreen.lua": [(680, 705)],            # equipment slot names (game globals)
}
INCLUDE = {"Journal.lua": [(761, 783)],                                     # /rts stats
           # the remove-friend popup and the panel's help; the friend rows, the add box, the auto sync label and
           # its button's tooltip (2026-12-02, the owner's shots and /uadd missed)
           "FriendsPanel.lua": [(15, 30), (46, 200), (242, 252)],
           # History's group, death and gather lines (Journal.lua of the module reads them); the Gear screen's tab;
           # a gear bar's tooltip: its when, source and worn lines (2026-12-02, /uadd missed; Tips.lua reads them);
           # the Gear screen itself: slot names, stats, chart marks, buttons (2026-12-02, the owner's shots)
           "Parties.lua": [(258, 302)], "Deaths.lua": [(150, 165)], "Gathering.lua": [(70, 70), (335, 353)],
           # only the /rts help line (an ns.Command description) of friend, sync, autosync; check; where
           # (2026-12-02: the help lines whose files were out of scope)
           "Friends.lua": [(1385, 1385), (1389, 1389), (1394, 1394)], "Health.lua": [(16, 16)],
           "Recorder.lua": [(567, 567)],
           "GearScreen.lua": [(68, 73), (302, 337), (378, 419), (505, 600), (890, 940), (1230, 1255),
                              (1445, 1530), (1575, 1580), (1686, 1686)],
           # 1.23.1 (2026-12-05): the range bar's end buttons (a head before a date, a level or a none)
           "RangeBar.lua": [(117, 117)],
           # 1.23.1 (2026-12-05), the Social screen: the summary cells and their dates and compare lines; a death
           # row's cause; a gift row; Lately's title, hint and empty texts; Instances' title, section heads and
           # empty text; a person card's tile labels and notes; a run row's level head; the tab. Left out (English):
           # the compare line with its coloured slot, the counts the code makes plural with an English plural
           # letter, durations in English units, lines with a game name (zone, run, quest, rare, race, class) or a
           # name in its class colour, and its date formats.
           "SocialScreen.lua": [(105, 108), (159, 160), (169, 171), (520, 521), (533, 533), (557, 557),
                                (564, 564), (584, 584), (611, 613), (761, 764), (776, 776), (803, 804),
                                (888, 888), (973, 978), (1016, 1016), (1051, 1051), (1202, 1202)]}
# Literals lua_literals.py takes for keys, but the addon shows them (by hash): kept anyway.
SHOWN = {"Code.678b1b88",                       # FriendsPanel: the auto sync label
         # StatsScreen's Life page headers (2026-12-03, the owner's shots): professions, reputation, guild, duels
         "Code.f741ddc0", "Code.12fc61f0", "Code.0d33a8ba", "Code.0cfd4e42",
         # 1.23.1 (2026-12-05): two days with a short word between (the Social and Stats summaries); its slots are
         # values (rts_rules2.SORTS), so a line with other English in them stays English
         "Code.88b5f338",
         # 1.24.0, PeopleTip.lua: the list's word for a single time (UADD_RoadToSixty/People.lua reads the list)
         "Code.7c9bceaa"}
# Lines the code glues as head .. <character's name> .. tail (lesson 7: a JOINED recipe): each pair gives one row more,
# the two pieces' English around a %s (sort f in rts_rules2.SORTS), so the whole line is ours with the name kept as
# it is (Words.lua NameSlot); the pieces side by side would read badly. (head key, tail key) -> the joined key.
JOINED = {("Code.b24711ef", "Code.9a7ab82b"): "Code.1ec1348d",     # Panel: the character row's hint
          ("Code.9551d73b", "Code.6713713c"): "Code.1ac8a0ea",     # Panel: a character not shared yet
          ("Code.7e0fad59", "Code.9a7ab82b"): "Code.3ea43ef7"}     # Map: the banner's back tooltip
# Lines a gear bar's tooltip glues from pieces (GearScreen.lua SourceText): each a row of its own, its parts' English
# in order, "%s" where the code puts a name, a title or a number; so the whole line is one sentence of ours and no
# piece with an edge space needs a row (STAY in rts_rules2). key -> parts (piece keys and "%s"); the sort of each
# slot is in rts_rules2.SORTS; UADD_RoadToSixty/Tips.lua reads the n ones.
GLUED = {
    "Code.766b0b86": ("Code.a3b91ace", "%s"),                    # a drop: by an NPC (n)
    "Code.6ceebeed": ("Code.a3b91ace", "Code.0eedb384"),         # a drop: its stand-in for no name
    "Code.774e93da": ("Code.afb67e22", "%s"),                    # bought: from an NPC (n)
    "Code.fcb73071": ("Code.afb67e22", "Code.ba8efa54"),         # bought: its stand-in
    "Code.6df1560c": ("Code.f1ff0bd4", "%s"),                    # traded: by a player (f)
    "Code.fde805b2": ("Code.f1ff0bd4", "Code.bd30d0a3"),         # traded: its stand-in
    "Code.0059d024": ("Code.e3521fec", "%s"),                    # mailed: by a player (f)
    "Code.17cd1ee2": ("Code.e3521fec", "Code.a3033ddb"),         # mailed: its stand-in
    "Code.4c397a02": ("Code.8ce1ba4a", "%s"),                    # enchanted: by a player (f)
    "Code.ec7cd32e": ("Code.7382e9dc", "Code.005971df", "%s"),   # a quest reward: its title (n)
    "Code.1fffdcc0": ("Code.7382e9dc", "Code.005971df", "Code.17f48157", "%s"),   # a quest reward: its number (v)
    # 1.21.0, 2026-12-02: the friends panel's help (two literals, one text); a friend row's sync tooltip head with
    # the friend's name (f); the Gear screen's stat labels, each with a colon glued on
    "Code.a4aeecac": ("Code.004f1c89", "Code.90343c28"),
    "Code.1b1ee25a": ("Code.0e212ca2", "%s"),
    "Code.c93e01b9": ("Code.72b44d9f", "Code.0002b5df"), "Code.82831d02": ("Code.ecaea3c8", "Code.0002b5df"),
    "Code.e769d029": ("Code.9a680e0f", "Code.0002b5df"), "Code.4ce05f19": ("Code.f2d07eff", "Code.0002b5df"),
    # the Gear screen's paperdoll head before its when (a level, a week at the cap); the chart's marks before a number
    "Code.516ba2db": ("Code.0b87d67a", "Code.a0d33c66"), "Code.d770a0ad": ("Code.0b87d67a", "Code.08bce918"),
    "Code.0d9f887f": ("Code.0b880587", "%s"), "Code.b77ea842": ("Code.7c86588a", "%s"),
    # 1.23.1: the Social screen's death row, its cause glued to the killer's level (a value)
    "Code.facfab9e": ("Code.369ba4e2", "Code.9c2ce381"),
    # 1.24.0, PeopleTip.lua (UADD_RoadToSixty/People.lua): another player's tooltip, a head and its list in one colour
    # (t: the list, read part by part); the list's counts (v): times, and a dungeon and a raid run with the English
    # plural letter the code adds after them (People.lua takes it off)
    "Code.e585be8a": ("Code.debda8e4", "%s", "Code.00597ab3"),
    "Code.dc16df9d": ("Code.f8bb3877", "%s", "Code.00597ab3"),
    "Code.88b3f8bf": ("%s", "Code.5af2a447"),
    "Code.d202446d": ("%s", "Code.0002b5c5", "Code.2e6ba935"),
    "Code.ee51da92": ("%s", "Code.0002b5c5", "Code.d7e7d85a"),
}
# GLUED rows whose pieces are templates themselves (their own %d slots go into the row).
GLUED_FORMATS = {"Code.516ba2db", "Code.d770a0ad", "Code.facfab9e"}


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def wanted(f, line):
    inc = INCLUDE.get(f)
    if inc is not None and not any(a <= line <= b for a, b in inc):
        return False
    return not any(a <= line <= b for a, b in EXCLUDE.get(f, []))


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why, helps, seen = {}, {}, set(), {}
    for f in V1:
        if not (addon / f).is_file():
            continue
        for en, line, left, ctx in LL.literals(addon / f):
            key = "Code." + H.djb2(en)
            if not wanted(f, line):
                reason = "outside v1"
            else:
                seen.setdefault(key, (en, R.batch_of(f), [(f, line)]))
                kept, reason = ((True, "") if key in SHOWN and key not in R.STAY else
                                (False, left.split(" ")[0]) if left else R.keep(key, en, ctx))
                if kept:
                    if N.is_news(f) and ctx == "Command":
                        helps.add(key)           # a /rts help line that opens the news: ours, like the others
                    if key in found:
                        found[key][3].append((f, line))
                    else:
                        found[key] = [key, en, R.batch_of(f), [(f, line)], R.note(key, f, ctx)]
                    continue
            why[reason] = why.get(reason, 0) + 1
    rows = [r for r in found.values() if r[0] in helps or not N.news_only(r[3])]
    if len(rows) < len(found):
        why["news (What's New)"] = len(found) - len(rows)
    rows += joined(found, why) + glued(seen, why)
    return R.split(sorted(rows, key=lambda r: r[2])), why


def glued(seen, why):
    """A row per GLUED recipe whose pieces are all in v1 scope (kept or not): their English in order, at the first
    piece's place."""
    out = []
    for key, parts in GLUED.items():
        pieces = [p for p in parts if p != "%s"]
        if any(p not in seen for p in pieces):
            why["glued: a piece gone"] = why.get("glued: a piece gone", 0) + 1
            continue
        en = "".join("%s" if p == "%s" else seen[p][0] for p in parts)
        if (key not in GLUED_FORMATS and any("%" in seen[p][0] for p in pieces)) or "Code." + H.djb2(en) != key:
            why["glued: a piece changed"] = why.get("glued: a piece changed", 0) + 1
            continue
        first = seen[pieces[0]]
        out.append([key, en, first[1], list(first[2]), R.NOTES.get(key) or "glued in code from pieces: one line"])
    return out


def joined(found, why):
    """A row per JOINED pair whose pieces are both found: head + "%s" + tail, at the head's places."""
    out = []
    for (h, t), key in JOINED.items():
        if h not in found or t not in found:
            why["joined: a piece gone"] = why.get("joined: a piece gone", 0) + 1
            continue
        en = found[h][1] + "%s" + found[t][1]
        if "%" in found[h][1] + found[t][1] or "Code." + H.djb2(en) != key:
            why["joined: a piece changed"] = why.get("joined: a piece changed", 0) + 1
            continue
        out.append([key, en, found[h][2], list(found[h][3]), "joined in code: head, a character's name, tail"])
    return out


if __name__ == "__main__":
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    if len(sys.argv) > 1 and sys.argv[1] == "all":
        for f in V1:
            for en, line, left, ctx in LL.literals(a / f):
                print(f, line, H.djb2(en), left or ("KEEP" if wanted(f, line) else "outside"), ctx, repr(en)[:90])
    else:
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], repr(r[1])[:80], r[3][:2], r[4][:40])
        print(w)
