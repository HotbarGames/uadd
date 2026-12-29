-- UADD - OneForAll: the loot lines of its loot feed beside the character ("+<item>", "+<n> <item>": QoL.lua lootMessage,
-- feedAdd). Called by Cards.lua W.FeedSkill for a line that is no skill-up. Nothing of OneForAll's is written but that
-- label's width, and only while ours shows on it.
--
-- The owner's shot of 2026-12-28 (lesson 56 again): only the feed's skill lines were read, so each looted item's name was
-- English. The sign and the count stay as they are; the name comes from the Item route alone (ClassicUA, then UALL
-- Forever), never ours; no source: the whole line English. Money lines ("+" and coin pictures) are not asked.
--   * The item's id is lost by the time the feed writes its line. ClassicUA answers by id at once, in a fight too
--     (lesson 103), so the id is kept from the same loot message (its link), else asked from the game by the name.
--     OneForAll may hear that message before us: a line still waiting is asked again when its id comes.
--   * UALL Forever's names not asked before say "not now" in a fight: no scan there. Such a name is asked once after the
--     fight (at most MANY), so its next drop is ours at once, in the next fight too.
--   * Its label is 226 wide with no wrap; right of it is only the game's world. While ours shows it may run on to the
--     screen's edge (at most MOST); a name longer than that stays English (Fit.lua). Words never shrink (lesson 5).

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub
local W = ns.Words
local P, T = W.P, W.CardWait
local CYR = "[\208-\210]"
local FEED = "OneForAllLootFeed"
local MANY, LINKS = 40, 200                        -- names asked after a fight; ids kept
local BASE, ICON, EDGE, MOST = 226, 28, 8, 420     -- its label's width; where it starts; the screen's edge; ours at most

local F = {}
W.Feed = F

-- Plain tables (its rows are pooled and kept, about 10)
local links, linked = {}, 0                        -- item name -> its id, from the loot messages
local waits = {}                                   -- label -> its English line, no answer yet
local later, laterN, after = {}, 0, false          -- names a source said "not now" to in a fight
local wide, hooked, busy = {}, {}, false           -- label -> { uk = ours, room, w = the width we set }

local function Num(f, m)                           -- f:m() as a plain number, else nil (lesson 98)
    local fn = U.CanRead(f) and f[m]
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, f)
    if not ok or U.Secret(v) or type(v) ~= "number" then return nil end
    return v
end
local function Text(fs)
    local ok, t = pcall(fs.GetText, fs)
    return ok and U.Plain(t) or nil
end

local function InFight() return type(InCombatLockdown) == "function" and U.Yes(InCombatLockdown()) end

-- Up to the screen's edge. The feed's own left side, not the label's: a new row gets its place only after its text.
function F.Room()
    local f, ui = rawget(_G, FEED), rawget(_G, "UIParent")
    local left, fs = Num(f, "GetLeft"), Num(f, "GetEffectiveScale")
    local right, us = Num(ui, "GetRight"), Num(ui, "GetEffectiveScale")
    if not (left and right and fs and us) or fs <= 0 then return BASE end
    return math.max(BASE, math.min(MOST, math.floor(right * us / fs - left - ICON - EDGE)))
end

local function Check(fs)
    local e = wide[fs]
    if not e or busy then return end
    local want
    if Text(fs) == e.uk and ns.On() then want = e.room elseif e.w then want = BASE end
    if not want or want == e.w then return end
    e.w = want ~= BASE and want or nil
    busy = true
    local ok, err = pcall(fs.SetWidth, fs, want)
    busy = false
    if not ok then error(err, 0) end
end
local function OnText(fs) if wide[fs] and not busy then U.SafeCall(Check, fs) end end

local function Widen(fs, uk, room)
    local e = wide[fs]
    if not e then e = {} wide[fs] = e end
    e.uk, e.room = uk, room
    if not hooked[fs] then
        hooked[fs] = true
        hooksecurefunc(fs, "SetText", OnText)
    end
end

local function Apply(fs, en)                       -- a waiting line once more, while it still shows that English
    local S = ns.Screen
    if Text(fs) ~= en or not (S and S.W and S.W.Apply) then waits[fs] = nil return end
    S.W.Apply(fs)
end
local function Waiting(name)                       -- those lines (name: of that item only), then asked again
    local list = {}
    for fs, en in pairs(waits) do
        if not name or sub(en, -#name) == name then list[#list + 1] = fs end
    end
    for _, fs in ipairs(list) do if waits[fs] then Apply(fs, waits[fs]) end end
end

local function AfterFight()
    if U.AfterCombat(AfterFight) then return end
    after = false
    local list = later
    later, laterN = {}, 0
    if not ns.On() then return end
    for name, id in pairs(list) do T.NotNow(true, name, id or nil) end   -- the core keeps each answer
    Waiting()
end

local function Id(name)                            -- its id, only when the game names that id so ("... of the Bear": none)
    return T.IdOf(links[name], name) or T.ItemId(nil, name)
end

local function Bare(s)                             -- a bare game name (lessons 20, 25)
    return s and #s <= 80 and not find(s, "[|%[%(%)\n]") and not find(s, "^%s") and not find(s, "%s$")
end
local function Ask(name)                           -- ours for the item, or nil and its id
    local id = Id(name)
    P.asked = true                                 -- a game name: a miss now may be an answer later
    local ok, uk = pcall(P.Item, name, id)
    if ok and type(uk) == "string" and uk ~= name and find(uk, CYR) and not find(uk, "|", 1, true) then return uk, id end
    return nil, id
end

local function Lost(fs, s, why)                    -- why it is English (lesson 108), once no id came with its message
    if not (U.MissedOn and U.MissedOn() and C_Timer and C_Timer.After) then return end
    C_Timer.After(0, function()
        if ns.On() and waits[fs] == s and Text(fs) == s then U.Lost("oneforall", s, why, fs) end
    end)
end

-- fs: the feed's label, s: its line. nil: no loot line (money: as before); false: English, asked again when it can be.
function W.FeedLoot(fs, s)
    waits[fs] = nil
    if sub(s, 1, 1) ~= "+" or #s > 120 or find(s, "|", 1, true) then return nil end
    local all = sub(s, 2)
    local n, name = all:match("^(%d+ )(.+)$")
    if not n or Id(all) then n, name = "", all end -- "10 Pound Mud Snapper" is one name, not ten of it
    if not Bare(name) then return false end
    local uk, id = Ask(name)
    if not uk and n ~= "" then
        uk = Ask(all)
        if uk then n, name = "", all end
    end
    if uk then
        uk = "+" .. n .. uk
        local room = F.Room()
        if not ns.Fit.Room(fs, s, uk, room) then return false end   -- too long: English (Fit.Room keeps why)
        T.Done(fs)
        Widen(fs, uk, room)
        return uk
    end
    waits[fs] = s
    local wait = T.NotNow(true, name, id)
    if wait and InFight() then
        if later[name] == nil and laterN < MANY then later[name], laterN = id or false, laterN + 1 end
        if not after then after = true AfterFight() end
    elseif wait then
        T.Later(fs, s, true)
    end
    Lost(fs, s, wait and "later" or "route")
    return false
end

-- The loot message itself: each link's name and id. A line OneForAll wrote before us is asked again.
function F.OnLoot(msg)
    local s = U.Plain(msg)
    if type(s) ~= "string" or not find(s, "|Hitem:", 1, true) then return end
    for id, name in s:gmatch("|Hitem:(%d+)[^|]*|h%[([^%]|]+)%]|h") do
        if links[name] == nil then
            if linked >= LINKS then links, linked = {}, 0 end
            linked = linked + 1
        end
        links[name] = tonumber(id)
        if next(waits) then Waiting(name) end
    end
end

local ear
function F.Install()
    if not ns.On() then return end
    if not ear then
        ear = CreateFrame("Frame")
        ear:SetScript("OnEvent", function(_, _, msg) if ns.On() then U.SafeCall(F.OnLoot, msg) end end)
    end
    ear:RegisterEvent("CHAT_MSG_LOOT")
end
function F.Remove() if ear then ear:UnregisterEvent("CHAT_MSG_LOOT") end end
