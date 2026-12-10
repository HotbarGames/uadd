"""Show-original key and font-safe text checks (flow_original.lua).

Holding UALLF's "show original" key (Shift unless UALLF says otherwise) for 0.25 s shows Questie
in English: quest names, Questie's own strings and the title of a map pin tooltip. Letting go
gives the Ukrainian back at once. A quick tap or a key held while typing switches nothing. The
tracker is UALL Forever's: it is drawn in Questie's English with the key held or not.

flow.py calls dungeon, font_safe, hold, pin, pin_names, options_hold, combat_key, other_key and perf; hold also runs
timing. UALLF's reverse mode: flow_reverse.py.

The letter after a quest's level must be one the font can draw: A Vengeful Fate (1102) gets
its tag name from Questie's list through l10n("Dungeon"), which is Ukrainian, and Questie takes
its first byte: half a letter, a box on screen. It must show "[34D]".
"""
import re

from loader import txt
from flow_tracker import draw, plain, uall_held

# Seconds to hold the key so the core switches (it waits 0.25 s).
HELD = 0.3

# Basic Latin, Latin-1, Cyrillic and the punctuation our texts use.
ALLOWED = re.compile("[\t\n\x20-\x7e\xa0-\xffЀ-ӿ«»—–‘’“”„…•№]*")


def font_safe(text):
    return ALLOWED.fullmatch(text) is not None


class Original:
    def __init__(self, f, tracker):
        self.f = f
        self.T = tracker

    def dungeon(self, c, step):
        """Drawn with UALL held back (uall_held): the line as Questie draws it, our letter in it."""
        f = self.f
        tag_id, tag_name, letter, lines = uall_held(c, c.F.dungeon)
        lines = [plain(txt(x)) for x in c.lines(lines)]
        name = "A Vengeful Fate"
        f.check(f"{step}: 1102 tag name is Ukrainian (the case that drew a box)",
                tag_id == 81 and not txt(tag_name).isascii(), f"{tag_id} {txt(tag_name)!r}")
        f.check(f"{step}: dungeon letter is D", txt(letter) == "D", repr(txt(letter)))
        f.check(f"{step}: tracker shows [34D] and the name", f"[34D] {name}" in lines, str(lines))
        tags = [x for x in lines if re.match(r"\[\d+[^\]]*\]", x) and not re.match(r"\[\d+[+DRHSACW]*\]", x)]
        f.check(f"{step}: every level tag is Latin", not tags, str(tags))

    def font_safe(self, c, step):
        """Every tracker line and every name we passed to QuestieDB: letters the font draws."""
        lines, _ = draw(c)
        names = [txt(x) for x in c.lines(c.F.publishedNames())]
        bad = [x for x in [plain(y) for y in lines] + names if not font_safe(x)]
        self.f.check(f"{step}: tracker and passed names hold only drawable letters", not bad,
                     f"{len(bad)}: {bad[:4]}")

    def hold(self, c, step, qid, en):
        f, T = self.f, self.T
        c.F.key("SHIFT", True)
        name, general = (txt(x) for x in c.F.shown(qid))
        f.check(f"{step}: key down, nothing yet", en not in name and general != "General", f"{name!r} {general!r}")
        c.F.wait(HELD)
        lines, _ = draw(c)                      # Shift is held, so UALL holds its own back too
        f.check(f"{step}: held, tracker exactly Questie's English", lines == T.english,
                str([plain(x) for x in lines][:6]))
        name, general = (txt(x) for x in c.F.shown(qid))
        f.check(f"{step}: held, quest name and Questie text English",
                en in name and general == "General", f"{name!r} {general!r}")
        c.F.key("SHIFT", False)
        lines, _ = uall_held(c, lambda: draw(c))
        f.check(f"{step}: let go, tracker still Questie's English for UALL", lines == T.english,
                str([plain(x) for x in lines][:6]))
        name, general = (txt(x) for x in c.F.shown(qid))
        f.check(f"{step}: let go, quest name and Questie text Ukrainian",
                en not in name and general != "General", f"{name!r} {general!r}")
        self.timing(c, step)

    def timing(self, c, step):
        """English only after the key is held 0.25 s, never while typing; back at once on release,
        also when the release never reaches the game (Alt-Tab) or comes with combat."""
        f, F, H = self.f, c.F, c.H

        def held():
            return bool(H.ns.UADD_Questie.Original.held)

        F.toldReset()
        F.key("SHIFT", True)
        F.wait(0.1)
        F.key("SHIFT", False)
        F.wait(0.4)
        f.check(f"{step}: a quick tap switches nothing", F.toldText() == "" and not held(), F.toldText())

        F.toldReset()
        F.key("SHIFT", True)
        F.wait(0.2)
        early, early_held = F.toldText(), held()
        F.wait(0.1)
        f.check(f"{step}: English only after 0.25 s held",
                early == "" and not early_held and F.toldText() == "T" and held(),
                f"{early!r} {early_held} {F.toldText()!r} {held()}")
        F.key("SHIFT", False)
        f.check(f"{step}: let go, Ukrainian at once", F.toldText() == "TF" and not held(), F.toldText())

        F.toldReset()
        F.focus = True
        F.key("SHIFT", True)
        F.wait(0.4)
        typing = F.toldText()
        F.key("SHIFT", False)
        F.focus = None
        f.check(f"{step}: typing in chat, no switch", typing == "" and F.toldText() == "", typing)

        F.toldReset()
        F.key("SHIFT", True)
        F.wait(HELD)
        polling = F.polling()
        F.keySilent("SHIFT", False)
        F.wait(0.3)
        f.check(f"{step}: key let go outside the game, the poll lets go",
                polling and F.toldText() == "TF" and not held() and not F.polling(),
                f"{polling} {F.toldText()!r} {held()} {F.polling()}")

        F.toldReset()
        F.key("SHIFT", True)
        F.wait(HELD)
        F.keySilent("SHIFT", False)
        H.fire("PLAYER_REGEN_ENABLED")
        f.check(f"{step}: combat change checks the key", F.toldText() == "TF" and not held(), F.toldText())

    def perf(self, c, step):
        """/uadd perf prints the last key down and up time of each module; /uadd lists /uadd test in its place."""
        F = c.F
        F.key("SHIFT", True)
        F.wait(HELD)
        F.key("SHIFT", False)
        before = len(c.chat())
        c.slash("perf")
        out = c.chat()[before:]
        row = [x for x in out if "Questie" in x and re.search(r"\d+\.\d\d / \d+\.\d\d", x)]
        ok = row and any("разом" in x for x in out) and not any("помилка" in x for x in out)
        self.f.check(f"{step}: /uadd perf prints each module's down / up time", ok, str(out[:4]))
        before = len(c.chat())
        c.slash("")
        listed = c.chat()[before:]          # testing is one window now; /uadd perf works, unlisted (TestPanel.lua)
        self.f.check(f"{step}: /uadd lists /uadd test, not /uadd perf",
                     any("/uadd test" in x for x in listed) and not any("/uadd perf" in x for x in listed))

    def pin(self, c, step):
        down, up = txt(c.F.pinTooltip(True)), txt(c.F.pinTooltip(False))
        self.f.check(f"{step}: map pin tooltip rebuilt in English, then Ukrainian",
                     down == "General" and up not in ("General", "None"), f"{down!r} {up!r}")

    def pin_names(self, c, step):
        """Our NPC and item names in a pin tooltip (QuestieDB's names, Ukrainian from Names.lua) are English
        while the key is held, with Questie's marks around them kept, and ours again once it is let go
        (the owner, 2026-12-02: "shift pressed: questie still ua"). Rows go through the real TooltipLayout.
        The mutant (Original.lua's Render wrapper cut) must fail it."""
        f = self.f
        for cut in (False, True):
            got = c.F.pinNamesCut(True) if cut else c.F.pinNames(True)
            if not got or got[0] is None:
                f.check(f"{step}: pin names, a published NPC and item name to test with", False, str(got))
                return
            down, npc_uk, npc_en, item_uk, item_en = (txt(x) for x in got)
            up = txt(c.F.pinNames(False)[0])
            want = up.replace(npc_uk, npc_en).replace(item_uk, item_en)
            ok = npc_uk in up and item_uk in up and down == want and up.count(npc_uk) == 3
            if cut:
                f.check(f"{step}: pin names check fails with the Render wrapper cut (mutant)", not ok, down)
            else:
                f.check(f"{step}: pin tooltip NPC and item names English while held, marks kept", ok,
                        f"held {down!r} / let go {up!r}")

    def options_hold(self, c, step):
        """The options window open before the key is held (the owner, 2026-12-02: "questie still ua"):
        Questie set its words once, so only Original.lua's words-only redraw turns them English, and
        back to the same Ukrainian on release, in our font both ways, never half (lessons 15, 32, 67).
        The mutant (Redraw cut) must fail this check, or it proves nothing."""
        f = self.f
        for cut in (False, True):
            keyed, english, half, font, back, n = c.F.optionsHold(cut)
            ok = keyed >= 5 and english == keyed and half == 0 and font == 0 and back == n
            detail = (f"{english}/{keyed} keyed labels English while held, {half} half, {font} not in a "
                      f"Cyrillic font, {back}/{n} Ukrainian again after")
            if cut:
                f.check(f"{step}: options window hold check fails with the redraw cut (mutant)", not ok, detail)
            else:
                f.check(f"{step}: open options window English while held, Ukrainian again after", ok, detail)

    def combat_key(self, c, step):
        """In a fight the key does nothing (the default): a fight that starts with the English shown gives
        the Ukrainian back once; a fight that ends with the key held shows the English at once.
        /uadd combat off: the key works in a fight as before; /uadd combat on: back to the default."""
        f, F, H = self.f, c.F, c.H
        F.toldReset()
        F.key("SHIFT", True)
        F.wait(HELD)
        H.combat = True
        H.fire("PLAYER_REGEN_DISABLED")
        starts = F.toldText()
        F.key("SHIFT", False)
        F.key("SHIFT", True)
        F.wait(HELD)
        during = F.toldText()
        H.combat = False
        H.fire("PLAYER_REGEN_ENABLED")
        ends = F.toldText()
        F.key("SHIFT", False)
        # In combat lockdown nothing is redrawn (LESSONS3 lesson 36): the English shown at the start stays,
        # and a fight that ends with the key still held has nothing to redraw.
        f.check(f"{step}: fight starts with English shown, nothing redrawn in it", starts == "T", starts)
        f.check(f"{step}: the key in a fight does nothing", during == "T", during)
        f.check(f"{step}: fight ends with the key held, English stays; let go, Ukrainian",
                ends == "T" and F.toldText() == "TF", f"{ends!r} {F.toldText()!r}")

        c.slash("combat off")
        saved = c.lua.globals().UADD_DB.keyInCombat
        F.toldReset()
        H.combat = True
        H.fire("PLAYER_REGEN_DISABLED")
        F.key("SHIFT", True)
        F.wait(HELD)
        off = F.toldText()
        F.key("SHIFT", False)
        H.combat = False
        H.fire("PLAYER_REGEN_ENABLED")
        c.slash("combat on")
        back = c.lua.globals().UADD_DB.keyInCombat
        f.check(f"{step}: /uadd combat off, the key works in a fight; on, default again",
                saved is True and off == "T" and F.toldText() == "TF" and back is None,
                f"{saved} {off!r} {F.toldText()!r} {back}")
        said = " ".join(c.chat()[-2:])
        f.check(f"{step}: /uadd combat says the setting", "бою" in said, said[-120:])

    def other_key(self, c, step):
        """UALLF's key is CTRL: Shift does nothing, Ctrl works. NONE: no key at all."""
        f = self.f
        c.F.setOriginalKey("CTRL")
        c.F.key("SHIFT", True)
        c.F.wait(HELD)
        shift = c.H.ns.UADD_Questie.Original.held
        c.F.key("SHIFT", False)
        c.F.key("CTRL", True)
        c.F.wait(HELD)
        ctrl = c.H.ns.UADD_Questie.Original.held
        c.F.key("CTRL", False)
        after = c.H.ns.UADD_Questie.Original.held
        f.check(f"{step}: UALLF key Ctrl: Shift ignored, Ctrl shows English",
                not shift and ctrl and not after, f"{shift} {ctrl} {after}")
        c.F.setOriginalKey("NONE")
        c.F.key("SHIFT", True)
        c.F.wait(HELD)
        none = c.H.ns.UADD_Questie.Original.held
        c.F.key("SHIFT", False)
        f.check(f"{step}: UALLF key none: nothing switches", not none, str(none))
        c.F.setOriginalKey(None)
