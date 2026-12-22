-- UADD core: which key shows the original English, the chat notice (split out of Original.lua, which finds the key).
--
-- Printed once, at the first login (U.KeyNotice from Core.lua), and again only when the set of
-- Ukrainian addons that own a key (UALLF, ClassicUA) changes: UADD_DB.keyNotice keeps the last set.
-- /uadd shows the same lines. Neither addon: no notice. Both are named side by side, neither as better.

local U = UADD
local Loaded = U.OriginalLoaded                  -- Original.lua: an addon loaded, false on any error

local NAMES = { SHIFT = "Shift", CTRL = "Ctrl", ALT = "Alt" }
local WINDOWS = "вікна аддонів покажуть англійський оригінал"

-- "UALLF", "ClassicUA", "UALLF+ClassicUA", or "" for neither.
function U.KeySources()
    local uall, cua = Loaded("UALLF"), Loaded("ClassicUA")
    return (uall and cua and "UALLF+ClassicUA") or (uall and "UALLF") or (cua and "ClassicUA") or ""
end

-- UALLF's part: "Затисніть Shift — вікна аддонів ...", for UALLF's key and reverse mode.
local function UallLine(key)
    if not key then return "Клавішу оригіналу для вікон аддонів вимкнено в налаштуваннях UALL Forever." end
    if U.OriginalReverse() then
        return "Затисніть " .. NAMES[key] .. " — вікна аддонів стануть українськими (обернений режим UALL Forever)."
    end
    return "Затисніть " .. NAMES[key] .. " — " .. WINDOWS .. " (клавіша з налаштувань UALL Forever)."
end

-- The notice: one or two chat lines (without the "UADD" mark), or {} when neither addon is loaded.
function U.KeyNoticeLines()
    local set, key, cua = U.KeySources(), U.OriginalKey(), U.ClassicUAKey()
    if set == "UALLF" or (set == "UALLF+ClassicUA" and not cua) then
        return { UallLine(key) }
    elseif set == "ClassicUA" then
        if not cua then return { "Затисніть " .. NAMES[key] .. " — " .. WINDOWS .. "." } end
        return { "Затисніть " .. NAMES[cua] .. " — англійський оригінал покажуть вікна аддонів і підказки ClassicUA"
                     .. " (клавіша з /ua).",
                 "У вікнах завдань ClassicUA має свою кнопку мови." }
    elseif set == "UALLF+ClassicUA" then
        if key == cua and not U.OriginalReverse() then
            return { "Затисніть " .. NAMES[key] .. " — англійський оригінал покажуть вікна аддонів (клавіша UALL Forever)"
                         .. " і підказки ClassicUA (клавіша з /ua)." }
        end
        local out = { UallLine(key) .. " Підказки ClassicUA — клавіша " .. NAMES[cua] .. "." }
        if key ~= cua then
            out[2] = "Одна клавіша для всього: виберіть ту саму в налаштуваннях UALL Forever і в /ua (ClassicUA)."
        end
        return out
    end
    return {}
end

-- At login: the notice when the set of addons differs from the one saved at the last notice.
function U.KeyNotice()
    if type(UADD_DB) ~= "table" then return end
    local set = U.KeySources()
    if UADD_DB.keyNotice == set then return end
    for _, line in ipairs(U.KeyNoticeLines()) do U.Print(line) end
    UADD_DB.keyNotice = set
end
