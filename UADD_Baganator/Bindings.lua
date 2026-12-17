-- UADD - Baganator: the names of its key bindings in the game's Key Bindings window. Baganator writes them as
-- globals (BINDING_NAME_BAGANATOR_*) from its locale while it loads; the game's window reads them each time it shows,
-- and no walk of ours reaches that window. So these few globals are the one place we write (precedent:
-- UADD_Bagnon/Locale.lua, its BINDING_NAME_BAGNON_* names), guarded:
--   * ours goes in only over its English (the value it holds is a whole text of ours), and the English we read is
--     kept to put back: off and the hold key give it back only while ours still shows there (lesson 23);
--   * Baganator never reads these globals back (its code compares nothing with them), so the swap changes no logic.
-- Its other locale globals (BAGANATOR_L_*, read by its XML) are not written: its frames get ours from the walk
-- (Screen.lua) and its tooltips from Chat.lua, both of which keep the English to give back.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD

local B = {}
ns.Bindings = B

local IDS = { "TOGGLE_BANK", "TOGGLE_GUILD_BANK", "TOGGLE_CURRENCY_PANEL", "QUICK_SEARCH", "TOGGLE_WARBAND_BANK" }
local put = {}                                   -- global name -> { English, ours } that went in

local function One(g, want)
    local cur = rawget(_G, g)
    if type(cur) ~= "string" then return end
    local rec = put[g]
    if not want then
        if rec and cur == rec[2] then _G[g] = rec[1] end
        return
    end
    if rec and cur == rec[2] then return end
    local uk = ns.Words.Translate(cur)
    if type(uk) == "string" and uk ~= cur then
        put[g] = { cur, uk }
        _G[g] = uk
    end
end

-- Ours while wanted; the English back otherwise. Each name under its own pcall.
function B.Set(want)
    for _, id in ipairs(IDS) do
        local g = "BINDING_NAME_BAGANATOR_" .. id
        local ok, err = pcall(One, g, want and true or false)
        if not ok then
            pcall(U.ReportError, tostring(err))
            if U.Fault then pcall(U.Fault, "bgt", tostring(err)) end
        end
    end
end

function B.Count() local n = 0 for _ in pairs(put) do n = n + 1 end return n end
