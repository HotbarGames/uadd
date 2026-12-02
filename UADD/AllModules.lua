-- "/uadd all off" and "/uadd all on": every module off or on at once (an in-game check: all English in each
-- addon's own font, then all Ukrainian again).
--
-- off: each module that is on runs its own "/uadd <key> off", guarded as Core.lua's handler runs it (U.FontsForced:
--      its fonts go back also while the show-original key is held), its own chat line muted (U.quiet). Each key it
--      turned off is remembered in UADD_DB.allOff (saved, so it lasts over /reload), added to what an earlier
--      "all off" remembered. One summary line.
-- on:  the remembered keys run their own "/uadd <key> on" (U.installing, as the handler does: a failed install turns
--      that module off at once, Safe.lua). With no list: every module the player turned off. A module Safe.lua turned
--      off for errors this session is never turned on (Safe.lua gives its setting back at logout). A remembered
--      module not loaded now gets its saved setting back on (as Safe.lua does at logout). Then the list is cleared.
-- One module's error never stops the others (each call guarded, its error reported unmuted). Odd saved data is
-- read as no list. In combat each module's own command does what it always does (lesson 36).
-- A module whose own (muted) line asks for /reload (Questie; settings page names) is named in one more line.

local U = UADD

U.AllHelp = "/uadd all off|on — вимкнути / увімкнути всі модулі разом"

local function SavedOf(key)
    local m = type(UADD_DB) == "table" and type(UADD_DB.modules) == "table" and UADD_DB.modules[key]
    return type(m) == "table" and m or nil
end

-- On unless its saved setting says off (Safe.lua reads it the same way).
local function IsOn(key)
    local m = SavedOf(key)
    return not (m and m.enabled == false)
end

-- The remembered keys ({ key = true }), or nil when there is none or the saved value is odd.
local function List()
    local db = U.DB()
    local list = db.allOff
    if type(list) ~= "table" then
        db.allOff = nil
        return nil
    end
    local clean, any = {}, false
    for k, v in pairs(list) do
        if type(k) == "string" and v == true then clean[k:lower()], any = true, true end
    end
    return any and clean or nil
end

-- A muted line that asks for /reload (Questie, and settings page names in some modules): the change shows only then.
local asked
local function Sink(msg)
    if tostring(msg):find("/reload", 1, true) then asked = true end
end

-- spec.Command(arg) under pcall, its chat lines muted; its error reported and counted as U.SafeCall does.
-- Returns ok, and whether the module's own (muted) line asked for /reload.
local function Run(key, spec, arg)
    local was, sink = U.quiet, U.quietSink
    U.installing = arg == "on" and key or nil
    asked = false
    U.quietSink = Sink
    U.quiet = true
    local ok, err = pcall(U.FontsForced, spec.Command, arg)
    U.quiet, U.quietSink = was, sink
    if not ok then
        err = tostring(err)
        U.ReportError(err)
        if U.OnFault then pcall(U.OnFault, err) end
    end
    U.installing = nil
    return ok, ok and asked
end

-- One more line naming the modules that change only after /reload.
local function Reload(names)
    if #names > 0 then U.Print("Зміняться лише після /reload: " .. table.concat(names, ", ") .. ".") end
end

local function Off()
    local list = List() or {}
    local n, bad, reload = 0, 0, {}
    for _, key in ipairs(U.order) do
        local spec = U.modules[key]
        if spec and type(spec.Command) == "function" and IsOn(key) then
            local ok, asks = Run(key, spec, "off")
            if not ok then bad = bad + 1 end
            if asks then reload[#reload + 1] = tostring(spec.title or key) end
            if not IsOn(key) then
                list[key] = true
                n = n + 1
            end
        end
    end
    if next(list) then U.DB().allOff = list end
    local tail = bad > 0 and (" З помилкою: %d."):format(bad) or ""
    if n == 0 then
        U.Print("Увімкнених модулів немає." .. tail .. " Увімкнути всі: /uadd all on")
    else
        U.Print(("Вимкнено модулів: %d — їхні вікна знову англійською.%s Увімкнути: /uadd all on"):format(n, tail))
    end
    Reload(reload)
end

local function On()
    local list = List()
    local todo = {}
    if list then
        for _, key in ipairs(U.order) do
            if list[key] then todo[#todo + 1] = key end
        end
        for key in pairs(list) do
            if not U.modules[key] then
                local m = SavedOf(key)           -- not loaded now: on again at its next load
                if m and m.enabled == false then m.enabled = true end
            end
        end
    else
        for _, key in ipairs(U.order) do
            if not IsOn(key) then todo[#todo + 1] = key end
        end
    end
    local n, bad, broken, reload = 0, 0, 0, {}
    for _, key in ipairs(todo) do
        local spec = U.modules[key]
        if U.IsTurnedOff and U.IsTurnedOff(key) then
            broken = broken + 1                  -- off for errors: Safe.lua gives its setting back at logout
        elseif spec and type(spec.Command) == "function" and not IsOn(key) then
            local ok, asks = Run(key, spec, "on")
            if not ok then
                bad = bad + 1                    -- a failed install: Safe.lua turns it off next frame
            elseif IsOn(key) then
                n = n + 1
                if asks then reload[#reload + 1] = tostring(spec.title or key) end
            end
        end
    end
    U.DB().allOff = nil
    local tail = (bad > 0 and (" З помилкою: %d."):format(bad) or "")
        .. (broken > 0 and (" Лишаються вимкненими через помилки: %d."):format(broken) or "")
    if n == 0 then
        U.Print("Вимкнених модулів немає." .. tail .. " Вимкнути всі: /uadd all off")
    else
        U.Print(("Увімкнено модулів: %d.%s Вимкнути: /uadd all off"):format(n, tail))
    end
    Reload(reload)
end

function U.AllCommand(rest)
    local arg = type(rest) == "string" and rest:lower():match("^%s*(%S*)") or ""
    if arg == "off" then
        Off()
    elseif arg == "on" then
        On()
    else
        U.Print("  " .. U.AllHelp)
    end
end
