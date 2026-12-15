-- UADD_ForeverQuestPins: its Quest Finder's kept answers and its row and show-all tooltips (Finder.lua uses both).
-- An answer is kept by kind and text (and quest id): only whole ones, never one that waited (lesson 53).
local _, ns = ...
local U = UADD
local Lc = ns.Locale
local W = ns.FinderWords
local Ft = {}
ns.FinderTip = Ft

local MEMO = 2000
local Guard = Lc.Guard                           -- gives English back too, works after an off for errors (lesson 19)

-- Kept answers; emptied on every on and hold change (Forget).
local memo, memoN = {}, 0
function Ft.Ask(kind, fn, t, entry)
    local id = kind == "t" and type(entry) == "table" and entry.kind == "quest" and entry.questID or ""
    local k = kind .. tostring(id) .. "\1" .. t
    local m = memo[k]
    if m ~= nil then return m or nil end
    W.Unwait()
    local uk = fn(t, entry)
    if not W.Waited() then
        if memoN >= MEMO then memo, memoN = {}, 0 end
        memo[k] = uk or false
        memoN = memoN + 1
    end
    return uk
end
local Ask = Ft.Ask

function Ft.Forget() memo, memoN = {}, 0 end

local tipped = setmetatable({}, { __mode = "k" })
local put = setmetatable({}, { __mode = "k" })     -- tooltip line -> { its English, ours } we last wrote there

-- Its row and show-all tooltips: GameTooltip lines filled from the row's entry at each hover, swapped whole.
local english = false                                -- set by Retip while off goes on (still "on" then)
local function Tip(self)
    if not (GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self)) then return end
    if english or not ns.WordsWanted() then return end   -- it fills them in English at each hover
    local entry, pin = self.entry, false
    if entry == nil and type(self.GetParent) == "function" then      -- a row's Pin button: its row's entry
        local row = self:GetParent()
        if type(row) == "table" and rawget(row, "pin") == self then entry, pin = rawget(row, "entry"), true end
    end
    local changed = false
    for i = 1, math.min(GameTooltip:NumLines() or 0, 12) do
        local fs = rawget(_G, "GameTooltipTextLeft" .. i)
        local t = fs and U.Plain(fs:GetText())
        if type(t) == "string" and t ~= "" then
            local uk
            -- line 1: the entry's title, or (an enabled Pin button) its word "Pin"
            if i == 1 and type(entry) == "table" and not (pin and t ~= entry.title) then
                uk = Ask("t", W.Title, t, entry)
            else
                uk = Ask("l", W.Line, t)
            end
            if uk and uk ~= t then
                fs:SetText(uk)
                put[fs] = { t, uk }
                changed = true
            end
        end
    end
    if changed then GameTooltip:Show() end
end
local SafeTip = Guard(Tip)

-- Its tooltip shown now (on, off, the hold key): filled again by its own OnEnter, then ours when wanted.
function Ft.Retip(want)
    if not want then                                 -- its English on each line we wrote, shown or hidden
        local list = put
        put = setmetatable({}, { __mode = "k" })
        for fs, p in pairs(list) do
            if U.Plain(fs:GetText()) == p[2] then pcall(fs.SetText, fs, p[1]) end
        end
    end
    local owner = GameTooltip:GetOwner()
    if type(owner) ~= "table" or not tipped[owner] or not GameTooltip:IsShown() then return end
    local enter = owner:GetScript("OnEnter")
    english = not want
    if type(enter) == "function" then pcall(enter, owner) end
    english = false
    if want then SafeTip(owner) end
end

function Ft.TipOn(f)
    if tipped[f] then return end
    tipped[f] = true
    U.HookScript(f, "OnEnter", SafeTip)
end
