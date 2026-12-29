"""Flow: an addon sets a font with no Ukrainian letters on the chat windows (docs/LESSONS18.md lesson 114).

A printed line cannot change later, so UADD asks before each line (U.ChatDraws, UADD/Print.lua): only when the font surely
has no Ukrainian letters the line goes out in English, or in Latin letters where UADD itself speaks. 1-7 the core alone,
8-11 the real Questie, whose chat lines are ours at their source (UADD_Questie/ChatWords.lua).

  1. The client's own chat. 1b. A standard Latin file set by hand on the windows and on their object: English.
  2. The chat's size changed in the game's menu.
  3. A Latin file: English, and the font back. 4. Lines others print: never touched. 5. A font nobody can judge draws; asked
     again, not for ever. 6. A font with no ґ. 7. The Latin letters leave links, pictures and colours alone.
  8. Questie's lines, links and names in them too. 9. In an instance. 10. The key held, off, our part throwing.
  11. What Questie sends (party, raid, instance, the emote): the same bytes with any chat font.
  * Mutants (--prove): each step fails with its part cut out.

Run alone: python3 tools/harness/flow_font_chat.py [--prove]
"""
import os
import sys
from concurrent.futures import ProcessPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import boxes  # noqa: E402
import session  # noqa: E402
from flow import Check  # noqa: E402
from flow_button import _step  # noqa: E402
from flow_pawn_game import errors  # noqa: E402
from loader import Addon, Client, lua_str, read_text  # noqa: E402
from prove_part import part  # noqa: E402

LUA = ("flow_button.lua", "flow_font_chat.lua", "flow_font_chat_sent.lua")

default = _step("1 the client's own chat: Ukrainian", "chatDefault")
standard = _step("1b a standard Latin file by hand on the chat and on its object: English", "chatStandard")
size = _step("2 the chat's size changed in the game's menu: Ukrainian", "chatSize")
latin = _step("3 a Latin chat font: English, our own words in Latin letters; back: Ukrainian", "chatLatin")
foreign = _step("4 a line another addon prints is never touched", "chatForeign")
unsure = _step("5 a font nobody can judge draws; asked again, not for ever", "chatUnsure")
ghe = _step("6 a font with no ghe: only a line with one", "chatGhe")
letters = _step("7 Latin letters: links, pictures and colours as they were", "chatLetters")
questie = _step("8 Questie's own lines: whole English in a Latin chat, ours before and after", "chatQuestie")
inside = _step("9 Questie's lines in an instance", "chatInside")
off = _step("10 Questie: held, off, our part throwing", "chatOff")
sent = _step("11 what Questie sends to the group and as an emote: the same with any chat font", "chatSent")
CORE, QUESTIE = (default, standard, size, latin, foreign, unsure, ghe, letters), (questie, inside, off, sent)


def game(step, cut=None, cuts=None):
    real = step in QUESTIE
    addons = session.addons() if real else [Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)]
    c = Client(addons, None, "enUS")
    c.H.glyphWidths = True
    if cut:
        c.H.boxQuiet = True             # a mutant's boxes are its point, not a finding
    for f in LUA:
        c.lua.execute(read_text(os.path.join(HERE, f)))
    M = c.H.btn
    for name, (file, old, new) in (cuts or {}).items():
        M.addCut(lua_str(name), lua_str(file), lua_str(old), lua_str(new))
    M.cut = lua_str(cut) if cut else None
    c.start()
    if real:
        c.ev("function() return HARNESS.pump(4000, function() return Questie and Questie.API and Questie.API.isReady end,"
             " 0.05) end")()
        c.H.pump(200)                   # the names' publishing after it
    else:
        c.H.pump(20)
    return c, M


def run_checks():
    """Every check of this file, each step in its own game. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("fontchat: " + name, bool(ok), str(detail)))
    skip = session.missing_addons()
    for step in CORE + (() if skip else QUESTIE):
        c, M = game(step)
        step(check, c, M)
        if step is not off and step is not unsure:              # they throw on purpose
            errors(c, check, "step " + step.__name__)
    return checks, {"skipped, not installed": skip} if skip else {}


# ── Mutants: each cuts one part of the fix; its step must fail ───────────────────────────────────────────────────

P, W = "UADD:Print.lua", "UADD_Questie:ChatWords.lua"
CUTS = {
    "chathook": ("UADD:Lines.lua", " and U.ChatDraws(self, out) then", " then", latin),
    "printed": (P, 'and U.ChatDraws(rawget(_G, "DEFAULT_CHAT_FRAME"), out) then', "then", latin),
    "own": ("UADD:Core.lua", "text = U.ChatLatin(text)", "do end", latin),
    "client": (P, 'if type(path) ~= "string" or U.IsCyrFont(path) then return true end',
               'if type(path) ~= "string" then return true end do return false end',
               default),
    "family": (P, "    local yes = known[low]\n", "    local o = frame.GetFontObject and frame:GetFontObject()\n"
               "    if o and Low((o:GetFont())) == low then return true end\n    local yes = known[low]\n", standard),
    "size": (P, 'if type(path) ~= "string" or U.IsCyrFont(path) then return true end',
             "if type(path) ~= 'string' or select(2, frame:GetFont()) == select(2, ChatFontNormal:GetFont()) then return true end"
             " do return false end", size),
    "nilbad": (P, "if yes == false then return false end", "if not yes then return false end", unsure),
    "nilkept": (P, "known[low] = yes   ", "known[low] = yes ~= false   ", unsure),
    "asks": (P, "a.n >= ASKS or GetTime() < a.at", "false", unsure),
    "throws": (P, "return not ok or yes ~= false", "return ok and yes ~= false", unsure),
    "ghe": (P, 'return not (text:find("\\210[\\144\\145]")', 'return not (false', ghe),
    "ghenil": (P, "UADD.GlyphHas(path, 0x491) == false)", "not UADD.GlyphHas(path, 0x491))", ghe),
    "links": (P, "if close then", "if false then", letters),
    "zgh": (P, 's:gsub("зг", "zgh")', 's:gsub("зг", "зг")', letters),
    "russian": (P, "я Я ia ы Ы y э Э e ъ Ъ - ё Ё yo ", "я Я ia ", letters),
    "questie": (W, "return en or out", "return out", questie),
    "threw": (W, "en = U.ChatLatin(out)", "en = out", off),
    "sent": (W, 'if how ~= "sent" then return en or out end', "do return en or out end", sent),
    "sentprint": (W, "args[i] = made[v] or v", "args[i] = v", sent),
    "sentslot": (W, "if made[v] then return made[v] end", "", sent),
    "inside": (W, 'type(out) ~= "string" or', 'type(out) ~= "string" or U.InInstance() or', inside),
    "ids": (W, "v = O.EnglishName(v, tonumber(id))", "v = v", questie),
    "names": (W, "v = O.EnglishText(v, O.Back())", "v = v", questie),
    "keys": (W, "v = KeyOf(l10n, v) or v", "v = v", questie),
    "always": (W, 'if U.ChatDraws(DEFAULT_CHAT_FRAME, "ґ") then return nil end', "", questie),
    "guard": (W, "local ok, en = U.SafeCall(English, self, out, key, ...)", "local ok, en = true, English(self, out, key, ...)",
              off),
}


def prove_one(name):
    """One cut: a fresh game without that part; its step must fail. Returns (good, the line to print)."""
    step = CUTS[name][3]
    c, M = game(step, cut=name, cuts={k: v[:3] for k, v in CUTS.items()})
    said = []
    try:
        ok = step(lambda n, good, detail="": said.append(detail), c, M)
    except Exception as e:                                       # the step itself broke on the cut: it noticed
        ok = False
        said.append(str(e))
    was = bool(M.wasCut)
    good = was and ok is False
    return good, (("ok    " if good else "FAIL  ") + f"cut {name}: cut={was}, step {step.__name__} ok={ok}  "
                  + " ".join(str(x) for x in said)[:160])


def prove(args=()):
    """Every cut or one part of them ("1/2"), 4 at a time (11 of them start the real Questie, 12 s of CPU each: one by one
    it was too slow for tools/test_prove.py in the push). Returns the exit code."""
    run = part(CUTS, args)
    with ProcessPoolExecutor(max_workers=4) as ex:
        res = list(ex.map(prove_one, run))
    for _, line in res:
        print(line)
    good = sum(1 for g, _ in res if g)
    print(f"{good}/{len(run)} cuts break their step")
    return 0 if good == len(run) else 1


if __name__ == "__main__":       # alone: python3 tools/harness/flow_font_chat.py [--prove [1/2]]
    if "--prove" in sys.argv:
        sys.exit(prove(sys.argv[1:]))
    cs, fs = run_checks()
    cs += boxes.segment("fontchat", lambda n, ok, detail="": Check("fontchat: " + n, bool(ok), str(detail)))  # lesson 96
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail[:1200]}]" if x.detail else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
