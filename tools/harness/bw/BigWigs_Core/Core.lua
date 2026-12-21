-- Harness stand-in for BigWigs_Core: `core` (Print uses the GLOBAL print at call time, as Core.lua does), the plugin
-- registry (`BigWigs:NewPlugin`, `:GetPlugin`) and the read-only global `BigWigs` (a proxy: writes are dropped,
-- its metatable is locked). Made-up English.
local S = BigWigsStandIn
local core, plugins = {}, {}
S.core = core

function core:Print(msg, isLittleWigs)
    print(S.CORE_PRE .. msg .. S.CORE_POST)
end

function core:NewPlugin(name)
    local plugin = { moduleName = name, db = {}, globalFuncs = {} }
    plugin.Print = function(_, msg) core:Print(msg) end   -- plugin:Print goes to core:Print
    plugins[name] = plugin
    S.plugins = plugins                                   -- harness only: the flow reaches the objects through it
    return plugin
end
-- As in BigWigs: a fresh COPY of the plugin's declared global functions; the plugin object itself, `core`, `plugins`
-- and the Loader's callback map are file locals nobody can reach, so no BigWigs function can be wrapped.
function core:GetPlugin(name, silent)
    local p = plugins[name]
    if not p then
        if silent then return end
        error("No plugin named '" .. tostring(name) .. "' found.")
    end
    local copy = {}
    for _, fname in ipairs(p.globalFuncs or {}) do copy[fname] = p[fname] end
    return copy
end
function core:IsEnabled() return true end
-- The boss modules by their key (moduleName), as Core.lua's GetBossModule; a flow puts its stand-in modules in S.bosses.
S.bosses = S.bosses or {}
function core:GetBossModule(name, silent)
    if not silent and not S.bosses[name] then error("No boss module named '" .. tostring(name) .. "' found.") end
    return S.bosses[name]
end

BigWigs = setmetatable({}, { __index = core, __newindex = function() end, __metatable = false })
