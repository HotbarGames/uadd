-- Lua helpers for flow_gq_window.py, on the GearQuest Forever stand-in (tools/harness/gearquest): its simulator
-- page's headings and its context line (UADD_GearQuestForever/Window.lua). Reached from Python as HARNESS.gqw. No
-- English of GearQuest here: the headings and the line's template come from GearQuestStandInFeed (flow_gq.py).
-- Spec labels are made up; their words come through UADD.UALL.Text (lesson 20).
local H = HARNESS
local W = {}
H.gqw = W

-- Made up: a spec with a source word ("Wobbly" has none), one whose word is too long for its button, professions.
local SAID = { Zorpish = "Зорпівська", Longspec = "Найдовша зорпівська спеціалізація всіх земель",
    Zorpcraft = "Зорпівництво та ковальство усіх земель" }
local NAMES = { "simTitle", "simFactionHeader", "simSpecHeader", "simLevelHeader", "contextStatus" }

function W.setup()
    local R = UADD.UALL
    local own = R.Text
    R.Text = function(en, ...)
        if SAID[en] then return SAID[en] end
        if en == "Wobbly" then return nil end
        return own(en, ...)
    end
    local cs = GearQuest.Spec.CLASS_SPECS.WARRIOR
    cs[#cs + 1] = { label = "Zorpish" }
    cs[#cs + 1] = { label = "Wobbly" }
    cs[#cs + 1] = { label = "Longspec" }
end

function W.sim(spec) GearQuestStandIn.Sim(spec) end

local function Face(fs)
    if UADD.CyrHolds(fs) then return "cyr" end
    return UADD.IsCyrFont((fs:GetFont())) and "half" or "own"
end

-- Its faction and spec buttons: {key: text}, {key: face}, {key: fits}; keys "faction1", "faction2", spec labels.
function W.buttons()
    local f = GearQuest.Log.frame
    local t, face, fit = {}, {}, {}
    local function put(k, b)
        local fs = b:GetFontString()
        t[k], face[k] = fs:GetText() or "", Face(fs)
        fit[k] = fs:GetStringWidth() <= b:GetWidth() - 16
    end
    put("faction1", f.simAllianceBtn)
    put("faction2", f.simHordeBtn)
    for _, b in ipairs(f.simSpecButtons) do
        if b.specLabel then put(b.specLabel, b) end
    end
    return t, face, fit
end
function W.factions() return GearQuestStandInFeed.factions end

-- lesson 5 again (2026-12-20): a button's width set to `w` (0: not laid out yet), then its label drawn again as
-- its refresh does; the English width of its label as the stand-in draws it (before ours); our "lost" rows.
local function Btn(k)
    local f = GearQuest.Log.frame
    if k == "faction1" then return f.simAllianceBtn end
    if k == "faction2" then return f.simHordeBtn end
    for _, b in ipairs(f.simSpecButtons) do if b.specLabel == k then return b end end
end
function W.setWidth(k, w) Btn(k):SetWidth(w) end
function W.text(k) return Btn(k):GetFontString():GetText() or "" end
function W.width(k) return Btn(k):GetFontString():GetStringWidth() end
function W.lost()
    local db = UADD.DB()
    local r = type(db.health) == "table" and db.health.lost
    local out = {}
    for _, e in pairs(r and r.list or {}) do out[#out + 1] = e.why .. "|" .. e.mod .. "|" .. e.en end
    table.sort(out)
    return table.concat(out, "\n")
end

-- Its profession rows: {name: text}, {name: face}, {name: click area fits the text}, and the branch fits each row.
function W.prof(names)                              -- names: "a,b"
    local list = {}
    for n in tostring(names):gmatch("[^,]+") do list[#list + 1] = n end
    GearQuestStandIn.Prof(list)
end
function W.rows()
    local branch = GearQuest.Log.frame.sourceFilterMenu.profBranch
    local t, face, ok = {}, {}, {}
    for _, row in ipairs(branch.rows) do
        local w = row.label:GetStringWidth()
        t[row.professionName], face[row.professionName] = row.label:GetText() or "", Face(row.label)
        ok[row.professionName] = row.hitRight == -(w + 28) and branch:GetWidth() >= w + 68
    end
    return t, face, ok
end

-- {name: its text}, {name: "cyr" (a Cyrillic face) or "own"}
function W.read()
    local f = GearQuest.Log.frame
    local t, face = {}, {}
    for _, n in ipairs(NAMES) do
        local fs = f[n]
        t[n] = fs:GetText() or ""
        face[n] = UADD.IsCyrFont((fs:GetFont())) and "cyr" or "own"
    end
    return t, face
end

-- Its filter window (GearQuestFilterWindow, under its log window): made once; {i: text}, {i: face}.
function W.filter() GearQuestStandIn.Filter() end
function W.filters()
    local t, face = {}, {}
    for i, fs in ipairs(GearQuestFilterWindow.texts) do t[i], face[i] = fs:GetText() or "", Face(fs) end
    return t, face
end

function W.english(spec) return string.format(GearQuestStandInFeed.ctx, spec) end
function W.heads() return GearQuestStandInFeed.heads end
function W.boxes()
    local b = H.cyrBoxes(200)
    local n = 0
    for _ in pairs(type(b) == "table" and b or {}) do n = n + 1 end
    return n
end
