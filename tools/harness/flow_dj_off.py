"""Dungeon Journal module, steps 7 and 8 of the main game (flow_dj_module.py): Русский steps aside and
Українська comes back; /uadd dj off gives pure FDJ and on gives Ukrainian again. Our fonts after each:
a record whose text keeps our Cyrillic file is fair only on the journal's own Russian through our font object
over a font family (flow_dj_left.lua); any other one fails.
"""
import os

from loader import read_text, txt, lua_str  # noqa: E402
from flow_dj_screen import UK, triple  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))


def load(s):
    s.lua.execute(read_text(os.path.join(HERE, "flow_dj_left.lua")))


def left_ok(s):
    """(ok, detail): every record that still has our file is the fair Russian case."""
    count, fair, bare, bad = triple(s.H.djleft.left(), 4)
    count, fair, bare = int(count), int(fair), int(bare)
    return count == fair, f"records with ours {count}, fair {fair}, ours with no record {bare}; {txt(bad)}"


def run(s, check, facts, boss_uk, probe_before, fonts_before):
    M = s.M
    # 7. Русский: we step aside; Українська: we come back.
    s.switch_language("Русский")
    ru_ok = (txt(M.language()) == "ruRU" and s.saved_language() == "ruRU" and txt(M.choice()) == "other"
             and s.current_language_label() == "Русский")
    check("picking Русский steps aside", ru_ok and not s.has(boss_uk or "\0"),
          f"{txt(M.language())} saved={s.saved_language()} choice={txt(M.choice())}")
    ok, detail = left_ok(s)
    check("our fonts put back under Русский", ok, detail)
    check("the test text's font put back exactly under Русский", txt(triple(M.probeNow(), 3)[0]) == probe_before,
          txt(triple(M.probeNow(), 3)[0]))
    ru_set, ru_cyr = triple(M.probeSet(16, lua_str("")), 2)
    M.probeSet(17, lua_str("OUTLINE"))
    check("under Русский our font hooks do nothing", not ru_cyr, txt(ru_set))
    s.switch_language(UK)
    check("picking Українська comes back", txt(M.language()) == "ukUA" and txt(M.choice()) == "uk"
          and s.current_language_label() == UK and s.has(boss_uk or "\0"), s.current_language_label())
    check("FDJ's saved language never ukUA", s.saved_language() == "ruRU", s.saved_language())

    # 8. /uadd dj off: pure FDJ (with its saved Русский); on: Ukrainian again.
    s.uadd("dj off")
    loc, content = M.tables()
    check("/uadd dj off: FDJ as without UADD", not loc and not content and txt(M.language()) == "ruRU"
          and not M.entryShown(), f"tables={loc},{content} lang={txt(M.language())}")
    ok, detail = left_ok(s)
    check("/uadd dj off: our fonts put back", ok, detail)
    off_probe = txt(triple(M.probeNow(), 3)[0])
    off_title, off_title_cyr, _ = triple(M.titleFont(), 3)
    check("/uadd dj off: the original font back exactly (file, size, flags, object)",
          off_probe == probe_before and not off_title_cyr and txt(off_title) == facts["title_font"][2],
          f"{probe_before} -> {off_probe}; title {txt(off_title)} (was {facts['title_font'][2]})")
    off_set, off_cyr = triple(M.probeSet(16, lua_str("")), 2)
    M.probeSet(17, lua_str("OUTLINE"))
    check("/uadd dj off: our font hooks do nothing", not off_cyr, txt(off_set))
    s.uadd("dj on")
    check("/uadd dj on: Ukrainian again", txt(M.language()) == "ukUA" and s.has(boss_uk or "\0"),
          txt(M.language()))
    check("shared font objects still untouched", txt(M.fonts()) == fonts_before)
