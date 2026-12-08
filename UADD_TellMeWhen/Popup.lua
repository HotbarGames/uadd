-- TellMeWhen's one question of ours in the game's StaticPopup dialogs: "a restart is needed" when its options miss a
-- file (TMWOPT_RESTARTNEEDED), through the core helper UADD.Popups (UADD/Popups.lua, lesson 1 again).
--   * Its OKAY button field holds our word while it holds the game's English (the global is never written).
--   * Its text is L[ERROR_MISSINGFILE_OPT] or L[..._NOREQ] (ours from Swap.lua while on), filled with its version
--     and either L[ERROR_MISSINGFILE_REQFILE] (ours too) or a file path (kept as it is). Shown while held or off it
--     is English: text() gives ours; shown while on it is ours: english() gives the English, so the hold key and
--     off flip it both ways. Any other second slot: no pair, the line stays as the addon drew it.
-- Its other two (TMW_CCR, TMW_MISSINGLIB) have English bodies it never put in its locale: left alone
-- (tools/test_popups.py ALLOW), so no button of ours sits under an English question.

local _, ns = ...
local U = UADD
local P = {}
ns.Popup = P

local KEY = "tmw"
local NAME = "TMWOPT_RESTARTNEEDED"
local KEYS = { "ERROR_MISSINGFILE_OPT", "ERROR_MISSINGFILE_OPT_NOREQ" }
local REQ = "ERROR_MISSINGFILE_REQFILE"
local MARK = "\1"

local function Version()
    local v = rawget(_G, "TELLMEWHEN_VERSION_FULL")
    if type(v) == "number" then v = tostring(v) end
    return type(v) == "string" and v or nil
end

-- A file path as the addon puts one in the second slot: kept as it is.
local function Path(s) return type(s) == "string" and s:find("^[%w_/%.%-]+%.lua$") ~= nil end

-- The second slot of `text` filled from template `tpl` (its version first), or nil.
local function Slot(tpl, text, ver)
    if type(tpl) ~= "string" then return nil end
    local ok, line = pcall(string.format, tpl, ver, MARK)
    if not ok then return nil end
    local at = line:find(MARK, 1, true)
    if not at then return nil end
    local head, tail = line:sub(1, at - 1), line:sub(at + 1)
    if #text < #head + #tail or text:sub(1, #head) ~= head or (tail ~= "" and text:sub(-#tail) ~= tail) then return nil end
    return text:sub(#head + 1, #text - #tail)
end

-- `text` drawn from one of the templates in one language -> the same line in the other, or nil.
local function Flip(text, toUk)
    local ver, W = Version(), ns.Swap
    if type(text) ~= "string" or not ver or not W then return nil end
    local reqEn, reqUk = W.English(REQ), W.Ours(REQ)
    for _, k in ipairs(KEYS) do
        local en, uk = W.English(k), W.Ours(k)
        if type(en) == "string" and type(uk) == "string" then
            local from, to = toUk and en or uk, toUk and uk or en
            local s = Slot(from, text, ver)
            local other
            if s and Path(s) then other = s
            elseif s and reqEn and reqUk and s == (toUk and reqEn or reqUk) then other = toUk and reqUk or reqEn end
            if other then
                local ok, line = pcall(string.format, to, ver, other)
                if ok then return line end
            end
        end
    end
    return nil
end
P.Flip = Flip

local popupsOk = type(U.Popups) == "table" and type(U.Popups.Register) == "function"
if popupsOk then
    U.Popups.Register(KEY, {
        names = { [NAME] = true }, globals = { OKAY = "ui.ok" },
        text = function(en) return Flip(en, true) end,
        english = function(uk) return Flip(uk, false) end,
        wanted = function() return ns.WordsWanted() end,
    })
end

-- On, the hold key and its release: the field and a shown question as the words of now.
function P.Sync() if popupsOk then U.SafeCall(U.Popups.Sync, KEY) end end
-- Off: the English back where it is still ours.
function P.Off() if popupsOk then U.SafeCall(U.Popups.Off, KEY) end end
function P.Count() return popupsOk and U.Popups.Count(KEY) or 0 end
function P.FieldCount() return popupsOk and U.Popups.FieldCount(KEY) or 0 end
