-- What Scrap2 shows outside its windows, for flow_scrap_more.py; after flow_scrap.lua (its scenes). HARNESS.scrapflow:
-- chat() (each line it prints), bindings() (its lines in the game's key bindings window), saved() (words of ours found in
-- its saved data), foreign() (our work for a tooltip and a menu that are not its own).
local H, SC = HARNESS, HARNESS.sc
local M = H.scrapflow

-- Each chat line it prints, by its own code: { name, the first window's line, the second window's }.
function M.chat()
    local out = {}
    local function Take(name, f)
        local got, keep = { {}, {} }, {}
        for i = 1, 2 do
            local c = _G["ChatFrame" .. i]
            local was = c.AddMessage
            keep[i] = rawget(c, "AddMessage")
            c.AddMessage = function(self, t, ...) got[i][#got[i] + 1] = t return was(self, t, ...) end
        end
        f()
        M.wait(0.4)
        for i = 1, 2 do rawset(_G["ChatFrame" .. i], "AddMessage", keep[i]) end
        out[#out + 1] = { name, table.concat(got[1], " / "), table.concat(got[2], " / ") }
    end
    M.close()
    local function Bags() SC.bags = { [0] = { 101, 102, 103, 104 } } end
    Bags()
    Take("tagged", function() Scrap2:SetTag(102, 5) end)
    Take("the player's tag", function() Scrap2:SetTag(101, 1001) end)
    Take("an unknown item", function() Scrap2:SetTag(103, 15) end)
    Take("sold", function() Scrap2:UseItems(5) end)
    Take("put away", function() Scrap2:SetTag(104, 25) end)
    Take("banked", function() Scrap2:UseItems(25) end)
    Take("repaired", function()
        SC.bags = { [0] = {} }
        SC.repair, SC.money = 300, 100000
        Scrap2.Tags[5].repair = true
        H.fire("MERCHANT_SHOW")
        SC.repair = 0
    end)
    Bags()
    Scrap2.List[101] = 5
    Take("destroyed", function() Scrap2.Automation:Destroy() end)
    Bags()
    return out
end

function M.saved()
    local out = {}
    local function Ours(v) return type(v) == "string" and v:find("[\208-\210]") end
    local function Go(t, path, depth)
        for k, v in pairs(t) do
            local p = path .. "." .. tostring(k)
            if Ours(k) or Ours(v) then out[#out + 1] = p end
            if type(v) == "table" and depth < 5 then Go(v, p, depth + 1) end
        end
    end
    Go(Scrap2Account, "account", 1)
    Go(Scrap2Character, "character", 1)
    return out
end

function M.bindings()
    local out = {}
    for i = 1, GetNumBindings() do
        local action, cat = GetBinding(i)
        if cat == "Scrap2" then out[#out + 1] = _G["BINDING_NAME_" .. action] or "" end
    end
    return out
end

function M.foreign()
    local W, n = H.ns.UADD_Scrap.Words, 0
    local was = W.Translate
    W.Translate = function(...) n = n + 1 return was(...) end
    GameTooltip:SetOwner(UIParent, "ANCHOR_RIGHT")
    for i = 1, 5 do GameTooltip:AddLine("Wobbly line " .. i) end
    GameTooltip:Show()
    GameTooltip:Hide()
    MenuUtil.CreateContextMenu(UIParent, function(_, d) d:SetTag("MENU_WOBBLE") d:CreateButton("Wobbly row") end)
    SC.close()
    W.Translate = was
    return n
end
