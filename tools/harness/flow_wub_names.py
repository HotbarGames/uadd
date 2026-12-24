"""For flow_wub.py step "names" (flow_wub7.lua): what Wuber alone sends about players called like our words, and what the
send guards (UADD_Wuber/Sends.lua, Slots.lua) take for granted about Wuber's code, asked of the pin."""
import functools
import gc
import os
import re

import session
import wub_source as S
from loader import Addon, Client, lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
SAID = re.compile(r"""[sS]aidLf\(\s*("(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')""")
TITLE = re.compile(r'(?:title|doing\[#[\w.]*doing \+ 1\]).*?W\.Lf\("')
LF = re.compile(r'W\.Lf\("((?:\\.|[^"\\])*)"')


@functools.lru_cache(maxsize=None)
def plain():
    """The two lists of lines (names shown, names hidden) of a game with only Wuber in it."""
    c = Client([Addon("Wuber", str(S.addon_dir()), session.FLAVOR)], {"Wuber": ""}, "enUS")
    c.lua.execute('for _, n in ipairs({ "SetClampRectInsets", "Raise" }) do '
                  "HARNESS.Widget[n] = HARNESS.Widget[n] or function() end end")
    c.lua.execute(read_text(os.path.join(HERE, "wub", "before.lua")))
    c.start()
    c.H.pump(20)
    c.lua.execute(read_text(os.path.join(HERE, "flow_wub7.lua")))
    out = tuple(tuple(txt(x) for x in lines.values()) for lines in c.H.wub.namesPlain())
    c = None
    gc.collect()
    return out


def _lua():
    for path in sorted((S.addon_dir()).rglob("*.lua")):
        if "Locales" not in path.parts:
            yield path.name, path.read_text(encoding="utf-8")


@functools.lru_cache(maxsize=None)
def titles():
    """Lua that sets HARNESS.wubTitles: each filled line the big button's title or its list of jobs is made of."""
    found = set()
    for name, text in _lua():
        if name in ("Plan.lua", "Queue.lua"):
            for line in text.splitlines():
                m = TITLE.search(line)
                if m:
                    found |= {x for x in LF.findall(re.split(r"plan\.sub, |, W\.Lf\(\"%s is in the trade", line[m.start():])[0])}
    return lua_str("\nHARNESS.wubTitles = {%s}" % ", ".join('"%s"' % x for x in sorted(found)))


def drift(check):
    """The facts of Wuber's code the guards stand on."""
    ours = read_text(os.path.join(session.REPO, "UADD_Wuber", "Sends.lua"))
    table = ours[ours.index("local SAID = {"):]
    known = {m.replace('\\"', '"') for m in re.findall(r'^    \["(.*?)"\] = true', table[:table.index("\n}")], re.M)}
    said, blocks = set(), []
    for name, text in _lua():
        said |= {re.sub(r"\\(.)", r"\1", m[1:-1]) for m in SAID.findall(text)}
        for line in text.splitlines():
            if re.search(r'Blacklist\W.*(W\.L\w*[\[(]|abuseReason\(\))', line):
                blocks.append((name, line.strip()))
    check("names: every line of DR.SaidLf in Wuber's code is sorted in Sends.lua", said == known, str(said ^ known)[:300])
    odd = [f"{n}: {x}" for n, x in blocks if "false, nil, false)" not in x]
    check("names: a block with Wuber's own words says auto = false", len(blocks) >= 4 and not odd, f"{len(blocks)}; {odd[:2]}")
