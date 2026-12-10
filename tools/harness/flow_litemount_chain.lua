-- Lua helpers for flow_litemount_chain.py (lesson 85): another addon's wrap over our menu generator. Runs after
-- flow_litemount.lua, on the same HARNESS.litemount. which: "filter" (its Mounts filter menu, Copies.lua) or
-- "falling" (the add box's dropdown, Falling.lua). A wrap over ours, then off and on 3 times, the menu built each
-- time: no stack overflow, English off, ours on through its wrap, its wrap still the field. Then a stale wrap: it
-- took ours and goes in after our off, so our "on" goes over it (ours -> it -> ours): no stack overflow.
local H = HARNESS
local M = H.litemount
local MOD = "UADD_LiteMount"
local function NS() return H.ns[MOD] end
local function Lc() return NS().Locale end
local function S() return rawget(_G, "LiteMountStandIn") end

-- One fix cut out per mutant (in memory only): file, old, new. "chain": "on" again takes another addon's wrap over
-- ours (a loop); "loop": a call back into ours goes deeper.
local CUTS = {
    ["filter-chain"] = { "Copies.lua", "    if inChain and g ~= theirs then return end", "" },
    ["filter-loop"] = { "Copies.lua", "if depth > 0 then", "if false then" },
    ["falling-chain"] = { "Falling.lua", "        if inChain and g ~= theirs then return end", "" },
    ["falling-loop"] = { "Falling.lua", "if depth > 0 then", "if false then" },
}
local runFile = H.runFile
function H.runFile(addon, path, code)
    local c = M.cut and CUTS[M.cut]
    if addon == MOD and c and path == c[1] then
        local a, b = code:find(c[2], 1, true)
        if a then code, M.wasCut = code:sub(1, a - 1) .. c[3] .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end

local function Dd(which)
    if which == "filter" then return rawget(_G, "LiteMountFilter").FilterDropdown end
    return S().panels.add.Dropdown
end
local function Build(which)
    if which == "filter" then
        local ok, top = pcall(S().filterOpen)
        return ok, ok and table.concat(top, " | ") or tostring(top)
    end
    local dd, got = Dd(which), {}
    local root = { CreateRadio = function(_, text) got[#got + 1] = text return {} end }
    local ok, err = pcall(dd.menuGenerator, dd, root)
    return ok, ok and table.concat(got, " | ") or tostring(err)
end
local function Good(which, text, on)
    if which == "filter" then return text == M.filterExpect(on and "uk" or "en") end
    local w, e = Lc().Word("LM_EQUIPMENT_SLOT"), Lc().En("LM_EQUIPMENT_SLOT")
    local function Has(x) return x ~= nil and (" | " .. text .. " | "):find(" | " .. x .. " | ", 1, true) ~= nil end
    if on then return Has(w) and not Has(e) end
    return Has(e) and not Has(w)
end

-- Returns { { name, ok, detail } }.
function M.chain(which)
    local out = {}
    local function Res(name, ok, d) out[#out + 1] = { name, ok == true, d ~= nil and tostring(d) or "" } end
    local function Uadd(msg) M.uadd(msg) M.wait(0.3) end
    local dd = Dd(which)
    if which == "falling" then M.showAdd() end     -- its OnShow sets its generator up, ours goes over it
    Uadd("litemount off")
    local orig = rawget(dd, "menuGenerator")       -- its own generator (ours out)
    Uadd("litemount on")
    local under, xCalls = rawget(dd, "menuGenerator"), 0
    Res("ours is the field", under ~= orig and type(under) == "function", tostring(under))
    local X = function(...) xCalls = xCalls + 1 return under(...) end
    dd.menuGenerator = X
    local okAll, good, why = true, true, ""
    for i = 1, 3 do
        for _, st in ipairs({ "off", "on" }) do
            Uadd("litemount " .. st)
            local ok, text = Build(which)
            if not ok then okAll, why = false, why .. " " .. st .. i .. ": " .. text:sub(1, 100) end
            if ok and not Good(which, text, st == "on") then good, why = false, why .. " " .. st .. i .. ": " .. text:sub(1, 100) end
        end
    end
    Res("a wrap over ours, off and on x3: no stack overflow", okAll, why)
    Res("a wrap over ours, off and on x3: English off, ours on, through its wrap", good and xCalls > 0,
        xCalls .. " calls;" .. why)
    Res("its wrap stays the field", rawget(dd, "menuGenerator") == X, tostring(rawget(dd, "menuGenerator")))
    -- it leaves (its own function back: ours); off gives the generator back; a stale wrap of ours goes in
    dd.menuGenerator = under
    Uadd("litemount off")
    local zCalls = 0
    local Z = function(...) zCalls = zCalls + 1 return under(...) end
    dd.menuGenerator = Z
    UADD.lastError = nil                           -- an error our "on" caught and reported (UADD.ReportError)
    Uadd("litemount on")
    zCalls = 0
    local ok, err = Build(which)
    local caught = UADD.lastError
    -- one opening runs it at most twice per pass (ours -> it -> ours -> it once more); the filter menu has 2 passes
    local most = which == "filter" and 4 or 2
    Res("a stale wrap that calls ours, under ours: no stack overflow", ok and caught == nil and NS().On()
        and zCalls <= most, zCalls .. " calls; " .. err:sub(1, 160) .. " " .. tostring(caught):sub(1, 160))
    -- after: its own generator back, ours over it again
    Uadd("litemount off")
    dd:SetupMenu(orig)
    Uadd("litemount on")
    local g = rawget(dd, "menuGenerator")
    local okA, text = Build(which)
    Res("after: ours is the field again, ours", okA and g ~= orig and g ~= Z and Good(which, text, true), text:sub(1, 160))
    if which == "falling" then M.hideAdd() end
    return out
end
