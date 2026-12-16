-- Not WhatTheWhisper. The stand-in's language list (flow_wtw_lang.py), after Stand.lua: its Options.LocaleOptions,
-- and the language row its settings page builds each time it opens (S.langRow, S.pickLang). No text of the addon.
local _, ns = ...
local S = WhatTheWhisperStandIn

function ns.Options.LocaleOptions()
    local out = { { value = "auto", label = "Auto" } }
    for _, e in ipairs(ns.LOCALES) do out[#out + 1] = { value = e.code, label = e.native } end
    return out
end
function S.langRow()
    local opts, value = ns.Options.LocaleOptions(), ns.Options.Get("appearance.locale")
    local shown
    for _, o in ipairs(opts) do if o.value == value then shown = o end end
    S.lang = { options = opts, value = value, label = shown and shown.label or tostring(value), font = shown and shown.font }
    return S.lang
end
function S.pickLang(value) ns.Options.Set("appearance.locale", value) end
