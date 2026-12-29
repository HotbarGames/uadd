-- The player's side of flow_rarescanner_window.py (after flow_rarescanner_settings.lua): the groups of the window's list of
-- pages opened and closed, the alert dragged, the search box of a filter page, saved styles, the gallery.
local H, W, U = HARNESS, RSSettingsFrame, UADD
local S = H.rss

local function Labels(f, font)
    local out = {}
    S.each(function(fs, t) out[#out + 1] = font and t .. " <" .. tostring((fs:GetFont())) .. ">" or t end, f)
    table.sort(out)
    return table.concat(out, "\2")
end

-- Each group's header clicked till all are open, or closed; then the list of pages as it stands.
function S.menu(open, font)
    for _, b in ipairs(W.menuNodes) do
        if not b.section and (b.collapsed and true or false) == open then H.call("group", b:GetScript("OnClick"), b) end
    end
    H.pump(1)
    return Labels(W.Menu, font)
end

-- The locale keys whose English is drawn under f now.
function S.englishIn(f)
    local out = {}
    for k in pairs(S.look(f).en) do out[#out + 1] = k end
    table.sort(out)
    return table.concat(out, " ")
end
function S.menuEnglish() return S.englishIn(W.Menu) end

-- ── A drag of the alert ───────────────────────────────────────────────────────────────────────

-- "most frames looked at in one frame of the drag, in one step of a slider, texts changed on the way, moved".
function S.drag(section)
    S.go(section)
    local handle
    for _, h in ipairs(W.handles) do if h:IsVisible() and h.elementKey ~= "frame" then handle = handle or h end end
    if not handle then return "no handle" end
    local n, most, x, odd = 0, 0, 0, 0
    local children, cursor, mouse = U.Children, GetCursorPosition, IsMouseButtonDown
    U.Children = function(f) n = n + 1 return children(f) end
    GetCursorPosition = function() return x, x end
    IsMouseButtonDown = function() return true end
    local was = Labels(W, true)
    H.call("grab", W.StartDrag, W, handle, "move")
    for i = 1, 6 do
        x, n = i * 3, 0
        H.call("drag", W.Canvas:GetScript("OnUpdate"), W.Canvas, 0.02)
        most = math.max(most, n)
        if Labels(W, true) ~= was then odd = odd + 1 end
    end
    local moved = W.drag and W.drag.changed and true or false
    IsMouseButtonDown = function() return false end
    H.call("drop", W.Canvas:GetScript("OnUpdate"), W.Canvas, 0.02)
    n = 0
    H.call("slider", W.ChangeStyle, W, "chaos", function() end)
    local slider = n
    U.Children, GetCursorPosition, IsMouseButtonDown = children, cursor, mouse
    H.pump(3)
    return table.concat({ most, slider, odd, tostring(moved) }, " ")
end

-- ── A filter page's list ──────────────────────────────────────────────────────────────────────

-- Its zone is empty, so its rows are made hidden; the rest of the continent has an NPC the player added (SAVED in the .py).
-- S.named(t): row 1 shows t from now on, the way its list writes a name (today it adds the NPC's number to it).
local name, renamed
function S.named(t)
    local l = W.SectionPreview.npcFilters.List
    if not renamed then hooksecurefunc(l, "Refresh", function() if name then l.rows[1].Name:SetText(name) end end) end
    name, renamed = t, true
end
function S.listPage() S.go("npcFilters") return S.row() end
-- Row 1: "its name|its dropdown|the dropdown's font", or "hidden".
function S.row(page)
    local r = W.SectionPreview[page or "npcFilters"].List.rows[1]
    if not r:IsVisible() then return "hidden" end
    return table.concat({ r.Name:GetText() or "", r.Type.Text:GetText() or "", U.IsCyrFont((r.Type.Text:GetFont())) and "cyr" or "lat" }, "|")
end
function S.typeList(t)
    local box = W.SectionPreview.npcFilters.Search
    box:SetText(t)
    H.call("typed", box:GetScript("OnTextChanged"), box, true)      -- the harness tells nobody of a SetText
    H.pump(1)
    return S.row()
end
function S.zoneRow() S.go("zoneFilters") return S.row("zoneFilters") end
function S.filterZone()                               -- zone 1 filtered: its dropdown keeps that choice after a /reload
    S.go("zoneFilters")
    local box = W.SectionPreview.zoneFilters.List.rows[1].Check
    box:SetChecked(false)
    H.call("filtered", box:GetScript("OnClick"), box)
    H.pump(2)
end
function S.lookAgain()H.call("options", W.RefreshOptions, W) H.pump(3) return S.row() end

-- ── "My styles", the gallery ──────────────────────────────────────────────────────────────────

local function Funcs(section, want)                   -- its options' buttons clicked in turn until want() is true
    S.go(section)
    local reg = LibStub("AceConfigRegistry-3.0")
    local function Go(o, key)
        if o.type == "execute" and type(o.func) == "function" and want(key, o) then return true end
        for k, sub in pairs(type(o.args) == "table" and o.args or {}) do if Go(sub, k) then return true end end
    end
    for _, app in ipairs({ "RareScanner Settings", "RareScanner Settings 2" }) do
        local t = reg:GetOptionsTable(app, "dialog", "RSHarness-1.0")
        if type(t) == "table" and Go(t) then return true end
    end
    return false
end
function S.saveStyle(style)
    W:SetThemeName(style)
    local done = Funcs("catalog", function(key, o) if key == "save" then H.call("save", o.func, {}) return true end end)
    S.lookAgain()
    return done
end
function S.count(text)                                -- how many times it is drawn, its dropdowns' rows too
    local n = 0
    for t in (S.sig(false, true) .. "\2"):gmatch("(.-)\2") do if t == text then n = n + 1 end end
    return n
end
function S.gallery()
    local ok = Funcs("arrows", function(_, o) H.call("gallery", o.func, {}) return W.Gallery:IsShown() end)
    H.pump(2)
    return ok
end
function S.gallerySig(font) return Labels(W.Gallery, font) end
function S.galleryEnglish() return S.englishIn(W.Gallery) end
