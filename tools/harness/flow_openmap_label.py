"""UADD_OpenMap on the World Map's hover label, where OpenMap writes its own parts (the stand-in:
tools/harness/openmap/Label.lua): a zone's name with its level range in colour, and its fishing line.

A plain name is the game's and stays as UALL Forever makes it. A name with OpenMap's levels is whole
Ukrainian in UALL Forever's own word for the zone (the one its plain label shows), else a name other
modules saved; a zone with neither stays whole English. "Fishing N" is «Риболовля N» (the glossary's
word), in its colour. The hold key, combat and "/uadd openmap off" give OpenMap's English back.
Called from flow_openmap.in_game.
"""
import re

from loader import lua_str, txt

CYR = re.compile("[Ѐ-ӿ]")
HELD = 0.3
TIRISFAL, RFK, NOWHERE = "Tirisfal Glades", "Razorfen Kraul", "Zorp Blatter"
RED, GREEN = "|cffff8040", "|cff40ff40"
FISH = GREEN + "Fishing 25|r"

LUA = r"""
local M = HARNESS.om
local S = function() return OpenMapStandIn end
function M.hover(name, range, color, fish) S().Hover(name, range, color, fish) end
function M.label() return S().label.Name:GetText(), S().label.Description:GetText() end
function M.labelFont() return (S().label.Name:GetFont()) end
function M.isCyr(path) return UADD.IsCyrFont(path) and true or false end
function M.zone(en)
    local uk = UADD.UALL and UADD.UALL.Zone and UADD.UALL.Zone(en)
    if type(uk) == "string" and uk:find("[\208\209]") then return uk end
    return UADD.CachedName("zones", en)
end
function M.uallf() return (UADD.UALL and UADD.UALL.Zone and UADD.UALL.Zone("Tirisfal Glades")) ~= nil end
function M.glossary(id) return UADD.Glossary.Text(id) end
function M.cuaOff() if CUA_LABEL then CUA_LABEL.on = false end end
"""


def _shown(M, name, range_=None, color=RED, fish=FISH):
    M.hover(lua_str(name) if name else None, lua_str(range_) if range_ else None, lua_str(color),
            lua_str(fish) if fish else None)
    a, b = M.label()
    return txt(a), txt(b)


def run(s, M, check):
    s.lua.execute(LUA)
    M.map(True)
    fishing = txt(M.glossary("prof.fishing"))
    fish_uk = f"{GREEN}{fishing} 25|r"
    plain = _shown(M, TIRISFAL, fish=None)[0]
    zone_uk, rfk_uk = txt(M.zone(lua_str(TIRISFAL))), txt(M.zone(lua_str(RFK)))
    if M.uallf():
        check("map label, a plain zone name: left to UALL Forever (its own word, not ours)",
              plain == zone_uk and CYR.search(plain or ""), [plain, zone_uk])
    else:
        check("map label, a plain zone name: left as it is (no UALL Forever here)", plain == TIRISFAL, plain)

    got = _shown(M, TIRISFAL, "1-10")
    want = (f"{zone_uk} {RED}(1-10)|r", fish_uk) if zone_uk else (f"{TIRISFAL} {RED}(1-10)|r", fish_uk)
    check("map label: the zone with OpenMap's levels, and its fishing line, whole Ukrainian",
          got == want and fishing and (not zone_uk or CYR.search(got[0])), {"got": got, "want": want})
    font = txt(M.labelFont())
    check("map label: in a font with Ukrainian letters", M.isCyr(lua_str(font)), font)
    got = _shown(M, RFK, "24", color="|cffffd100", fish="|cffff4040Fishing 1|r")
    want = (f"{rfk_uk} |cffffd100(24)|r", f"|cffff4040{fishing} 1|r")
    check("map label: one level, another colour; a name other modules saved", rfk_uk and got == want,
          {"got": got, "want": want})
    got = _shown(M, NOWHERE, "1-10")
    check("map label: a zone nobody has a word for stays whole English; the fishing line is its own",
          got == (f"{NOWHERE} {RED}(1-10)|r", fish_uk), got)

    _shown(M, RFK, "24-33")
    M.key(True)
    M.wait(HELD)
    now = [txt(x) for x in M.label()]
    held = _shown(M, RFK, "24-33")
    M.key(False)
    M.wait(0.1)
    back = _shown(M, RFK, "24-33")
    check("map label, hold key: OpenMap's English at once and on the next frame; Ukrainian on release",
          now == list(held) == [f"{RFK} {RED}(24-33)|r", FISH] and back == (f"{rfk_uk} {RED}(24-33)|r", fish_uk),
          [now, held, back])
    M.combat(True)
    fought = _shown(M, RFK, "24-33")
    M.combat(False)
    check("map label in combat: left as OpenMap set it", fought == (f"{RFK} {RED}(24-33)|r", FISH), fought)

    s.uadd("openmap off")
    off = [txt(x) for x in M.label()]
    again = _shown(M, RFK, "24-33")
    font = txt(M.labelFont())
    check("map label, /uadd openmap off: English back at once and after, the label's own font back",
          off == list(again) == [f"{RFK} {RED}(24-33)|r", FISH] and not M.isCyr(lua_str(font)),
          [off, again, font])
    s.uadd("openmap on")
    on = _shown(M, RFK, "24-33")
    check("map label, /uadd openmap on: Ukrainian again", on == (f"{rfk_uk} {RED}(24-33)|r", fish_uk), on)
    classicua(s, M, check, rfk_uk)
    _shown(M, None)   # the cursor off the map: the label is empty


# A HARNESS STAND-IN for ClassicUA's world-map label hook on Forever (its frame_hooks.lua, hook_forever_zone_text):
# a SetText hook on the label's Name, put on after ours (ClassicUA hooks at PLAYER_ENTERING_WORLD, we at
# PLAYER_LOGIN). It cuts the text at the first colour code, swaps the name for its word and sets "<word><levels>"
# again, with its own flag down meanwhile. It does not know the hold key. Off (CUA_LABEL.on = false) after the step.
CUA_HOOK = r"""
CUA_LABEL = { on = true, words = { ["Stranglethorn Vale"] = "Терниста долина" } }
local allowed = true
hooksecurefunc(OpenMapStandIn.label.Name, "SetText", function(self, text)
    if not CUA_LABEL.on or not allowed or type(text) ~= "string" then return end
    local name, levels = text:match("^(.-)(|c.*)$")
    name = name or text
    local uk = CUA_LABEL.words[(name:gsub("^%s+", ""):gsub("%s+$", ""))] or name
    if uk ~= name then allowed = false self:SetText(uk .. (levels or "")) allowed = true end
end)
"""
STV, STV_UK = "Stranglethorn Vale", "Терниста долина"


def classicua(s, M, check, rfk_uk):
    """ClassicUA's own hook writes its word over OpenMap's zone line ("Терниста долина(30-45)", the owner,
    2026-11-21). The hold key must still give OpenMap's whole English, at once and on each frame, also for a
    zone the cursor reaches while held; Ukrainian again on release; never a Ukrainian name with English around."""
    s.lua.execute(lua_str(CUA_HOOK))
    en = f"{STV} {RED}(30-45)|r"
    cua = f"{STV_UK}{RED}(30-45)|r"
    try:
        normal = _shown(M, STV, "30-45")[0]
        check("map label with ClassicUA's hook: whole Ukrainian",
              normal is not None and CYR.search(normal) and normal.endswith(f"{RED}(30-45)|r")
              and STV not in normal, normal)
        M.key(True)
        M.wait(HELD)
        now = txt(M.label()[0])
        held = _shown(M, STV, "30-45")[0]
        moved = _shown(M, RFK, "24-33")[0]
        held2 = _shown(M, STV, "30-45")[0]
        M.key(False)
        M.wait(0.1)
        back = _shown(M, STV, "30-45")[0]
        rfk = _shown(M, RFK, "24-33")[0]
        check("map label with ClassicUA's hook, hold key: OpenMap's English at once, each frame and on another "
              "zone; Ukrainian on release",
              [now, held, moved, held2] == [en, en, f"{RFK} {RED}(24-33)|r", en] and back == cua
              and rfk == f"{rfk_uk} {RED}(24-33)|r", [now, held, moved, held2, back, rfk])
        s.uadd("openmap off")
        M.key(True)
        M.wait(HELD)
        off = _shown(M, STV, "30-45")[0]
        M.key(False)
        M.wait(0.1)
        s.uadd("openmap on")
        check("map label with ClassicUA's hook, /uadd openmap off and the key held: ClassicUA's line left alone",
              off == cua, off)
    finally:
        M.cuaOff()


# The label's own font after "/uadd openmap off" (oracle case 2, 2026-12-04; docs/LESSONS2.md lesson 18). The label's
# texts are on the game's font families (openmap/Label.lua), so ours goes on through our object and the family goes
# back on off; never its Latin file by path, which pins it, and ClassicUA's Ukrainian over OpenMap's line then draws
# as boxes. A made-up zone and word (harness only), saved as other modules save names (U.CachedName).
FAMILY_LUA = r"""
local M = HARNESS.om
function M.seedZone(en, uk)
    UADD_DB = type(UADD_DB) == "table" and UADD_DB or {}
    UADD_DB.modules = type(UADD_DB.modules) == "table" and UADD_DB.modules or {}
    local dj = type(UADD_DB.modules.dj) == "table" and UADD_DB.modules.dj or {}
    UADD_DB.modules.dj = dj
    dj.cache = type(dj.cache) == "table" and dj.cache or {}
    dj.cache.zones = type(dj.cache.zones) == "table" and dj.cache.zones or {}
    dj.cache.zones[en] = uk
end
-- the label's Name draws Cyrillic: a Cyrillic file on it, or no hand-set file and a family with a Cyrillic member
function M.labelDrawsCyr()
    local fs = OpenMapStandIn.label.Name
    if UADD.IsCyrFont((fs:GetFont())) then return true end
    local o = fs:GetFontObject()
    return not rawget(fs, "__hand") and type(o) == "table" and rawget(o, "__cyrMember") == true
end
"""
ZORP_UK = "Зорпова низина"


def family_off(s, M, check):
    """In a light game (flow_openmap_hold.py): ours on the label through its family, the family back on off, and
    ClassicUA's word over OpenMap's line after the off still in a font with Cyrillic."""
    s.lua.execute(LUA)
    s.lua.execute(lua_str(FAMILY_LUA))
    s.lua.execute(lua_str(CUA_HOOK))
    M.seedZone(lua_str(NOWHERE), lua_str(ZORP_UK))   # ours only: ClassicUA's stand-in knows STV alone
    M.map(True)
    try:
        on = _shown(M, NOWHERE, "1-10", fish=None)[0]
        drawn_on = M.labelDrawsCyr()
        s.uadd("openmap off")              # English back on the label, then its own font (ours off the line)
        en = txt(M.label()[0])
        ours_off = M.isCyr(lua_str(txt(M.labelFont())))
        off = _shown(M, STV, "30-45", fish=None)[0]
        drawn_off = M.labelDrawsCyr()
        check("map label after /uadd openmap off: ClassicUA's word over OpenMap's line in a font with Cyrillic "
              "(the label's family back, never its Latin file by path)",
              on == f"{ZORP_UK} {RED}(1-10)|r" and drawn_on and en == f"{NOWHERE} {RED}(1-10)|r" and not ours_off
              and off == f"{STV_UK}{RED}(30-45)|r" and drawn_off,
              [on, drawn_on, en, ours_off, off, drawn_off, txt(M.labelFont())])
    finally:
        s.uadd("openmap on")
        M.cuaOff()
        M.seedZone(lua_str(NOWHERE), None)
        _shown(M, None)
