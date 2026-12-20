-- Lua helpers for flow_wp_font.py (step 18 of flow_wp.py, lesson 104 again): the game font as ClassicUA leaves it, and
-- Waypoint UI's real font code from the pinned addon (read at test time, never committed: no licence file), run on
-- the stand-in's font objects. Reached from Python as HARNESS.wp.realFont, set up before the game starts.
local H = HARNESS
local M = H.wp
local F = { media = {}, saved = {} }
M.realFont = F

-- ClassicUA's override re-fonts GameFontNormal's base at its ADDON_LOADED, before Waypoint UI's files load.
function F.gameFont(path)
    H.fontFiles[path:lower()] = true
    local _, size, flags = GameFontNormal:GetFont()
    GameFontNormal:SetFont(path, size, flags)
end

-- LibSharedMedia's font list (name -> file) and Waypoint UI's saved settings (WaypointDB_Global).
function F.medium(name, path) F.media[name] = path end
function F.save(k, v) F.saved[k] = v end

-- customCode, enumCode: its packages/ui-font/src/customFont.lua and enum.lua, whole; updateCode: Preload.lua's
-- `local function UpdateFonts() ... end`, the function's own text.
function F.load(customCode, enumCode, updateCode)
    local lsm = { HashTable = function(_, kind) return kind == "font" and F.media or {} end }
    local libStub = { GetLibrary = function(_, name) if name == "LibSharedMedia-3.0" then return lsm end end }
    local env = setmetatable({ LibStub = libStub }, { __index = _G })
    local mods = {}
    local wenv = { L = {}, modules = { New = function(_, name) mods[name] = mods[name] or {} return mods[name] end } }
    for name, code in pairs({ customFont = customCode, enum = enumCode }) do
        local chunk = assert(loadstring(code, "@WaypointUI/packages/ui-font/src/" .. name .. ".lua"))
        setfenv(chunk, env)
        chunk("WaypointUI", wenv)
    end
    F.Config = { DBGlobal = { GetVariable = function(_, k) return F.saved[k] end,
                              SetVariable = function(_, k, v) F.saved[k] = v end } }
    F.UIFont = { CustomFont = mods["packages\\ui-font\\custom-font"], Enum = mods["packages\\ui-font\\enum"] }
    local chunk = assert(loadstring("local Config, UIFont = ...\n" .. updateCode .. "\nreturn UpdateFonts",
        "@WaypointUI/Preload.lua"))
    setfenv(chunk, env)
    F.update = chunk(F.Config, F.UIFont)
    WaypointUIStandInFeed.login = function(S)          -- its FontHandler.Load at PLAYER_LOGIN
        F.UIFont.WUIFooterFont, F.UIFont.WUIPinpointFont = S.fonts.footer, S.fonts.pinpoint
        F.UIFont.SetNormalFont = function(path) for _, o in ipairs(S.fonts.ui) do o:SetFontFile(path) end end
        F.update()
    end
end

-- Its settings saved again later (a font or outline picked): UpdateFonts runs again.
function F.again() F.update() end
