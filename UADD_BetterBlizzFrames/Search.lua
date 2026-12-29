-- UADD - BetterBlizzFrames: its search box finds our words too (decision 4). The addon compares what the player typed
-- with its stored English, but reads extra words from a list on the setting itself (searchExtraTerms; checkboxes and
-- dropdowns): there go our label and tooltip words, as written and in small letters (string.lower leaves Cyrillic as it
-- is). Off, or its own "English only" setting: our words go out of the list, and a list we made goes too.
--   * Sliders: the addon reads no such list for them, only their tooltip's fields. One of them, tooltipCVarName, it hands
--     on to a tooltip only when the slider has a main text too. So a slider with neither gets our words there, and they
--     are never drawn. A slider with a main text (and the one searchable button) would draw them: it is found by its
--     English name only, on purpose. The label holds the value ("Label: 12"): that part is left out. It may be written
--     after the slider was met: asked again when its text comes (Late).
--   * Never drawn, never saved: the list and that field are only read by its search.
-- The walker meets every widget of its pages; Seen is asked for each one (Screen.lua).

local _, ns = ...
local U = UADD
local find, gsub = string.find, string.gsub

local Sr = {}
ns.Search = Sr

local put = setmetatable({}, { __mode = "k" })     -- widget -> { list, words, made }; a slider: { words }
local late = setmetatable({}, { __mode = "k" })    -- a slider's label with no text yet -> its slider
local count = 0
-- Where a setting stands ("Focus Name"), as its widget says: the addon puts it before the label in a result.
local places = {}                                  -- the English -> a function that gives ours (asked once it is needed)
Sr.places = places
local function Place(f)
    local s = U.Plain(rawget(f, "searchContext"))
    if not s or s == "" or places[s] then return end
    local uk
    places[s] = function()
        uk = uk or ns.Turn.Glued(s)
        return uk
    end
end

-- Small Cyrillic letters: А-Я, Ґ, Є, І, Ї (two bytes each).
local LOW = { ["\208\129"] = "\209\145", ["\208\132"] = "\209\148", ["\208\134"] = "\209\150", ["\208\135"] = "\209\151",
    ["\210\144"] = "\210\145" }
for i = 144, 159 do LOW["\208" .. string.char(i)] = "\208" .. string.char(i + 32) end
for i = 160, 175 do LOW["\208" .. string.char(i)] = "\209" .. string.char(i - 32) end
local function Lower(s) return (gsub(s:lower(), "[\208\210][\128-\191]", LOW)) end
Sr.Lower = Lower

local function Clean(s)                            -- no colour or picture codes, one line
    s = gsub(s, "|c%x%x%x%x%x%x%x%x", "")
    s = gsub(s, "|r", "")
    s = gsub(s, "|A[^|]*|a", "")
    return (gsub(s, "\n+", " "))
end

local function Ours(t)
    t = U.Plain(t)
    if not t or t == "" then return nil end
    if find(t, "[\208-\210]") then return t end     -- on screen it is ours already
    return ns.Words.Translate(t)
end

local function Drop(f)
    local r = put[f]
    if not r then return end
    put[f] = nil
    if not r.list then                             -- a slider: the field, only while it is still ours
        if rawget(f, "tooltipCVarName") == r.words then f.tooltipCVarName = nil end
        return
    end
    for i = #r.list, 1, -1 do if r.list[i] == r.words then table.remove(r.list, i) end end
    if r.made and #r.list == 0 and rawget(f, "searchExtraTerms") == r.list then f.searchExtraTerms = nil end
end

-- Its sliders (each has the addon's bbfStep; a search result has none).
local function Slider(f)
    local r, field = put[f], rawget(f, "tooltipCVarName")
    if r and field == r.words then return end
    put[f] = nil                                   -- the addon made its tooltip again: asked anew
    if field ~= nil or rawget(f, "tooltipMainText") ~= nil or rawget(f, "bbfStep") == nil then return end
    local label = rawget(f, "Text")
    if type(label) ~= "table" or not label.GetText then return end
    local t = U.Plain(label:GetText())
    if not t or t == "" then late[label] = f return end
    late[label] = nil
    local uk, title = Ours(t), Ours(rawget(f, "tooltipTitle"))
    uk = uk and Clean((gsub(uk, ":%s*[^:]*$", "")))
    local words = uk and title and uk .. " " .. Clean(title) or uk or title and Clean(title)
    if not words then return end
    words = words .. " " .. Lower(words)
    f.tooltipCVarName = words
    put[f] = { words = words }
    count = count + 1
end
function Sr.Late(fs)                               -- a text of ours was asked for: is it a label Slider waits for?
    local f = late[fs]
    if f and ns.On() then late[fs] = nil Slider(f) end
end

function Sr.Seen(f)
    if not ns.On() then return end
    Place(f)
    local kind = f.GetObjectType and f:GetObjectType()
    if kind == "Slider" then return Slider(f) end
    if put[f] then return end
    local label
    if kind == "CheckButton" then label = rawget(f, "Text")
    elseif kind == "DropdownButton" and type(rawget(f, "menuGenerator")) == "function" then
        label = rawget(f, "Text")                  -- the menus its search knows (many ticks): the name is on the button
    else return end
    local out = {}
    local function Add(t) t = Ours(t) if t then out[#out + 1] = Clean(t) end end
    if type(label) == "table" and label.GetText then Add(label:GetText()) end
    if kind == "CheckButton" and #out == 0 and rawget(f, "tooltipTitle") == nil then return end
    Add(rawget(f, "tooltipTitle"))
    Add(rawget(f, "tooltipMainText"))
    if #out == 0 then return end
    local words = table.concat(out, " ")
    words = words .. " " .. Lower(words)
    local list, made = rawget(f, "searchExtraTerms"), false
    if type(list) ~= "table" then list, made = {}, true f.searchExtraTerms = list end
    list[#list + 1] = words
    put[f] = { list = list, words = words, made = made }
    count = count + 1
end

function Sr.Remove()
    for f in pairs(put) do pcall(Drop, f) put[f] = nil end
end
function Sr.Count() return count end
function Sr.Left() local n = 0 for _ in pairs(put) do n = n + 1 end return n end
