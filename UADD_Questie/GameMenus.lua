-- UADD - Questie: the game's own words outside the Journey: YES / NO / CLOSE under Questie's questions, CANCEL in its
-- menus, the values of a few dropdowns in its options, OKAY beside a text box, DAILY / WEEKLY in a pin's tooltip.
-- How a word is known and swapped: GameWords.lua. Each has its own spot here; nothing is looked for on the screen.

local _, ns = ...
local U = UADD
local W = ns.GameWords
local M = {}
ns.GameMenus = M

-- A question: its frame is Questie's own, one per question, its buttons as wide as their words (Dialog.lua Resize).
-- Its text is ours from Questie's l10n table, in a game font: ControlFont.lua lets its font follow the text (boxes
-- else, docs/OPEN-BOXES.md 2026-12-27; after an off too, a question may still be in Ukrainian).
local function Popup(out)
    local frame = out[1]
    if type(frame) ~= "table" then return end
    ns.ControlFont.Label(frame.Text)
    local one = frame.Button1 and (W.Fix(frame.Button1, "YES", nil, true) or W.Fix(frame.Button1, "CLOSE", nil, true))
    local two = frame.Button2 and (W.Fix(frame.Button2, "NO", nil, true) or W.Fix(frame.Button2, "CLOSE", nil, true))
    if (one or two or W.Cyr(U.Plain(frame.Text:GetText()))) and type(frame.Resize) == "function" then frame:Resize() end
end

local function Menu(a)
    for _, entry in ipairs(type(a[1]) == "table" and a[1] or {}) do
        if type(entry) == "table" then entry.text = W.At(entry.text, "CANCEL") end
    end
end

-- A dropdown's list { value = its text }. A text that is its own value is a name (a profile, a font): never touched
-- (lesson 13).
local function Value(text)
    if type(text) ~= "string" then return text end
    local icon, word = text:match("^(|T[^|]*|t )(.+)$")
    return (icon or "") .. W.At(word or text, "NONE", "SELF_HIGHLIGHT_MODE_OUTLINE", "MASTER_VOLUME", "MUSIC_VOLUME",
        "FX_VOLUME", "AMBIENCE_VOLUME", "DIALOG_VOLUME", "DEFAULT", "CLOSE", "SETTINGS")
end

function M.Values(options)
    if type(options) ~= "table" or not W.Ours() then return options end
    local out = {}
    for value, text in pairs(options) do out[value] = value == text and text or Value(text) end
    return out
end

local done = setmetatable({}, { __mode = "k" })     -- items whose list is ours to look through
local function Item(a)
    local item = a[2]
    if type(item) ~= "table" or done[item] or item.type ~= "dropdown" or item.options == nil then return end
    done[item] = true
    local own = item.options
    item.options = function(...)
        local options = own
        if type(own) == "function" then options = own(...) end
        local ok, ours = pcall(M.Values, options)
        if not ok then W.Fault(ours) return options end
        return ours
    end
end

local EDGE = 8                                      -- pixels: the button's own ends
local function Okay(out)
    local button = type(out[1]) == "table" and rawget(out[1], "okBtn")
    if type(button) == "table" then W.Fix(button, "OKAY", button:GetWidth() - EDGE, true) end
end

-- "(Daily)" after a quest's name on a map pin: Questie's words around it are ours already.
local function Rows(a)
    if not W.Ours() or type(a[3]) ~= "table" then return end
    for _, name in ipairs({ "DAILY", "WEEKLY" }) do
        local en, uk = W.Pair(name)
        for _, row in ipairs(en and a[3] or {}) do
            local text = type(row) == "table" and row.rightText
            local at, to = nil, nil
            if type(text) == "string" then at, to = text:find("(" .. en .. ")", 1, true) end
            if at then row.rightText = text:sub(1, at) .. uk .. text:sub(to) end
        end
    end
end

function M.Install()
    W.Around("QuestiePopup", "Show", nil, Popup)
    W.Around("QuestieMenuBuilder", "Show", Menu)
    W.Around("QuestieOptionsControls", "Create", Item, Okay)
    W.Around("TooltipLayout", "Render", Rows)
end
