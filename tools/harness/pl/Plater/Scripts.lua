-- Harness stand-in for Plater, part 3: the scripting list (lesson 13: the player's own names).
--   Plater.db.profile.script_data / hook_data hold what the player made, each with a .Name the player typed. The Scripts
--   page lists those names in rows (Friz, as the framework draws them) under a header that is Plater's own text.
--   One script is named exactly as a text of ours (T.label) and one mod exactly as another (T.button): they stay as
--   typed, while the same English on other pages is ours.
local S = PlaterStandIn
local FS, DF, T, FRIZ = S.FS, S.DF, S.T, S.FRIZ

T.scriptsHead, T.modsHead = "Plonk script list", "Plonk mod list"
S.SCRIPTS = { T.label, "Gizmo script one" }          -- names the player typed
S.MODS = { T.button }
Plater.db = { profile = { script_data = {}, hook_data = {} },
    GetProfiles = function() return { "Default" } end, GetCurrentProfile = function() return "Default" end }
for _, n in ipairs(S.SCRIPTS) do table.insert(Plater.db.profile.script_data, { Name = n }) end
for _, n in ipairs(S.MODS) do table.insert(Plater.db.profile.hook_data, { Name = n }) end
-- The first script's desc and one option the player gave it (name, desc), each typed exactly as a text of ours.
Plater.db.profile.script_data[1].Desc = T.demandText
Plater.db.profile.script_data[1].Options = { { Type = 1, Key = "k", Name = T.dropdown, Desc = T.tipLine } }

function S.OpenScripts()
    local o = S.OpenOptions()
    if o.scripts then o.scripts.frame:Show() return o.scripts end
    local f = CreateFrame("Frame", "PlaterOptionsPanelContainerScriptingFrame", o.container)
    f:SetSize(430, 240)
    f:SetPoint("TOPLEFT", o.container, "TOPLEFT", 0, -30)
    local sc = { frame = f, rows = {}, mods = {} }
    o.scripts = sc
    sc.head = DF.NewLabel(f, T.scriptsHead, -4)
    sc.modHead = DF.NewLabel(f, T.modsHead, -80)
    local list = CreateFrame("Frame", "PlaterOptionsPanelContainerScriptingFrameScroll", f)
    list:SetSize(400, 100) list:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -20)
    sc.list = list
    for i, data in ipairs(Plater.db.profile.script_data) do
        local row = CreateFrame("Button", nil, list)
        row:SetSize(300, 14) row:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -(i - 1) * 16)
        row.name = FS(row, FRIZ, 11, data.Name, nil, 0)
        DF.SetTemplate(row.name, 11)
        sc.rows[i] = row
    end
    for i, data in ipairs(Plater.db.profile.hook_data) do
        local row = CreateFrame("Button", nil, list)
        row:SetSize(300, 14) row:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -80 - (i - 1) * 16)
        row.name = FS(row, FRIZ, 11, data.Name, nil, 0)
        DF.SetTemplate(row.name, 11)
        sc.mods[i] = row
    end
    local opt = Plater.db.profile.script_data[1].Options[1]       -- its options page: the option's name and desc
    sc.optName = FS(f, FRIZ, 11, opt.Name, nil, -200) DF.SetTemplate(sc.optName, 11)
    sc.optDesc = FS(f, FRIZ, 11, opt.Desc, nil, -216) DF.SetTemplate(sc.optDesc, 11)
    f:Show()
    return sc
end
-- The cooltip of a script's row (its host the row): the script's name, then its desc.
function S.ScriptTip(i)
    local row, data = S.opt.scripts.rows[i], Plater.db.profile.script_data[i]
    S.Cool:Reset() S.Cool:SetHost(row) S.Cool:AddLine(data.Name, "") S.Cool:AddLine(data.Desc or "", "") S.Cool:ShowCooltip()
end
function S.RenameScript(i, name) Plater.db.profile.script_data[i].Name = name end   -- saved; the list redrawn later
function S.RedrawScripts()                       -- the list is drawn again, as Plater does on a refresh
    local sc = S.opt and S.opt.scripts
    if not sc then return end
    sc.head:SetText(T.scriptsHead) sc.head:SetTemplate()
    sc.modHead:SetText(T.modsHead) sc.modHead:SetTemplate()
    for i, row in ipairs(sc.rows) do row.name:SetText(Plater.db.profile.script_data[i].Name) DF.SetTemplate(row.name, 11) end
    for i, row in ipairs(sc.mods) do row.name:SetText(Plater.db.profile.hook_data[i].Name) DF.SetTemplate(row.name, 11) end
    local opt = Plater.db.profile.script_data[1].Options[1]
    sc.optName:SetText(opt.Name) DF.SetTemplate(sc.optName, 11)
    sc.optDesc:SetText(opt.Desc) DF.SetTemplate(sc.optDesc, 11)
end
function S.ScriptNames()
    local sc = S.opt.scripts
    local out = {}
    for _, row in ipairs(sc.rows) do out[#out + 1] = row.name:GetText() end
    for _, row in ipairs(sc.mods) do out[#out + 1] = row.name:GetText() end
    return out
end
