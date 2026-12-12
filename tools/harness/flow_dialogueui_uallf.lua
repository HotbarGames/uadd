-- Lua helpers for flow_dialogueui_uallf.py, run after flow_dialogueui.lua (HARNESS.dui), before the game starts.
local H = HARNESS
local M = H.dui
local function S() return rawget(_G, "DialogueUIStandIn") end

-- As in the client, a FontString that follows its font object (no file set by hand) takes the object's new font
-- when someone calls SetFont on a DUIFont_* object (UALL Forever puts DialogueUI's Cyrillic file on them at login).
-- The harness does not do that by itself.
local function Follow()
    for name in pairs(S().OBJECTS) do
        local o = _G[name]
        local set = o.SetFont
        o.SetFont = function(self, ...)
            local r = set(self, ...)
            for _, e in ipairs(S().all) do
                if rawget(e.fs, "__fontObject") == self and not rawget(e.fs, "__hand") then
                    rawset(e.fs, "__font", { self:GetFont() })
                end
            end
            return r
        end
    end
end
local runFile = H.runFile
function H.runFile(addon, path, code)
    local r = { runFile(addon, path, code) }
    if addon == "DialogueUI" and path == "UI.lua" then Follow() end
    return unpack(r)
end

-- Every shown named widget as it is now: name, text, file, size, flags, record ("1" when UADD_DialogueUI's
-- Fonts.lua keeps a font record for it), fields joined by "\31", widgets by "\30" (texts hold line breaks).
function M.snap()
    local out, F = {}, H.ns.UADD_DialogueUI and H.ns.UADD_DialogueUI.Fonts
    for name, fs in pairs(S().texts) do
        if fs:IsVisible() then
            local p, size, flags = fs:GetFont()
            out[#out + 1] = table.concat({ name, tostring(fs:GetText()), tostring(p), tostring(size), tostring(flags),
                (F and F.Original(fs) ~= nil) and "1" or "0" }, "\31")
        end
    end
    table.sort(out)
    return table.concat(out, "\30")
end

-- The DUIFont_* objects' files, "name=file" joined by "\n".
function M.objectFiles()
    local out = {}
    for name in pairs(S().OBJECTS) do out[#out + 1] = name .. "=" .. tostring((_G[name]:GetFont())) end
    table.sort(out)
    return table.concat(out, "\n")
end

-- How many of the stand-in's FontStrings have a font record of UADD_DialogueUI (Fonts.lua), shown or not.
function M.records()
    local n, F = 0, H.ns.UADD_DialogueUI and H.ns.UADD_DialogueUI.Fonts
    if not F then return 0 end
    for _, e in ipairs(S().all) do if F.Original(e.fs) ~= nil then n = n + 1 end end
    return n
end
