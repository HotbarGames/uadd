-- UADD - Plater: names the player typed stay as typed (lesson 13), known by where they come from, never by words.
--   * Its profiles: its profile list (the profiles page and its dropdowns).
--   * Its scripts and mods: their saved lists (script_data, hook_data): each entry's Name and Desc, and the Name and
--     Desc of each option the player gave it (Options[]), shown in the rows of its Scripting, Mods and Wago pages and
--     in the cooltip of a row there (Cooltip.lua asks by its host). A text there that is such a name is left as it
--     is; the same English on other pages is ours. Outside those pages, a name alone says nothing (the fs is not
--     known: the U.Missed keep asks so).
-- Read only. A name found is trusted 5 s (a walk asks many texts at once); a text not found reads the lists again
-- once a frame, so a name the player just made or renamed is never swapped (a removed name stays English 5 s).

local _, ns = ...
local U = UADD
local find = string.find

local PL = {}
ns.Player = PL

local LISTPAGES = { "^PlaterOptionsPanelContainerScripting", "^PlaterOptionsPanelContainerAutoRunCode",
    "^PlaterOptionsPanelContainerWagoIo" }

local profiles, names, at = nil, nil, -10
local function Put(t, s) if type(s) == "string" and s ~= "" then t[s] = true end end
-- fresh: read again unless read in this very frame (a text not found); else only after 5 s (a name found).
local function Read(fresh)
    local now = type(GetTime) == "function" and GetTime() or 0
    if profiles and (fresh and now == at or not fresh and now - at < 5) then return end
    profiles, names, at = {}, {}, now
    local P = rawget(_G, "Plater")
    local db = type(P) == "table" and rawget(P, "db")
    if type(db) ~= "table" then return end
    if type(db.GetProfiles) == "function" then
        local ok, list = pcall(db.GetProfiles, db)
        if ok and type(list) == "table" then
            for _, name in pairs(list) do
                if type(name) == "string" then profiles[name] = true end
            end
        end
    end
    if type(db.GetCurrentProfile) == "function" then
        local okC, cur = pcall(db.GetCurrentProfile, db)
        if okC and type(cur) == "string" then profiles[cur] = true end
    end
    local prof = rawget(db, "profile")
    if type(prof) ~= "table" then return end
    for _, field in ipairs({ "script_data", "hook_data" }) do
        local list = rawget(prof, field)
        if type(list) == "table" then
            local n = 0
            for _, item in pairs(list) do
                n = n + 1
                if n > 2000 then break end
                if type(item) == "table" then
                    Put(names, rawget(item, "Name")) Put(names, rawget(item, "Desc"))
                    local opts = rawget(item, "Options")
                    if type(opts) == "table" then
                        for i = 1, 200 do
                            local o = rawget(opts, i)
                            if type(o) ~= "table" then break end
                            Put(names, rawget(o, "Name")) Put(names, rawget(o, "Desc"))
                        end
                    end
                end
            end
        end
    end
end

-- Is this text shown in its script or mod lists (a parent of it is one of those pages, by name, or its list
-- frame, by the field the page keeps it in)?
local function InLists(fs)
    local ok, f = pcall(fs.GetParent, fs)
    for _ = 1, 8 do
        if not ok or type(f) ~= "table" then return false end
        local okN, name = pcall(f.GetName, f)
        name = okN and U.Plain(name) or nil
        if name then
            for _, p in ipairs(LISTPAGES) do
                if find(name, p) then return true end
            end
        end
        local okP, p = pcall(f.GetParent, f)
        if okP and type(p) == "table" and rawget(p, "ScriptSelectionScrollBox") == f then return true end
        ok, f = okP, p
    end
    return false
end

-- A text the player typed: one of its profile names anywhere, or a script or mod name in those lists.
-- fs nil (the U.Missed keep): any such name. fs may be a frame too (a cooltip's host: its parents are asked).
function PL.Label(fs, en)
    if type(en) ~= "string" then return false end
    Read(false)
    if not profiles[en] and not names[en] then Read(true) end     -- not found: a name made since? read again
    if profiles[en] then return true end
    if not names[en] then return false end
    if type(fs) ~= "table" then return true end
    return InLists(fs)
end
