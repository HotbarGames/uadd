"""Name sites for tools/scan_addon.py: where a game name enters the addon's text (lesson 9)."""
import re

import scan_more
from scan_lua import STR

# Name APIs beyond scan_more.GAME: (kind, namespaces), and whole namespaces by the function's name.
NAME_MORE = {"GetItemSpell": ("spell", ("", "C_Item")), "GetItemNameByID": ("item", ("C_Item",)),
             "GetQuestLink": ("quest", ("",)), "GetItemLink": ("item", ("C_Item",))}
NAME_NS = {"C_Item": ("item", re.compile(r"Name|Info|Link")), "C_Spell": ("spell", re.compile(r"Name|Info|Link")),
           "C_QuestLog": ("quest", re.compile(r"Title|Info")), "C_Map": ("zone", re.compile(r"MapInfo|AreaInfo|Name"))}
SINK = re.compile(r"\b(SetText|SetFormattedText|AddLine|AddDoubleLine|SetTitle|SetHeaderText|format|print|tinsert|insert)\b")
LINK_BUILT = re.compile(r"\|H(item|quest|spell|enchant|achievement):")
SINK_LOOK = 40        # lines after an assignment to look for the variable in a sink


def name_api(full):
    """The kind of game name a call returns ("item", "zone", ...), or None."""
    last = re.findall(r"\w+", full)[-1]
    head = re.sub(r"[.:]?\w+$", "", full)
    spec = scan_more.GAME.get(last) or NAME_MORE.get(last)
    if spec and (head in spec[1] or (head == "" and "" in spec[1])):
        return spec[0]
    ns = NAME_NS.get(head)
    return ns[0] if ns and ns[1].search(last) else None


def sink_of(lines, line, api):
    """Where the result goes: a sink on the same line, else the first sink that reads a variable assigned from
    the call within SINK_LOOK lines ("name -> SetText @12"), else "kept" (returned or stored)."""
    src = lines[line - 1] if 0 < line <= len(lines) else ""
    after = src.split(api, 1)[0]
    m = SINK.search(src)
    if m and (m.start() < len(after) or not re.search(r"=\s*[^=]*$", after)):
        return "-> %s (same line)" % m.group(1)
    a = re.match(r"\s*(?:local\s+)?([A-Za-z_][\w.]*(?:\s*,\s*[A-Za-z_][\w.]*)*)\s*=[^=]", after)
    names = [n.strip() for n in a.group(1).split(",") if n.strip() != "_"] if a else []
    for i in range(line, min(len(lines), line + SINK_LOOK)):
        s = lines[i]
        m = SINK.search(s)
        hit = m and next((n for n in names if re.search(r"(?<![\w.])%s(?!\w)" % re.escape(n), s[m.start():])), None)
        if hit:
            return "%s -> %s @%d" % (hit, m.group(1), i + 1)
    return "-> %s" % ("kept in " + ", ".join(names) if names else "kept")


def find_name_sites(lf, rel, ctx):
    alias = ctx.aliases.get(rel, {})
    lines = lf.text.split("\n")
    for o, callee, _last in lf.calls():
        full = alias.get(callee, callee)
        kind = name_api(full)
        if kind:
            line = lf.line(o)
            ctx.add("namesite", rel, line, "%s <%s> %s" % (full, kind, sink_of(lines, line, callee.split(".")[-1].split(":")[-1])))
    for i, t in enumerate(lf.toks):
        if t.kind == STR:
            m = LINK_BUILT.search(t.val)
            if m:
                line = lf.line(i)
                ctx.add("namesite", rel, line, "link built |H%s: <%s> %s" % (m.group(1), m.group(1), sink_of(lines, line, "|H")))
