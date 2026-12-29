"""UADD_Mastercraft: the owner's in-game check of 2026-12-21 (`/uadd audit mc`), on the stand-in, in a game of its own.

  you    the Cooldowns card of the character you play: the name in its class colour, two spaces, then a short tag
         in capitals (Glue.lua Tag): the name kept, the tag ours; a phrase in the name's place, a tag we have no
         Ukrainian for, a tag in small letters: the whole line English.
  ready  "<cooldown> is ready on <character>" (Suggest.lua): the cooldown is a game name (tools/mc_rules.py NAME),
         so an item no source names keeps the whole line English, never a half line.
  free   a free slot that holds a profession's name (one English template holds a player in one place and a
         profession in another, TradeWatch.lua): the whole line English; a player's name there is kept.
  ago    a time with English units in a value slot ("37m", "2h 5m"): our time words, or the whole line English.
  tip    a line of 2+ words that is only an item's or a spell's name, on a tooltip owned by a frame inside
         Mastercraft's window (TipLone.lua): the source's word; one word (a player), a name only the Npc
         route knows, and the same line on a tooltip outside the window stay as they are.
  dot    a tooltip line of ours carrying a character our Cyrillic file lacks (Mastercraft's " · ", ʼ; OPEN-BOXES
         2026-12-22): through core CharFix (U.TipFix, TipChar.lua), judged by the drawn file's glyphs (boxes.lua);
         a letter no font of ours draws keeps the whole line English. Held (TooltipHold.lua), and filled again while
         held, the English in our font goes through CharFix too (its player line's " · "), or takes its own font
         back when it holds a letter our file lacks; let go, ours again. No box at any of those points.
The real templates are read from the pinned Mastercraft by key (never kept here); the names are made up.
Alone: python3 tools/harness/flow_mc_shot1221.py [--prove]; --prove also runs MUTANTS, each must fail its step.
"""
import gc
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import hashtext  # noqa: E402
import session  # noqa: E402
from flow_mc_glue import _game  # noqa: E402
from loader import lua_str, read_text, txt  # noqa: E402

KEYS = {"tag": "3:0b883802", "ready": "17:c64e96a3", "crafter": "11:b9ef4f5e", "ago": "6:66621c74"}
ITEM, ITEM_UK, NONE = "Wobbly Gizmo Cloth", "Хитка тканина", "Quaxy Gizmo Dust"
WHO, CLASS, BLUE = "Quaxxa", "|cffc79c6e", "|cff4da6ff"
LATIN = re.compile(r"[A-Za-z]")
CYR = re.compile(r"[\u0400-\u04ff]")

# name: (file in UADD_Mastercraft or tools/, the fix's text, what replaces it, the step that must fail)
MUTANTS = {
    "tag": ("Glue.lua", "or Owner(s) or Tag(s) end", "or Owner(s) end", "you: the tag ours"),
    "tag-phrase": ("Glue.lua", " or who:find(\"%f[%a]%l%a\") then return nil end", " then return nil end",
                   "you: a phrase in the name's place"),
    "prof": ("Words.lua", " or ns.Where.Prof(bare) then return false end", " then return false end",
             "free: a profession's name"),
    "none": ("Words.lua", "if v == \"None\" then return Translate(v) or false end", "", "free: nobody picked yet"),
    "units": ("Words.lua", "    if Units(v) then return Translate(v) or false end", "",
              "ago: a time with English units"),
    "tip": ("Tooltip.lua", "local lone = not maybeL and ns.TipLoneFill[tip] ~= false and ns.TipLone(tip, left, Ask) or nil",
            "local lone = nil", "tip: a game name alone"),
    "tip-owner": ("TipLone.lua", "    if not own or type(s) ~= ", "    if type(s) ~= ",
                  "tip: the same name on a tooltip outside"),
    "tip-word": ("TipLone.lua", "not s:find(\" \", 1, true) or ", "", "tip: one word alone"),
    "dot": ("Tooltip.lua", "local s = took and ns.TipChar(fs, uk)", "local s = took and uk",
            "dot: a tooltip line of ours with Mastercraft's"),
    "dotheld": ("TooltipHold.lua", "    local to = HeldText(fs, list, en)\n", "    local to = en\n",
                "dot: key held, its English, no box"),
    "dotrefill": ("TooltipHold.lua", "U.originalShown and IsEn(fs, t) and uk", "U.originalShown and t == en and uk",
                  "dot: let go, ours again"),
}

TIP_ITEM, TIP_ITEM_UK = "Wobbly Gizmo Bag", "Хитка сумка"
TIP_SPELL, TIP_SPELL_UK = "Quux Blorp Weave", "Плетіння квакса"
TIP_NPC = "Wobbly Gizmo Guard"
# A tooltip the stand-in fills (its stack is Mastercraft's), owned by a button inside its window or by UIParent.
TIP_LUA = r"""
local H = HARNESS
local T = {}
H.mc1221 = T
function T.tip(line, inside)
    local owner = UIParent
    if inside then
        if not T.btn then T.btn = CreateFrame("Button", nil, CreateFrame("Frame", nil, MastercraftFrame)) end
        owner = T.btn
    end
    GameTooltipTextLeft1:SetText("")
    GameTooltip:SetOwner(owner, "ANCHOR_NONE")
    MastercraftStandIn.TipAdd(line)
    GameTooltip:Show()
    local got = GameTooltipTextLeft1:GetText() or ""
    GameTooltip:Hide()
    return got
end
-- The same fill, and what the box detector (boxes.lua H.boxGlyph: the drawn file's glyphs, lesson 96) says of it.
-- Then the hold key on the shown tooltip (TooltipHold.lua T.Sync reads `said`): held, its English; let go, ours again.
function T.dot(line)
    if not T.btn then T.btn = CreateFrame("Button", nil, CreateFrame("Frame", nil, MastercraftFrame)) end
    GameTooltipTextLeft1:SetText("")
    GameTooltip:SetOwner(T.btn, "ANCHOR_NONE")
    MastercraftStandIn.TipAdd(line)
    GameTooltip:Show()
    local fs = GameTooltipTextLeft1
    local got, box = fs:GetText() or "", H.boxGlyph(fs)
    H.mc.key(true)
    local held, hbox = fs:GetText() or "", H.boxGlyph(fs)
    MastercraftStandIn.TipAdd("Quux")         -- filled again while held (TooltipHold.lua Settle "add")
    GameTooltip:Show()
    local refill, rbox = fs:GetText() or "", H.boxGlyph(fs)
    H.mc.key(false)
    local back, box2 = fs:GetText() or "", H.boxGlyph(fs)
    GameTooltip:Hide()
    return got, box or "", held, hbox or "", refill, rbox or "", back, box2 or ""
end
"""
DOT = " \u00b7 "                   # Mastercraft's join (TradeWatch.lua: "01:42  ·  8m ago"); our file lacks U+00B7
# Made-up names whose source's word carries a character our Cyrillic file lacks (lesson 76: · ─ in UALL Forever's,
# ʼ in ClassicUA's), and one with a letter no font of ours draws (한): that line stays whole English.
DOT_NAMES = (("Wobbly Gizmo Ring", "Хитке кільце" + DOT + "Гізмо"), ("Wobbly Gizmo Belt", "Хиткий пояс Квакʼса"),
             ("Wobbly Gizmo Cape", "Хитка накидка \ud55c"))
# English lines with such a character, for the hold key (TooltipHold.lua: held, the English in our font): its player
# line (Glue.lua NetTip, joined with " · "), and a name whose English holds a letter our file lacks (its own font then).
DOT_HELD = (("Mastercraft" + DOT + "Tailoring 300" + DOT + "Enchanting 225", ""),
            ("Wobbly \ud55c Gizmo Hat", "Хитка шапка"))


def _bare(s):
    return re.sub(r"\|c[0-9a-fA-F]{8}|\|r", "", s)


def steps(check, F, src, cut=None):
    en = {hashtext.key(e): e for e, _ in src}
    miss = [k for k, key in KEYS.items() if key not in en]
    check("shot1221: each text read from the pinned Mastercraft by its key", not miss, miss)
    if miss:
        return False
    E = {k: en[key] for k, key in KEYS.items()}
    c, C, G = _game(F, cut)
    n = [0]

    def put(text):
        n[0] += 1
        C.text(lua_str(f"s1221_{n[0]}"))
        return txt(C.set(lua_str(f"s1221_{n[0]}"), lua_str(text)))

    def uk(key):
        return txt(C.fill(lua_str(KEYS[key])))

    # you: the name kept, the tag ours
    tag_uk = put(E["tag"])
    check("you: our data has the tag", tag_uk != E["tag"] and not LATIN.search(tag_uk), tag_uk)
    line = CLASS + WHO + " Gizmo|r  " + BLUE + E["tag"] + "|r"
    got = put(line)
    check("you: the tag ours, the name kept as it is", got == CLASS + WHO + " Gizmo|r  " + BLUE + tag_uk + "|r",
          got)
    odd = CLASS + "the " + WHO + "|r  " + BLUE + E["tag"] + "|r"
    check("you: a phrase in the name's place keeps the whole line English", put(odd) == odd, put(odd))
    for odd in (CLASS + WHO + "|r  " + BLUE + "WOBBLY|r", CLASS + WHO + "|r  " + BLUE + E["tag"].lower() + "|r"):
        got = put(odd)
        check("you: a tag we have no Ukrainian for keeps the whole line English", got == odd, (odd, got))

    # ready: the cooldown a game name
    C.names(lua_str(ITEM), lua_str(ITEM_UK))
    line = E["ready"] % (ITEM, WHO)
    got = put(line)
    check("ready: the cooldown's name from the name source, the character kept",
          ITEM_UK in got and WHO in got and not LATIN.search(_bare(got).replace(WHO, "")), got)
    line = E["ready"] % (NONE, WHO)
    got = put(line)
    check("ready: a cooldown no source names keeps the whole line English", got == line, got)

    # free: a profession's name in a player's slot
    for prof in ("Enchanting", "Tailoring"):
        line = E["crafter"] % prof
        got = put(line)
        check("free: a profession's name in a free slot keeps the whole line English", got == line, (line, got))
    line = E["crafter"] % WHO
    got = put(line)
    check("free: a player's name there is kept, the words ours", got != line and WHO in got
          and not LATIN.search(_bare(got).replace(WHO, "")), got)

    line = E["crafter"] % "None"
    got = put(line)
    check("free: nobody picked yet is our word, no English left", got != line and not LATIN.search(_bare(got)), got)

    # ago: our time words, else whole English
    for t in ("2h 5m", "1d 3h"):
        line = E["ago"] % t
        got = put(line)
        check("ago: a time with English units gets our time words",
              got != line and not LATIN.search(_bare(got)), (line, got))
    # minutes alone: our data has no template for them (one letter), so the whole line English, never "37m тому"
    for t in ("37m", "5 wobbly"):
        line = E["ago"] % t
        got = put(line)
        check("ago: a time we have no words for keeps the whole line English", got == line, (line, got))
    # tip: a line that is only a game name, on a tooltip owned by a frame inside Mastercraft's window
    c.lua.execute(TIP_LUA)
    T = c.H.mc1221

    def tip(line, inside=True):
        return txt(T.tip(lua_str(line), inside)) or line      # "" = the line left as it is

    for en, uk, route in ((TIP_ITEM, TIP_ITEM_UK, "Item"), (TIP_SPELL, TIP_SPELL_UK, "Spell"),
                          (WHO, "Кваккса", "Item"), (TIP_NPC, "Хиткий вартовий", "Npc")):
        C.names(lua_str(en), lua_str(uk), lua_str(route))
    for en, uk in ((TIP_ITEM, TIP_ITEM_UK), (TIP_SPELL, TIP_SPELL_UK)):
        got = tip(en)
        check("tip: a game name alone on a tooltip of Mastercraft's window takes the source's word", got == uk,
              (en, got))
    got = tip(WHO)
    check("tip: one word alone (a player's name) stays as it is", got == WHO, got)
    got = tip(TIP_NPC)
    check("tip: a name only the Npc route knows stays English", got == TIP_NPC, got)
    got = tip(NONE)
    check("tip: a name no source knows stays English", got == NONE, got)
    got = tip(TIP_ITEM, inside=False)
    check("tip: the same name on a tooltip outside Mastercraft's window stays English", got == TIP_ITEM, got)
    # dot: a tooltip line of ours with Mastercraft's " · " (OPEN-BOXES 2026-12-22): ours, no box in the file drawn
    for en, uk in DOT_NAMES + DOT_HELD[1:]:
        C.names(lua_str(en), lua_str(uk), lua_str("Item"))
    letters = lambda s: re.sub(r"[^A-Za-z0-9]", "", s)
    for en, uk in DOT_NAMES + DOT_HELD:
        got, box, held, hbox, refill, rbox, back, box2 = (txt(x) for x in T.dot(lua_str(en)))
        got, held, refill, back = (x or en for x in (got, held, refill, back))   # "" = the line left as it is
        if "\ud55c" in uk:
            check("dot: a letter no font of ours draws keeps the whole line English, no box",
                  not (box or hbox or rbox or box2) and got == held == refill == back == en,
                  (got, held, back, box, hbox, rbox, box2))
            continue
        check("dot: a tooltip line of ours with Mastercraft's mark our file lacks takes ours, no box",
              not box and got != en and CYR.search(got) and not LATIN.search(got.replace("Mastercraft", "")),
              (en, got, box))
        # held: the English (its marks through CharFix while in our font), no box; filled again while held: the same
        check("dot: key held, its English, no box (also with the mark in the English)",
              not hbox and not CYR.search(held) and letters(held) == letters(en), (en, held, hbox))
        check("dot: filled again while held, still its English, no box", not rbox and refill == held,
              (refill, rbox))
        # let go: ours again; an English with a letter our file lacks took its own font while held, so it stays
        want = en if "\ud55c" in en else got
        check("dot: let go, ours again (or English where ours left), no box", not box2 and back == want,
              (back, box2))
    errs = c.errors()
    check("shot1221 steps: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))
    was = bool(c.H.mccut.wasCut) if cut else True
    del c, C, G
    gc.collect()
    return was


def run(check, F, src):
    steps(check, F, src)
    gc.collect()


def mutants(check, F, src):
    for name, (f, old, new, step) in MUTANTS.items():
        k = read_text(os.path.join(session.REPO, F.MODULE, f)).count(old)
        if k != 1:
            check(f"mutant shot1221-{name}: its fix is in {f} once", False, f"found {k} times")
            continue
        got = []
        was = steps(lambda what, ok, detail="": got.append((what, ok)), F, src, (f, old, new))
        bad = [w for w, ok in got if not ok]
        check(f"mutant shot1221-{name}: {f} fix cut, '{step}' fails", was and any(step in w for w in bad),
              f"cut={was}; failed: {bad}")


if __name__ == "__main__":       # alone: python3 tools/harness/flow_mc_shot1221.py [--prove]
    import flow_mastercraft as F
    out = []

    def check(name, ok, detail=""):
        out.append((name, bool(ok), str(detail)))
    rows = F.rows()
    if not rows:
        print("skipped: Mastercraft is not installed")
        sys.exit(1)
    run(check, F, rows)
    if "--prove" in sys.argv:
        mutants(check, F, rows)
    for name, ok, detail in out:
        print(("ok    " if ok else "FAIL  ") + "mc: " + name + (f"  [{detail}]" if detail else ""))
    print(f"{sum(ok for _, ok, _ in out)}/{len(out)} passed")
    sys.exit(0 if all(ok for _, ok, _ in out) else 1)
