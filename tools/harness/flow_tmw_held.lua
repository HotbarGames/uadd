-- Step 15 of flow_tmw.py (the owner's in-game check, 2026-12-10), on the TellMeWhen stand-in with the real module:
--   * lines it glues in code whose parts are ours: "<type> - <a word a STAY key shares>", "<type> - <number #1>",
--     "<equipped type> - <weapon slot global>": whole Ukrainian; the STAY word alone stays English;
--   * the hold key on an open list whose rows were drawn from two keys with one word of ours and English that
--     differs only in case: each row English as drawn (by its arg1 / arg2), its tip fields too; ours on release;
--   * a tooltip shown at the time (TMW:TT on the icon type dropdown, a list row's own tip): filled again on hold and
--     on release.
-- No English of TellMeWhen here: the stand-in's made-up texts are read from M.en.
local H = HARNESS
local M = H.tmw
local R, UK = M.R, M.UK
local Res, Cyr = M.Res, M.Cyr

-- The client's ExecuteFrameScript (base script and hooks; the harness's HookScript folds hooks into the base).
if not rawget(_G, "ExecuteFrameScript") then
    ExecuteFrameScript = function(f, name, ...)
        local fn = f:GetScript(name)
        if fn then return fn(f, ...) end
    end
end

local function Tip1() return GameTooltip:IsShown() and _G.GameTooltipTextLeft1:GetText() or nil end
local function Over(f, yes)
    f.IsMouseOver = function() return yes end
    f.IsMouseMotionFocus = function() return yes end
end

-- Real mode (flow_tmw.py real_check): the lines BuffsDebuffs.lua and Spells.lua glue, built from the real English
-- (M.en, read before the module) and asked of the module: each must come out Cyrillic. Returns the ones that did not.
function M.realglued()
    local e, ns, bad = M.en, H.ns.UADD_TellMeWhen, {}
    local function L(k) return e["L:" .. k] end
    local lines = {}
    for _, kind in ipairs({ "ICONMENU_BUFF", "ICONMENU_DEBUFF" }) do
        for _, tail in ipairs({ { "DURATION" }, { "DURATION", "PERCENTAGE" }, { "DURATION", "COMPARISON" }, { "STACKS" } }) do
            local s = L(kind)
            for _, k in ipairs(tail) do s = s and L(k) and s .. " - " .. L(k) end
            lines[#lines + 1] = s or ("missing " .. kind .. " " .. table.concat(tail, " "))
        end
        for i = 1, 3 do
            lines[#lines + 1] = L(kind) and L("TOOLTIPSCAN2") and L(kind) .. " - " .. L("TOOLTIPSCAN2"):format(i) or "missing TOOLTIPSCAN2"
        end
    end
    for _, g in ipairs({ "INVTYPE_WEAPONMAINHAND", "INVTYPE_WEAPONOFFHAND", "INVTYPE_RANGED" }) do
        local v = rawget(_G, g)
        if type(v) == "string" then lines[#lines + 1] = L("ITEMTYPEEQUIPPED") .. " - " .. v end
    end
    for _, s in ipairs(lines) do
        local ua = ns.Copies.Translate(s)
        if not (ua and Cyr(ua)) then bad[#bad + 1] = s end
    end
    return #lines, bad
end

R[15] = function()
    local S, out, ns = TellMeWhenStandIn, {}, H.ns.UADD_TellMeWhen
    local C, T, e = TMW.CNDT.ConditionsByType, TMW.Types, M.en
    local G = UADD.Glossary
    -- 1. glued parts
    Res(out, "glued: a part whose English a STAY key shares is ours (the line whole Ukrainian)",
        C.BUFFDUR.text == UK.type .. " - " .. UK.dur, C.BUFFDUR.text)
    Res(out, "glued: a number template filled in code is ours with its number",
        C.BUFFTT1.text == UK.type .. " - " .. UK.ttn:format(1), C.BUFFTT1.text)
    Res(out, "glued: a weapon slot global takes its glossary word",
        C.WORNMH.text == UK.worn .. " - " .. G.Text("gear.main_hand"), C.WORNMH.text)
    local alone = ns.Copies.Translate(e["L:" .. S.KEYS.dur])
    Res(out, "the STAY key's English as a whole text stays English", alone == nil, alone)

    -- 2. an open list, then held: rows drawn from arg1 / arg2 (two English, one word of ours)
    S.OpenMenu({
        { text = T.cooldown.name, arg1 = T.cooldown, tooltipTitle = T.cooldown.name, tooltipText = T.buff.desc },
        { text = C.SPELLCD.text, arg1 = {}, arg2 = C.SPELLCD, tooltipTitle = C.SPELLCD.text },
        { text = C.BUFFDUR.text, arg1 = {}, arg2 = C.BUFFDUR, tooltipTitle = C.BUFFDUR.text },
    })
    M.wait(0.1)
    local r1, r2, r3 = S.rows[1], S.rows[2], S.rows[3]
    local function Rows() return { r1.text:GetText(), r2.text:GetText(), r3.text:GetText(), r1.tooltipTitle, r2.tooltipTitle } end
    local was = Rows()
    M.key(true)
    local held = Rows()
    M.key(false)
    local back = Rows()
    local enWant = { e["T:cooldown.name"], e["C:SPELLCD.text"], e["C:BUFFDUR.text"], e["T:cooldown.name"], e["C:SPELLCD.text"] }
    local uaWant = { UK.cdType, UK.cdCond, UK.type .. " - " .. UK.dur, UK.cdType, UK.cdCond }
    local function Same(a, b) for i = 1, #b do if a[i] ~= b[i] then return false end end return true end
    Res(out, "list open before the hold: rows ours", Same(was, uaWant), table.concat(was, "|"))
    Res(out, "held: each row English as drawn (two English sharing one word of ours), its tip fields too",
        Same(held, enWant), table.concat(held, "|"))
    Res(out, "released: rows ours again", Same(back, uaWant), table.concat(back, "|"))

    -- 3. a row's tip shown while the key goes down and up: filled again by the row's own OnEnter
    Over(r1, true)
    ExecuteFrameScript(r1, "OnEnter")
    local a = Tip1()
    M.key(true)
    local b = Tip1()
    M.key(false)
    local c = Tip1()
    Over(r1, false)
    GameTooltip:Hide()
    Res(out, "a list row's tip shown: ours -> held English -> released ours",
        a == UK.cdType and b == e["T:cooldown.name"] and c == UK.cdType, tostring(a) .. "|" .. tostring(b) .. "|" .. tostring(c))
    S.Close()

    -- 4. the icon type dropdown's TMW:TT tip (its title a function of the type's name)
    local dd = S.TypeDropdown()
    Over(dd, true)
    ExecuteFrameScript(dd, "OnEnter")
    a = Tip1()
    M.key(true)
    b = Tip1()
    M.key(false)
    c = Tip1()
    Over(dd, false)
    ExecuteFrameScript(dd, "OnLeave")
    Res(out, "the icon type dropdown's tip shown (TMW:TT): ours -> held English -> released ours",
        a == UK.cdType and b == e["T:cooldown.name"] and c == UK.cdType, tostring(a) .. "|" .. tostring(b) .. "|" .. tostring(c))
    -- a tip of another owner is left alone
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine("Zorp")
    GameTooltip:Show()
    M.key(true) M.key(false)
    Res(out, "a tip of another owner is left as it is", Tip1() == "Zorp", Tip1())
    GameTooltip:Hide()
    return out
end
