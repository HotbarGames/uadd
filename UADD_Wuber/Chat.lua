-- UADD - Wuber: its own chat lines, and the saved reason and date of a blocked player.
--
-- A block's reason is saved in English and goes to the crew so; the page shows it by W.L[reason] .. " · " .. date, and
-- the date may be a saved English text. So the page gets its list with both turned (the list is a fresh copy, the saved
-- values stay). A reason we do not know (a player typed it, another version made it) keeps its whole line English.

local _, ns = ...

local type, pcall, tonumber, select, unpack = type, pcall, tonumber, select, unpack
local find, match, sub = string.find, string.match, string.sub

local T = ns.T
-- Wuber's own lines with no key in its word table; each is printed whole.
for en, uk in pairs({
    ["The Wuber channel has a password; requests still work by whisper."] =
        "На каналі Wuber стоїть пароль. Запити й далі працюють шепотом.",
    ["Couldn't join the Wuber network. You may be in 10 chat channels already. You may see fewer drivers, but requests still work by whisper."] =
        "Не вдалося приєднатися до мережі Wuber. Можливо, Ви вже на 10 каналах чату. Водіїв може бути видно менше, але запити й далі працюють шепотом.",
    ["This account can't send addon messages (trial accounts can't). You can still see drivers and book: your request goes as a whisper."] =
        "Цей обліковий запис не може надсилати повідомлення аддонів (пробні не можуть). Водіїв видно, замовляти можна: Ваш запит піде шепотом.",
}) do T[en] = T[en] or uk end

-- ── A block's reason ──────────────────────────────────────────────────────────────────────────

-- Ours for a reason Wuber itself wrote, or nil.
function ns.Reason(en)
    if type(en) ~= "string" or en == "" then return nil end
    if type(T[en]) == "string" then return T[en] end
    local DR = ns.W.Drive
    local unpaid = type(DR) == "table" and DR.NONPAY_REASON
    if type(unpaid) ~= "string" or type(T[unpaid]) ~= "string" or sub(en, 1, #unpaid) ~= unpaid then return nil end
    local money = match(sub(en, #unpaid + 1), "^ %(([%dgsc ]+)%)$") or en == unpaid .. " (free)" and ns.FREE
    if not money then return nil end
    local uk = T[unpaid] .. " (" .. money .. ")"
    ns.Same(uk, en)
    return uk
end

-- "24 Dec" as our short date, or nil.
local function Day(at)
    local d, m = match(at, "^(%d%d?) (%a%a%a)$")
    if not d then return nil end
    local W = ns.W
    local month = W.LC("short month", m)
    if type(month) ~= "string" or not ns.Cyr(month) then return nil end
    local uk = W.Format(W.LC("short date", "%d %s"), tonumber(d), month)
    if type(uk) ~= "string" or not ns.Cyr(uk) then return nil end
    ns.Same(uk, at)
    return uk
end

local function Entry(e)
    local reason, at = e.reason, e.at
    local uk
    if reason == nil or reason == "" then
        uk = T["blocked"]
    elseif type(reason) == "string" then
        uk = ns.Reason(reason) or ns.Cyr(reason) and reason
    end
    local text = type(at) == "string" and find(at, "%a") and at
    local day = text and Day(text)
    if type(uk) == "string" and (day or not text) then
        if day and uk == reason then      -- a player's own Ukrainian words: only the date has an English
            local dot = " \194\183 "
            ns.Same(uk .. dot .. day, uk .. dot .. text)
        end
        e.reason, e.at = uk, day or at
        return
    end
    -- the whole line in English: a trailing space, and the reason is no key of the word table
    e.reason = (reason == nil or reason == "") and "blocked " or T[reason] and reason .. " " or reason
    if type(at) == "number" then
        local ok, en = pcall(date, "%d %b", at)
        if ok and type(en) == "string" then e.at = en end
    end
end

local function Blocked(orig, ...)
    local list = orig(...)
    if not ns.Wanted() or type(list) ~= "table" then return true, list end
    for i = 1, #list do
        if type(list[i]) == "table" then
            local ok, err = pcall(Entry, list[i])
            if not ok then ns.Fail(err) end
        end
    end
    return true, list
end

-- ── Chat lines ────────────────────────────────────────────────────────────────────────────────

-- The part of a printed line in one language: ours, or the English when an English sentence is glued to our heading
-- (the bell's alert, Drive/Bell.lua:957: its text came from the other window in English). nil: as it is.
-- bad: the chat's font has no Ukrainian letters (UADD/ChatTable.lua): the English of all of it.
local function Part(text, bad)
    if type(text) ~= "string" then return nil end
    if bad then return ns.Cyr(text) and ns.English(text, nil, true) or nil end
    if not ns.Cyr(text) then
        local uk = T[text]
        return type(uk) == "string" and not find(text, "%%%d*%$?[sd]") and uk or nil
    end
    local _, at = find(text, "|r: ", 1, true)
    local rest = at and sub(text, at + 1)
    if rest and not ns.Cyr(rest) and find(rest, "%a%a+ %a") then return ns.English(text, nil, true) end
    return nil
end

local function Print(orig, ...)
    if not ns.Wanted() then return false end
    local n, args, bad = select("#", ...), nil, UADD.ChatBad()
    for i = 1, n do
        local new = Part((select(i, ...)), bad)
        if new then
            args = args or { ... }
            args[i] = new
        end
    end
    if not args then return false end
    orig(unpack(args, 1, n))
    return true
end

function ns.ChatIn()
    ns.Field(ns.W, "Print", Print)
    ns.Field(ns.W.Drive, "BlockedList", Blocked)
end
