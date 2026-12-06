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


UA_ONLY = "іїєґІЇЄҐ"


def journal_russian(sample):
    """True when a box guard sample ("<frame>: <text>") is the journal's own Russian: Cyrillic, no Ukrainian-only letter."""
    t = txt(sample).split(": ", 1)[-1]
    return any("Ѐ" <= c <= "ӿ" for c in t) and not any(c in UA_ONLY for c in t)


class RussianRepairs:
    """While on: a box guard repair of the journal's own Russian is not a box hit. This game has no CreateFontFamily,
    so FDJ's fonts fall back to plain objects with the Latin file (FDJ Core/Fonts.lua, enUS): its own Russian draws
    boxes there and BoxGuard repairs it (lesson 39). The real client gives FDJ font families with a Cyrillic member, so
    no box. Every other hit still goes through; the repairs kept here are checked (`dropped`, `other`)."""

    def __init__(self, s):
        self.H, self.dropped, self.other = s.H, [], 0

    def __enter__(self):
        rep = self.rep = self.H.boxReport

        def report(name, path, sample):
            if txt(name) == "UADD box guard" and journal_russian(sample):
                self.dropped.append(txt(sample))
                return
            self.other += txt(name) == "UADD box guard"
            rep(name, path, sample)
        self.H.boxReport = report
        return self

    def __exit__(self, *exc):
        self.H.boxReport = self.rep


def russian_gate(s):
    """For a whole game (ModuleSession): a box guard repair of the journal's own Russian, reported while the journal
    is on Русский (picked, or its saved Русский under /uadd dj off), is not a box hit, for RussianRepairs' reason.
    Not tied to one step: the guard repairs on its own 1 s tick and slow sweep with a real-time budget, so under
    load a repair of the Russian shown in steps 7-8 came in a later step, at flow_dj_prose's and OpenMap's
    "/uadd dj off" (2026-12-06, a fresh push run). Every other hit counts: a sample with a Ukrainian-only letter or
    no Cyrillic, any other reporter, and any repair while the journal is in Ukrainian or English (or its language
    cannot be read). The dropped samples are kept in s.ru_dropped."""
    rep, s.ru_dropped = s.H.boxReport, []

    def language():
        try:
            return txt(s.M.language())
        except Exception:
            return None

    def report(name, path, sample):
        if txt(name) == "UADD box guard" and journal_russian(sample) and language() == "ruRU":
            s.ru_dropped.append(txt(sample))
            return
        rep(name, path, sample)
    s.H.boxReport = report


def run(s, check, facts, boss_uk, probe_before, fonts_before):
    with RussianRepairs(s) as ru:
        steps(s, check, facts, boss_uk, probe_before, fonts_before)
    check("box guard repairs under Русский and off: only the journal's own Russian", not ru.other,
          f"journal's Russian {len(ru.dropped)} {ru.dropped[:2]}; other {ru.other}")


def steps(s, check, facts, boss_uk, probe_before, fonts_before):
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
    was = facts["title_font"][2] or ""
    guarded = s.H.djleft.titleGuarded(lua_str(was.split("/")[0]))   # boxes in its own file: BoxGuard's repair
    want = "Fonts\\FRIZQT___CYR.TTF/" + was.split("/", 1)[-1] if guarded else was
    off_title, off_title_cyr, _ = triple(M.titleFont(), 3)
    check("/uadd dj off: the original font back exactly (file, size, flags, object)",
          off_probe == probe_before and bool(off_title_cyr) == bool(guarded) and txt(off_title) == want,
          f"{probe_before} -> {off_probe}; title {txt(off_title)} (was {was}, guarded {guarded})")
    off_set, off_cyr = triple(M.probeSet(16, lua_str("")), 2)
    M.probeSet(17, lua_str("OUTLINE"))
    check("/uadd dj off: our font hooks do nothing", not off_cyr, txt(off_set))
    s.uadd("dj on")
    check("/uadd dj on: Ukrainian again", txt(M.language()) == "ukUA" and s.has(boss_uk or "\0"),
          txt(M.language()))
    check("shared font objects still untouched", txt(M.fonts()) == fonts_before)
