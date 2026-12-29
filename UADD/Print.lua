-- UADD: the one print handler every module shares (docs/LESSONS3.md, lesson 35).
--
-- print() hands its values to the game's print handler (getprinthandler / setprinthandler). A module that
-- translates an addon's printed lines adds a handler here with U.PrintHook(o) -> { Start, Stop, Active, Count };
-- no module calls setprinthandler itself (tools/test_hook_guards.py).
--   * A print of one string reaches o.line(text) (under U.SafeCall), only when U.Plain says it is a plain
--     string; o.line returns the new text, or nil / text to leave it. The first hook that changes it wins.
--   * Every other print (several values, no string, a secret line, an error in our code) goes to the old
--     handler untouched, exactly once.
--   * Ours goes on with the first Start and comes off when no hook is on and nobody set a handler after us
--     (then ours stays in their chain and passes every print through as it is).
--   * In an instance (a BG) ours is off, as U.ChatHook's chat wrap (UADD/Lines.lua): there printed lines can
--     be secret, and code of ours on the game's print path taints it. Ours on top: the old handler goes back.
--     Another addon set one after us: theirs stays, ours only passes prints through. It goes on again outside
--     (PLAYER_ENTERING_WORLD, ZONE_CHANGED_NEW_AREA). Our printed lines stay English in an instance.
-- A client without getprinthandler / setprinthandler: printed lines stay English.

local U = UADD
local hooks, nLive = {}, 0
local had, on, inside, busy = nil, false, false, false  -- had: the handler before ours; on: ours set (maybe under theirs)

local function Pick(text)
    if not U.Plain(text) then return nil end
    for i = 1, #hooks do
        local h = hooks[i]
        if h.live then
            local ok, out = U.SafeCall(h.line, text)
            if ok and type(out) == "string" and out ~= text then h.count = h.count + 1 return out end
        end
    end
end

local function Printed(...)
    local old = had
    if nLive > 0 and not inside and not busy and select("#", ...) == 1 and type((...)) == "string" then
        busy = true
        local ok, out = pcall(Pick, (...))
        busy = false
        if ok and type(out) == "string" and U.ChatDraws(rawget(_G, "DEFAULT_CHAT_FRAME"), out) then return old(out) end
    end
    return old(...)
end
U.PrintWrapped = Printed                                 -- for the checks

local function Api()
    local get, set = rawget(_G, "getprinthandler"), rawget(_G, "setprinthandler")
    if type(get) ~= "function" or type(set) ~= "function" then return nil end
    return get, set
end

local function Set()
    if on then return true end                           -- set already (maybe under a later handler)
    inside = U.InInstance()
    if inside then return false end                      -- never in an instance (see above)
    local get, set = Api()
    if not get then return false end
    local old = get()
    if old == Printed and had then on = true return true end     -- another addon put ours back on top
    if type(old) ~= "function" or old == Printed then return false end
    had = old
    set(Printed)
    on = true
    return true
end

-- force: off while hooks are on (an instance). Set after us: we stay in their chain, passing all.
local function Unset(force)
    if (nLive > 0 and not force) or not on then return end
    local get, set = Api()
    if not get or get() ~= Printed then return end
    set(had)                                             -- had stays: a chain that kept ours still reaches it
    on = false
end

-- In an instance: off. Outside, with a hook on: on again.
local function Sync()
    inside = U.InInstance()
    if inside then Unset(true) elseif nLive > 0 then Set() end
end
U.PrintSync = Sync                                       -- for the checks
do
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    ev:SetScript("OnEvent", function() pcall(Sync) end)
end

-- ── A chat window whose font has no Ukrainian letters (docs/LESSONS18.md lesson 114) ───────────────────────────
-- An addon can set a Latin file on the chat windows by hand (BetterBlizzFrames, EllesmereUI): every Ukrainian line
-- there is boxes, and a printed line cannot change. The chat's font is the player's: never changed by us, and no line
-- another addon prints is ever touched. So, only when the font SURELY cannot draw the line (a font nobody can judge
-- draws it, as before):
--   * a line a module translated (above, and U.ChatHook in Lines.lua) goes out as the addon wrote it, English;
--   * UADD's own messages (U.Print) have no English: they go out in Latin letters (U.ChatLatin);
--   * what an addon prints from its own table that we filled: its module asks U.ChatDraws (UADD_Questie/ChatWords.lua).
local CYR, ASKS, WAIT = "[\208\209\210][\128-\191]", 5, 10
-- The client's own chat font, ARIALN, has Cyrillic itself (U.IsCyrFont). No other standard file is let through as "a game
-- family, its Cyrillic member draws": an addon sets FRIZQT__ by hand on the window and on ChatFontNormal, the two name
-- the same file, and no member draws.
local known, asked = {}, {}                              -- file -> true / false; file -> { n = asks, at = not before }

local function Low(path) return type(path) == "string" and (path:gsub("/", "\\"):lower()) or nil end

-- A file the glyph table does not know, by width: without Cyrillic a narrow and a wide letter are the same box. nil:
-- cannot be told now (not loaded yet?), asked again up to ASKS times, each at another size (BoxGuard.lua keeps a width).
local function ByWidth(path, low)
    local a, W = asked[low] or { n = 0, at = 0 }, U.BoxWidth
    asked[low] = a
    if a.n >= ASKS or GetTime() < a.at then return nil end
    a.n, a.at = a.n + 1, GetTime() + WAIT
    local size = 19 + a.n
    local n, w = W(path, size, "", "іііііі"), W(path, size, "", "шшшшшш")
    local ln, lw = W(path, size, "", "iiiiii"), W(path, size, "", "WWWWWW")
    if n and w and ln and lw and lw > ln * 1.2 then return math.abs(w - n) > 0.05 * w end
end

local function Judge(frame, text)
    local path = type(frame) == "table" and frame.GetFont and frame:GetFont()
    if type(path) ~= "string" or U.IsCyrFont(path) then return true end
    local low = Low(path)
    local yes = known[low]
    if yes == nil then
        yes = UADD.GlyphHas(path, 0x456)
        if yes == nil then yes = ByWidth(path, low) end
        known[low] = yes                                 -- nil: not kept
    end
    if yes == false then return false end
    return not (text:find("\210[\144\145]") and UADD.GlyphHas(path, 0x491) == false)       -- ґ: a Russian-only font
end

-- false: this chat window would surely show `text` as boxes.
function U.ChatDraws(frame, text)
    if type(text) ~= "string" or not text:find(CYR) then return true end
    local ok, yes = pcall(Judge, frame, text)
    return not ok or yes ~= false
end

-- The state's table of 2010; ы э ъ ё, which it lacks, for a name. START: a letter that differs at a word's start.
local LATIN, START = {}, { ["є"] = "ye", ["Є"] = "Ye", ["ї"] = "yi", ["Ї"] = "Yi", ["й"] = "y", ["Й"] = "Y", ["ю"] = "yu",
    ["Ю"] = "Yu", ["я"] = "ya", ["Я"] = "Ya" }
for low, up, l in ("а А a б Б b в В v г Г h ґ Ґ g д Д d е Е e є Є ie ж Ж zh з З z и И y і І i ї Ї i й Й i к К k л Л l "
    .. "м М m н Н n о О o п П p р Р r с С s т Т t у У u ф Ф f х Х kh ц Ц ts ч Ч ch ш Ш sh щ Щ shch ь Ь - ю Ю iu "
    .. "я Я ia ы Ы y э Э e ъ Ъ - ё Ё yo "):gmatch("(%S+) (%S+) (%S+) ") do
    l = l == "-" and "" or l
    LATIN[low], LATIN[up] = l, l:sub(1, 1):upper() .. l:sub(2)
end
local SKIP = { H = "|h", T = "|t", A = "|a", K = "|k" }  -- a link's data, a texture, an atlas, a hidden name: as they are

local function Letters(s)
    if not s:find(CYR) then return s end
    s = s:gsub("\226\128\153", "'"):gsub("(" .. CYR .. ")'([\208-\210])", "%1%2"):gsub("\202\188", "")    -- м'я: mia
    s = s:gsub("зг", "zgh"):gsub("Зг", "Zgh"):gsub("ЗГ", "ZGH")
    return (s:gsub("()(" .. CYR .. ")", function(at, c)
        local b, a = at > 2 and s:byte(at - 2) or 0, at > 1 and s:sub(at - 1, at - 1) or ""
        return not (b >= 208 and b <= 210) and not a:find("%a") and START[c] or LATIN[c] or "?"
    end))
end

function U.ChatLatin(text)
    local out, at, from = {}, 1, 1
    while true do
        local i = text:find("|", from, true)
        if not i then break end
        local close, _, e = SKIP[text:sub(i + 1, i + 1)], nil, nil
        if close then _, e = text:find(close, i + 2, true) end
        if e then
            out[#out + 1] = Letters(text:sub(at, i - 1))
            out[#out + 1] = text:sub(i, e)
            at, from = e + 1, e + 1
        else
            from = i + 2                                 -- "||", a colour
        end
    end
    out[#out + 1] = Letters(text:sub(at))
    return table.concat(out)
end

function U.PrintHook(o)
    local h = { line = o.line, live = false, count = 0 }
    hooks[#hooks + 1] = h
    local P = {}
    function P.Start()
        if h.live then Set() return end
        if not Set() and not inside then return end      -- in an instance: on, set when we leave it
        h.live, nLive = true, nLive + 1
    end
    function P.Stop()
        if h.live then h.live, nLive = false, nLive - 1 end
        Unset()
    end
    function P.Active() return h.live and on and not inside end
    function P.Count() return h.count end
    return P
end
