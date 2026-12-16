-- Lua helpers for flow_fxpb_lang.py: ForeverXP Bar's language menu stand-in (tools/harness/foreverxpbar/Lang.lua)
-- with our «Українська» row. Reached from Python as HARNESS.fxl.
local H = HARNESS
local M = {}
H.fxl = M

local MOD = "UADD_ForeverXPBar"
local function S() return FXPBLangStandIn end
local function NS() return H.ns[MOD] end
local function DB() return UADD_DB and UADD_DB.modules and UADD_DB.modules.fxpb or {} end
local function Wait(n) for _ = 1, n do H.step(0.05) end end

-- The harness draws no colour: each SetColorTexture is kept on the texture, to read a flag back.
local W = H.Widget
local plainColour = W.SetColorTexture
W.SetColorTexture = function(self, r, g, b, a)
    rawset(self, "__ctex", { r, g, b, a })
    if plainColour then return plainColour(self, r, g, b, a) end
end

-- The first English text of the list our words have (its real labels, passed in by the flow), on a string of the
-- options window, set when the window is made (as its labels are).
local list = {}
function M.cand(t) list[#list + 1] = t end
function M.pickText()
    for _, t in ipairs(list) do
        local ua = NS().Words.Text(t)
        if type(ua) == "string" and ua:find("[\208-\211]") then M.en, M.ua = t, ua return t, ua end
    end
end
function M.open()
    S().text = M.en
    S().Open()
    Wait(30)                    -- its window's texts: the module's 1-second look (Screen.lua Tick)
end
function M.shown() return S().label and S().label:GetText() or "" end
function M.made() return S().panel ~= nil end
function M.pick(code)
    M.open()
    if code == "uk" then
        local e = NS().Lang.Entry()
        if not e then return false end
        S().Pick(nil, e)
    else
        S().Pick(code)
    end
    Wait(4)
    return true
end
function M.entry() return NS().Lang.Entry() ~= nil end
function M.rows() local n = 0 for _ in pairs({ S().menu:GetChildren() }) do n = n + 1 end return n end
function M.height() return S().menu:GetHeight() end
function M.choice() return tostring(DB().choice) end
function M.enabled() return DB().enabled == true end
function M.on() return NS().On() == true end
function M.lang() return tostring(ForeverXPBarDB and ForeverXPBarDB.language) end
function M.inForce() return tostring(FXPB_LANG) end
function M.writes() return table.concat(S().writes, ",") end
function M.asks() return S().asks end
function M.setSaved(code) ForeverXPBarDB = { language = code } end
-- The gold frame: which rows show it ("uk" for ours).
function M.ticks()
    local out = {}
    for _, r in ipairs(S().rows) do if r.sel:IsShown() then out[#out + 1] = r.code end end
    local e = NS().Lang.Entry()
    if e and e.sel:IsShown() then out[#out + 1] = "uk" end
    return table.concat(out, ",")
end
-- Our flag on the button shown, and our row's flag: "ok" or what is wrong.
local function Near(c, r, g, b) return c and math.abs(c[1] - r) < 0.01 and math.abs(c[2] - g) < 0.01 and math.abs(c[3] - b) < 0.01 end
local function FlagOk(f, w, h)
    if type(f) ~= "table" or not f[1] or not f[2] then return "no flag" end
    if not Near(rawget(f[1], "__ctex"), 0, 0x57 / 255, 0xB7 / 255) then return "top not blue" end
    if not Near(rawget(f[2], "__ctex"), 1, 0xD7 / 255, 0) then return "bottom not yellow" end
    for _, t in ipairs(f) do
        local tw, th = t:GetSize()
        if tw ~= w or th ~= h / 2 then return ("size %s x %s, its flag %s x %s"):format(tw, th, w, h) end
    end
    local p1, p2 = { f[1]:GetPoint(1) }, { f[2]:GetPoint(1) }
    if p1[1] ~= "BOTTOMLEFT" or p2[1] ~= "TOPLEFT" then return "halves not stacked" end
    return "ok"
end
function M.flag()
    local e = NS().Lang.Entry()
    if not e then return "no row" end
    local w, h = S().rows[1].flag:GetSize()
    return FlagOk(e.flag, w, h)
end
-- Our flag over its button's flag: shown (true) or hidden (false); nil: none there.
function M.buttonFlag()
    for _, r in ipairs({ S().btn:GetRegions() }) do
        local c = rawget(r, "__ctex")
        if c and Near(c, 0, 0x57 / 255, 0xB7 / 255) then return r:IsShown() and true or false end
    end
    return nil
end
function M.rowName()
    local e = NS().Lang.Entry()
    if not e then return "", false end
    return e.label:GetText() or "", UADD.IsCyrFont((e.label:GetFont())) and true or false
end
function M.noCyrFont() UADD.CyrOnLocked = function() return false end end
function M.combat(on)
    H.combat = on and true or false
    if not on then H.fire("PLAYER_REGEN_ENABLED") end
    Wait(on and 4 or 40)
end
function M.faults(n) for _ = 1, n do UADD.Fault("fxpb", "test fault") end end
function M.uadd(msg) return H.call("/uadd " .. msg, SlashCmdList.UADD, msg) end
