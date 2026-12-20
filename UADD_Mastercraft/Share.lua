-- UADD - Mastercraft: «Поділитися» on the share button of its recipe card (Crafters.lua; owner's shot, 2026-12-16:
-- the button stayed English beside our «Стежити»). The button is the game's own (a template), so its label has
-- none of the mc* fields Screen.lua looks for; Mastercraft keeps the button's English in mcShareText. Find.lua's
-- walk hands each frame to Raw.Look (wrapped here; the card and its button are made after login, and a template's
-- label passes no CreateFontString hook, so Find.lua's new-frame watch is what reaches it, 2026-12-20): the
-- label gets Mastercraft's own setters and our reader, then
-- Screen.lua does the rest (our font, the hold key, off and on, its English back).
-- Its window keeps the whole words (data); the button, sized by Mastercraft for its English, gets one short word
-- (lesson 5: no longer than the English, never a smaller font for it). Only the button's English is ours to
-- change: any other text on it (another language's) is left as it is.

local _, ns = ...
local U = UADD
local R = ns.Raw

local SHARE = "Поділитися"
local marked = setmetatable({}, { __mode = "k" })

local function Method(fs, name)
    local mt = getmetatable(fs)
    local t = type(mt) == "table" and mt.__index
    return type(t) == "table" and t[name] or nil
end

local function Share(f)
    local en = rawget(f, "mcShareText")
    local fs = type(en) == "string" and rawget(f, "label")
    if type(fs) ~= "table" or marked[fs] or rawget(fs, "mcSetText") ~= nil then return end
    if not (fs.GetObjectType and fs:GetObjectType() == "FontString") then return end
    local set, font = Method(fs, "SetText"), Method(fs, "SetFont")
    if type(set) ~= "function" or type(font) ~= "function" then return end
    local _, size, flags = fs:GetFont()
    if type(size) ~= "number" or U.Secret(size) or size <= 0 then return end   -- secret: English (lesson 98)
    marked[fs] = true
    rawset(fs, "mcSetText", set)
    rawset(fs, "mcSetFont", font)
    -- its fitter sets this label's file and size by hand (as on its own strings): its own back the same way at off
    rawset(fs, "mcSize", size)
    rawset(fs, "mcFlags", flags or "")
    rawset(fs, "mcWords", function(t) if t == en then return SHARE, false end end)
    local function Take(self, text) rawset(self, "mcRaw", U.Plain(text) == en and text or nil) end
    Take(fs, fs:GetText())
    hooksecurefunc(fs, "SetText", Take)               -- before Screen.lua's hook, so it reads this mcRaw
    ns.Screen.Hook(fs)
    U.SafeCall(ns.Screen.Apply, fs)
end

local look = R.Look
function R.Look(f)
    look(f)
    if type(f) == "table" then Share(f) end
end
