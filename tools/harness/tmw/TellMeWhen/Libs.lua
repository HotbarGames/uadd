-- LibStub and AceLocale, as small as TellMeWhen (and the module) use them: LibStub(name), apps[app], NewLocale, GetLocale.
-- An unknown key gives the key (the "silent" locale); a `true` value stores the key itself.
if not rawget(_G, "LibStub") then
    local libs = {}
    LibStub = setmetatable({ libs = libs }, { __call = function(_, name, silent)
        local l = libs[name]
        if not l and not silent then error("Cannot find a library instance of " .. tostring(name)) end
        return l
    end })
    function LibStub:NewLibrary(name) if libs[name] then return nil end libs[name] = {} return libs[name] end
end
local AL = LibStub("AceLocale-3.0", true)
if not AL then
    AL = LibStub:NewLibrary("AceLocale-3.0")
    AL.apps = {}
    function AL:NewLocale(app, locale, isDefault)
        if locale ~= "enUS" and not isDefault then return nil end
        local t = AL.apps[app]
        if not t then
            t = setmetatable({}, { __newindex = function(self, k, v) rawset(self, k, v == true and k or v) end,
                __index = function(_, k) return k end })
            AL.apps[app] = t
        end
        return t
    end
    function AL:GetLocale(app, silent)
        local t = AL.apps[app]
        if not t and not silent then error("no locale " .. tostring(app)) end
        return t
    end
end
