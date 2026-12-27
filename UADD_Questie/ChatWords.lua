-- What Questie prints to the chat, while the chat's font surely has no Ukrainian letters (docs/LESSONS18.md lesson 114).
--
-- Questie builds its chat lines from our words itself (Questie:Print(l10n("..."))), and a printed line is boxes for
-- good. So the texts it prints (ns.chatKeys, ChatKeys.lua) are asked at their source, in Questie's own l10n() call: when
-- U.ChatDraws says the main chat surely cannot draw Ukrainian, the call gives the English key, its slots English too.
-- The font is asked at each such call, so a changed chat font counts from the next line on, in an instance too, and no
-- line in the chat is hooked. Every other text of Questie's costs one table look more. The words in Questie's table stay
-- ours: with a font that can draw them nothing changes.
--   * A slot can hold a name of ours: a quest link (Original.lua EnglishName, by its id), an NPC or item name
--     (EnglishText), one of Questie's own words made earlier (its key). A name with no English here: Latin letters.
--   * What Questie SENDS (the group's announcement, an emote) never depends on the player's own chat font (lesson 113).
--     A key it both sends and prints ("sent" in ChatKeys.lua) keeps our word at its source; its English waits in `made`
--     for Questie:Print, the one place such a text is printed (tools/test_questie_chat.py SENT).

local _, ns = ...
local U = UADD
local L = ns.Locale
local CYR = "[\208\209\210][\128-\191]"
local made, nMade, KEEP = {}, 0, 50                              -- our text -> its English, of the "sent" keys

-- The English key of a Ukrainian text of Questie's own table; nil when two keys share it.
local function KeyOf(l10n, uk)
    local key
    for k, entry in pairs(l10n.translations) do
        if type(entry) == "table" and entry[L.LOCALE] == uk then
            if key then return nil end
            key = k
        end
    end
    return key
end

local function Slot(l10n, v)
    if not v:find(CYR) then return v end
    if made[v] then return made[v] end
    local O = ns.Original
    for _, form in ipairs({ "|Hquest%a*:(%d+)", "%((%d+)%)" }) do
        for id in v:gmatch(form) do v = O.EnglishName(v, tonumber(id)) end
    end
    if v:find(CYR) then v = O.EnglishText(v, O.Back()) end
    if v:find(CYR) then v = KeyOf(l10n, v) or v end
    return U.ChatLatin(v)
end

-- The English of a printed text, or nil: ours goes out.
local function English(l10n, out, key, ...)
    if type(out) ~= "string" or not out:find(CYR) or l10n:GetUILocale() ~= L.LOCALE then return nil end
    if U.ChatDraws(DEFAULT_CHAT_FRAME, "ґ") then return nil end      -- one answer for all parts of a line
    local n, args = select("#", ...), { ... }
    for i = 1, n do args[i] = Slot(l10n, tostring(args[i])) end
    return string.format(key, unpack(args, 1, n))
end

local l10n = L.Questie_l10n()
local mt = l10n and getmetatable(l10n)
local own = type(mt) == "table" and rawget(mt, "__call")
if type(own) == "function" and type(ns.chatKeys) == "table" then
    local PRINTED = ns.chatKeys
    mt.__call = function(self, key, ...)
        local how = PRINTED[key]
        if not how then return own(self, key, ...) end
        local out = own(self, key, ...)
        local ok, en = U.SafeCall(English, self, out, key, ...)
        if not ok then en = U.ChatLatin(out) end         -- our part threw, past the look at the font: still no boxes
        if how ~= "sent" then return en or out end
        if en and en ~= out then
            if nMade >= KEEP then made, nMade = {}, 0 end
            made[out], nMade = en, nMade + 1
        end
        return out
    end

    local print0 = Questie.Print
    if type(print0) == "function" then
        Questie.Print = function(self, ...)
            if nMade == 0 or U.ChatDraws(DEFAULT_CHAT_FRAME, "ґ") then return print0(self, ...) end
            local n, args = select("#", ...), { ... }
            for i = 1, n do
                local v = args[i]
                if type(v) == "string" and U.Plain(v) then args[i] = made[v] or v end
            end
            return print0(self, unpack(args, 1, n))
        end
    end
end
