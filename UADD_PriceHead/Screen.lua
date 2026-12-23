-- UADD - PriceHead: its own frames, by the core walker (U.Walk): each text that is a whole text of ours shows our
-- Ukrainian in UADD's Cyrillic font; off and the hold key give the English back where ours still shows (lesson 23).
--   * The save prompt and the save button, by name. Both are made on first use: a new frame with its name prefix
--     starts a walk (lesson 2).
--   * The line under a recipe in the profession window: a frame with no name, made when that window first opens. It is
--     looked for among the recipe form's children by what it shows (a text our words know), and only its one text is
--     given to the walker. PriceHead sets that text's font and then its text at each recipe: the walker's SetText hook
--     puts ours on again over the new font (lessons 83, 95).
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD

local S = {}
ns.Screen = S

local ROOTS = { "PriceHeadSavePrompt", "PriceHeadSaveButton" }
local RETRY, TRIES = 1, 5                          -- a name not known yet: asked again, seconds and times

local craft, formHooked, tries                     -- the line's FontString; the form we hooked; asks left

local W
local function Again()
    if craft and ns.WordsWanted() then W.Apply(craft) end
end

W = U.Walk({
    key = "ph",
    title = "PriceHead",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = ROOTS,
    Lookup = function(en, fs)
        local uk = ns.Words.Translate(en)
        if uk or not ns.Words.Waited() then
            if fs == craft then tries = TRIES end
            return uk
        end
        if fs == craft and (tries or TRIES) > 0 and C_Timer and C_Timer.After then
            tries = (tries or TRIES) - 1
            C_Timer.After(RETRY, ns.Guard(Again))
        end
        return nil, false
    end,
    prefix = "PriceHead",
    font = true,
})
S.W = W

-- ── The profession window's line ─────────────────────────────────────────────────────────────

local function Form()
    local f = rawget(_G, "ProfessionsFrame")
    f = type(f) == "table" and f.CraftingPage
    f = type(f) == "table" and f.SchematicForm
    return type(f) == "table" and type(f.GetChildren) == "function" and f or nil
end

local function IsLine(frame)
    if type(frame) ~= "table" or type(frame.text) ~= "table" or type(frame.text.GetText) ~= "function" then return nil end
    if type(frame.GetName) == "function" and frame:GetName() ~= nil then return nil end
    local t = U.Plain(frame.text:GetText())
    if not t or t == "" then return nil end
    return ns.Words.IsCraft(t) and frame.text or nil
end

local function Find()
    if craft or not ns.On() then return end
    local form = Form()
    if not form then return end
    for _, child in ipairs(U.Children(form)) do
        local fs = IsLine(child)
        if fs then
            craft = fs
            W.Hook(fs)
            return
        end
    end
end
local function SafeFind() U.SafeCall(Find) end

local function Soon()
    if craft or not ns.On() then return end
    if C_Timer and C_Timer.After then C_Timer.After(0, SafeFind) else SafeFind() end
end

-- No price on the first recipe: no text to know the line by. So each recipe shown asks again, until it is found.
local function Opened()
    Soon()
    local form = Form()
    if craft or not form or formHooked == form or type(form.Init) ~= "function" then return end
    formHooked = form
    hooksecurefunc(form, "Init", ns.Guard(Soon))
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("TRADE_SKILL_SHOW")
ev:SetScript("OnEvent", function() if ns.On() then U.SafeCall(Opened) end end)

-- ── On, off, the hold key ────────────────────────────────────────────────────────────────────

function S.Install()
    if not ns.On() then return end
    W.Install()
    U.SafeCall(Opened)
end
-- On: walk again; off or held: the English back where ours shows.
function S.Sync() W.Sync() end
function S.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
end
function S.Later() W.Later() end
function S.Count() return W.Count() end
function S.Shown() return W.Shown() end
function S.Craft() return craft end                 -- for the checks
