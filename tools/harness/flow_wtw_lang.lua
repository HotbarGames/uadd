-- Lua helpers for flow_wtw_lang.py: WhatTheWhisper's language list (the stand-in's S.langRow, built as its
-- settings page builds it) with our «Українська» in it. Reached from Python as HARNESS.wtwl.
local H = HARNESS
local M = {}
H.wtwl = M

local MOD = "UADD_WhatTheWhisper"
local function S() return rawget(_G, "WhatTheWhisperStandIn") end
local function NS() return rawget(_G, "WhatTheWhisper") end
local function DB() return UADD_DB and UADD_DB.modules and UADD_DB.modules.wtw or {} end

-- The language row as its settings page builds it now: "label|font|value|rows|ours at" (ours: our row's index).
function M.row()
    local r = S().langRow()
    local at = 0
    for i, o in ipairs(r.options) do if o.value == "ukUA" then at = i end end
    return table.concat({ tostring(r.label), tostring(r.font), tostring(r.value), tostring(#r.options), tostring(at) },
        "|")
end
-- Our row's own fields: "label|font".
function M.ours()
    for _, o in ipairs(S().langRow().options) do
        if o.value == "ukUA" then return tostring(o.label) .. "|" .. tostring(o.font) end
    end
    return "none"
end
function M.pick(value) S().pickLang(value) H.step(0.05) H.step(0.05) end
function M.saved() return tostring(NS().db.profile.appearance.locale) end
function M.writes() return table.concat(S().writes, ",") end
function M.choice() return tostring(DB().choice) end
function M.enabled() return DB().enabled == true end
function M.on() return H.ns[MOD].On() == true end
function M.words() return H.ns[MOD].Swap.On() == true end
function M.active() return tostring(NS().ActiveLocale()) end
function M.noFont() UADD.CyrFontPath = function() return nil end end
function M.isCyr(path) return UADD.IsCyrFont(path) == true end
function M.errors() return #NS().softErrors end
