-- TellMeWhen's keys that it formats once at its load (Localization/StaticFormats.lua): by our load L holds the
-- filled English, so the raw Ukrainian template cannot go in. Each is built again here from our template and the
-- same parts TellMeWhen used, then put into L like Swap.lua's (English back only while ours: lesson 23).
--   * A part is one of: our word of another key ("k"), a spell's name with its icon ("s") or alone ("n") through
--     the UALL Forever / ClassicUA routes (lesson 20), the player's name ("p", free), a number ("v"), a "%s"
--     TellMeWhen fills later ("lit"), or a game global with a glossary word ("g").
--   * One part with no Ukrainian (a spell no source knows, a game global with no glossary word, a key with no
--     row): the whole line stays English (no half lines).
--   * `alt`: TellMeWhen picks other spells when the first one is not in the client; we pick the same way.
-- No English of TellMeWhen is here: only key names, spell ids and the joins.

local _, ns = ...
local U = UADD
local S = {}
ns.Static = S

local function k(key) return { "k", key } end
local function s(id) return { "s", id } end
local function n(id) return { "n", id } end
local P, LIT = { "p" }, { "lit" }
local function v(x) return { "v", x } end
local function g(name, id) return { "g", name, id } end

local CHOOSE3, FAKEHID, SHOWWHEN = k("ICONMENU_CHOOSENAME3"), k("ICONALPHAPANEL_FAKEHIDDEN"), k("ICONMENU_SHOWWHEN")
local IMPEXP, CLEU = k("IMPORT_EXPORT"), k("ICONMENU_CLEU")

-- key -> { parts } (format), or { join = true, parts } (glued after its own text with a blank line), or
-- { alt = { when, parts } }. TellMeWhen glues with CR LF twice; ours joins with a plain blank line (no CR in our
-- texts: tools.test_font_chars).
local JOIN = "\n\n"
local SPEC = {
    ICONMENU_UNITCOOLDOWN_DESC = { s(336126), n(336126), alt = { 336126, { s(42292), n(42292) } } },
    ICONMENU_REACTIVE_DESC = { s(5308), s(119996), s(24275), alt = { 119996, { s(5308), s(7384), s(19306) } } },
    HELP_FIRSTUCD = { CHOOSE3, n(65547), n(47528), n(2139), n(62618), n(62618),
        alt = { 62618, { CHOOSE3, n(5277), n(586), n(2139), n(853), n(853) } } },
    HELP_MISSINGDURS = { LIT, n(1766) },
    ICONTYPE_SWINGTIMER_TIP = { n(75), k("ICONMENU_SPELLCOOLDOWN"), k("ICONMENU_SPELLCOOLDOWN"), n(75), v(75) },
    ICONTYPE_SWINGTIMER_TIP_APPLYSETTINGS = { n(75) },
    ICONMENU_IGNORENOMANA_DESC = { s(24275), s(5308) },
    REACTIVECNDT_DESC = { s(24275), s(5308) },
    CLEU_DAMAGE_SHIELD_DESC = { s(31271), s(30482), s(324) },
    CLEU_DAMAGE_SHIELD_MISSED_DESC = { s(31271), s(30482), s(324) },
    CLEU_SPELL_STOLEN_DESC = { s(30449) },
    SPELLCHARGES_DESC = { s(109132), s(115308) },
    SPELLCHARGETIME_DESC = { s(109132), s(105174) },
    ICONMENU_ICD_DESC = { k("ICONMENU_ICDTYPE") },
    MESSAGERECIEVE = { LIT, IMPEXP },
    TEXTLAYOUTS_NOEDIT_DESC = { IMPEXP },
    PROFILES_COPY_DESC = { k("IMPORT_FROMBACKUP"), IMPEXP },
    PROFILES_DELETE_DESC = { k("IMPORT_FROMBACKUP"), IMPEXP },
    ICONMENU_UNIT_DESC = { P },
    ICONMENU_UNIT_DESC_CONDITIONUNIT = { P },
    SOUND_EVENT_ONSTACK_DESC = { k("ICONMENU_DRS") },
    ICONMENU_APPENDCONDT = { k("CONDITIONPANEL_ICON") },
    ICONMENU_SPELLCAST_COMPLETE_DESC = { CHOOSE3 },
    ICONMENU_SPELLCAST_START_DESC = { CHOOSE3 },
    ICONMENU_ICDAURA_DESC = { CHOOSE3 },
    SORTBYNONE_DESC = { CHOOSE3 },
    CLEU_TIMER_DESC = { CHOOSE3 },
    UIERROR_TIMER_DESC = { CHOOSE3, from = "CLEU_TIMER_DESC" },   -- TellMeWhen formats the filled CLEU line again
    SOUND_EVENT_ONSHOW_DESC = { FAKEHID },
    SOUND_EVENT_ONHIDE_DESC = { FAKEHID },
    CONDITIONPANEL_ICON_DESC = { FAKEHID },
    CONDITIONPANEL_ICONSHOWNTIME_DESC = { FAKEHID },
    CONDITIONPANEL_ICONHIDDENTIME_DESC = { FAKEHID },
    ICONMENU_META_DESC = { FAKEHID },
    UIPANEL_GROUPSORT_fakehidden = { FAKEHID },
    UIPANEL_GROUPSORT_fakehidden_DESC = { FAKEHID },
    ICONMENU_BUFFCHECK_DESC = { k("ICONMENU_BUFFDEBUFF") },
    UIPANEL_GROUPALPHA_DESC = { FAKEHID },
    HELP_CNDT_PARENTHESES_FIRSTSEE = { k("CONDITIONPANEL_ANDOR") },
    HELP_BUFF_NOSOURCERPPM = { LIT, k("ICONMENU_ONLYMINE") },
    CODESNIPPET_ORDER_DESC = { k("CODESNIPPET_GLOBAL"), k("CODESNIPPET_PROFILE") },
    CLEU_NOFILTERS = { CLEU, LIT },
    CLEU_SPELL_DAMAGE_CRIT_DESC = { k("CLEU_SPELL_DAMAGE") },
    CLEU_SPELL_DAMAGE_NONCRIT_DESC = { k("CLEU_SPELL_DAMAGE") },
    CLEU_SPELL_HEAL_CRIT_DESC = { k("CLEU_SPELL_HEAL") },
    CLEU_SPELL_HEAL_NONCRIT_DESC = { k("CLEU_SPELL_HEAL") },
    UIPANEL_GROUPSORT_value_DESC = { k("ICONMENU_VALUE") },
    UIPANEL_GROUPSORT_valuep_DESC = { k("ICONMENU_VALUE") },
    IE_NOLOADED_ICON_DESC = { k("GROUP") },
    SOUND_CHANNEL_DESC = { k("SOUND_CHANNEL_MASTER") },
    ANIM_INFINITE_DESC = { k("ANIM_ICONCLEAR") },
    DT_DOC_AuraSource = { k("ICONMENU_BUFFDEBUFF") },
    DT_DOC_Source = { CLEU },
    DT_DOC_Destination = { CLEU },
    DT_DOC_Extra = { CLEU },
    DT_DOC_LocType = { k("LOSECONTROL_ICONTYPE") },
    ICONTYPE_DEFAULT_INSTRUCTIONS = { k("ICONMENU_TYPE"), k("ICONMENU_ENABLE") },
    CLEU_SOURCEUNITS_DESC = { k("ICONMENU_UNIT_DESC"), join = true },
    CLEU_DESTUNITS_DESC = { k("ICONMENU_UNIT_DESC"), join = true },
    ERRORS_FRAME_DESC = { g("ERR_SPELL_COOLDOWN") },
    ERROR_NO_LOCKTOGGLE_IN_LOCKDOWN = { k("UIPANEL_COMBATCONFIG") },
    ERROR_ACTION_DENIED_IN_LOCKDOWN = { k("UIPANEL_COMBATCONFIG") },
    ICONMENU_SHOWTIMERTEXT_NOOCC_DESC = { k("ICONMENU_SHOWTIMERTEXT") },
    ANN_FCT_DESC = { g("FLOATING_COMBAT_SELF_LABEL") },
    ICONMENU_DOTWATCH_GCREQ_DESC = { k("ICONMENU_CTRLGROUP"), k("ICONMENU_ENABLE") },
    ICONMENU_LIGHTWELL_DESC = { s(724) },
    ICONMENU_CUSTOMTEX_DESC = { k("ICONMENU_CUSTOMTEX_MOPAPPEND_DESC"), join = true },
    ANIM_TEX_DESC = { k("ICONMENU_CUSTOMTEX_MOPAPPEND_DESC"), join = true },
    CONDITIONALPHA_METAICON_DESC = { SHOWWHEN, k("CONDITIONS") },
    DURATIONALPHA_DESC = { SHOWWHEN },
    STACKALPHA_DESC = { SHOWWHEN },
    VALUEALPHA_DESC = { SHOWWHEN },
    DOMAIN_GLOBAL_NC = { nc = "DOMAIN_GLOBAL" },               -- its colour codes taken out
    BurstHaste = { spells = { 32182, 2825 } },                  -- two spell names, nothing of ours
}
S.SPEC = SPEC
-- In StaticFormats.lua's order: a key used by a later one is built first.
local ORDER = {
    "ICONMENU_UNITCOOLDOWN_DESC", "ICONMENU_REACTIVE_DESC", "HELP_FIRSTUCD", "DOMAIN_GLOBAL_NC", "HELP_MISSINGDURS",
    "ICONTYPE_SWINGTIMER_TIP", "ICONTYPE_SWINGTIMER_TIP_APPLYSETTINGS", "ICONMENU_IGNORENOMANA_DESC",
    "REACTIVECNDT_DESC", "CLEU_DAMAGE_SHIELD_DESC", "CLEU_DAMAGE_SHIELD_MISSED_DESC", "CLEU_SPELL_STOLEN_DESC",
    "SPELLCHARGES_DESC", "SPELLCHARGETIME_DESC", "ICONMENU_ICD_DESC", "MESSAGERECIEVE", "TEXTLAYOUTS_NOEDIT_DESC",
    "PROFILES_COPY_DESC", "PROFILES_DELETE_DESC", "ICONMENU_UNIT_DESC", "ICONMENU_UNIT_DESC_CONDITIONUNIT",
    "SOUND_EVENT_ONSTACK_DESC", "ICONMENU_APPENDCONDT", "ICONMENU_SPELLCAST_COMPLETE_DESC",
    "ICONMENU_SPELLCAST_START_DESC", "ICONMENU_ICDAURA_DESC", "SORTBYNONE_DESC", "CLEU_TIMER_DESC",
    "UIERROR_TIMER_DESC", "SOUND_EVENT_ONSHOW_DESC", "SOUND_EVENT_ONHIDE_DESC", "CONDITIONPANEL_ICON_DESC",
    "CONDITIONPANEL_ICONSHOWNTIME_DESC", "CONDITIONPANEL_ICONHIDDENTIME_DESC", "ICONMENU_META_DESC",
    "UIPANEL_GROUPSORT_fakehidden", "UIPANEL_GROUPSORT_fakehidden_DESC", "ICONMENU_BUFFCHECK_DESC",
    "UIPANEL_GROUPALPHA_DESC", "HELP_CNDT_PARENTHESES_FIRSTSEE", "HELP_BUFF_NOSOURCERPPM", "CODESNIPPET_ORDER_DESC",
    "CLEU_NOFILTERS", "CLEU_SPELL_DAMAGE_CRIT_DESC", "CLEU_SPELL_DAMAGE_NONCRIT_DESC", "CLEU_SPELL_HEAL_CRIT_DESC",
    "CLEU_SPELL_HEAL_NONCRIT_DESC", "UIPANEL_GROUPSORT_value_DESC", "UIPANEL_GROUPSORT_valuep_DESC",
    "IE_NOLOADED_ICON_DESC", "SOUND_CHANNEL_DESC", "ANIM_INFINITE_DESC", "DT_DOC_AuraSource", "DT_DOC_Source",
    "DT_DOC_Destination", "DT_DOC_Extra", "DT_DOC_LocType", "ICONTYPE_DEFAULT_INSTRUCTIONS", "CLEU_SOURCEUNITS_DESC",
    "CLEU_DESTUNITS_DESC", "ERRORS_FRAME_DESC", "ERROR_NO_LOCKTOGGLE_IN_LOCKDOWN", "ERROR_ACTION_DENIED_IN_LOCKDOWN",
    "ICONMENU_SHOWTIMERTEXT_NOOCC_DESC", "ANN_FCT_DESC", "ICONMENU_DOTWATCH_GCREQ_DESC", "BurstHaste",
    "ICONMENU_LIGHTWELL_DESC", "ICONMENU_CUSTOMTEX_DESC", "ANIM_TEX_DESC", "CONDITIONALPHA_METAICON_DESC",
    "DURATIONALPHA_DESC", "STACKALPHA_DESC", "VALUEALPHA_DESC",
}
S.ORDER = ORDER

-- Game globals our lines may hold, with their glossary meaning (lesson 9: never a word of our own).
local GLOSS = {}

function S.Owns(key) return SPEC[key] ~= nil end

local function SpellInfo(id)
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, id)
        if ok and type(info) == "table" then return info.name, info.iconID end
        return nil
    end
    if type(GetSpellInfo) ~= "function" then return nil end
    local ok, name, _, icon = pcall(GetSpellInfo, id)
    if ok then return name, icon end
    return nil
end

local made = {}        -- key -> our built line, this build (nil: stays English)
local orig = {}        -- key -> its English (first look)
local live = {}        -- key -> the line of ours put in L, while it is there
local paired = {}      -- key -> true once its English -> ours went to Swap's map
local waits = 0

-- One part as Ukrainian, or nil (the line stays English).
local function Part(p)
    local kind = p[1]
    if kind == "k" then
        if SPEC[p[2]] then return made[p[2]] end
        return ns.Swap.Ours(p[2])
    elseif kind == "s" or kind == "n" then
        local name, icon = SpellInfo(p[2])
        if not name or name == "" or not icon then return "?????" end   -- as TellMeWhen: no such spell
        local route = UADD.UALL and UADD.UALL.Spell          -- ClassicUA, then UALL Forever (lesson 20)
        if type(route) ~= "function" then return nil end
        local ua, wait = route(name)
        if wait then waits = waits + 1 end
        if type(ua) ~= "string" then return nil end
        if kind == "n" then return ua end
        if p[2] == 42292 and type(UnitFactionGroup) == "function" then
            icon = "Interface\\Icons\\inv_jewelry_trinketpvp_0" .. (UnitFactionGroup("player") == "Horde" and "2" or "1")
        end
        return ("|T%s:0|t%s"):format(icon, ua)
    elseif kind == "p" then
        local me = type(UnitName) == "function" and UnitName("player")
        return type(me) == "string" and me or nil
    elseif kind == "lit" then return "%s"
    elseif kind == "v" then return tostring(p[2])
    elseif kind == "g" then
        local en = rawget(_G, p[2])
        local id = GLOSS[p[2]]
        local G = U.Glossary
        local ua = id and type(en) == "string" and G and G.Text(id)
        return type(ua) == "string" and ua ~= "" and ua or nil
    end
    return nil
end

local function Build(key)
    local spec = SPEC[key]
    if spec.nc then
        local base = ns.Swap.Ours(spec.nc)
        return base and (base:gsub("|cff00c300", ""):gsub("|r", "")) or nil
    end
    if spec.spells then
        local out = {}
        for i, id in ipairs(spec.spells) do
            local one = Part(s(id))
            if not one then return nil end
            out[i] = one
        end
        return table.concat(out, "/")
    end
    local parts = spec
    if spec.alt and not SpellInfo(spec.alt[1]) then parts = spec.alt[2] end
    local tpl = ns.Swap.Ours(spec.from or key)
    if spec.from then tpl = made[spec.from] end
    if not tpl then return nil end
    local args = {}
    for i = 1, #parts do
        local a = Part(parts[i])
        if not a then return nil end
        args[i] = a
    end
    if spec.join then return tpl .. JOIN .. args[1] end
    local ok, out = pcall(string.format, tpl, unpack(args, 1, #parts))
    return ok and out or nil
end

-- Builds every line of ours and puts it in L (only where L still holds the English we saw). Returns the number of
-- route answers that said "not yet" (the caller builds again later).
function S.Build()
    local L = ns.Swap.Locale()
    if not L then return 0 end
    waits = 0
    for _, key in ipairs(ORDER) do
        local en = orig[key]
        if en == nil then
            local cur = rawget(L, key)
            if type(cur) == "string" and not live[key] then orig[key] = cur en = cur end
        end
        local ok, ua = pcall(Build, key)
        made[key] = ok and ua or nil
        ua = made[key]
        local cur = rawget(L, key)
        if ua and en and ua ~= en then
            if not paired[key] then paired[key] = true ns.Swap.Pair(en, ua) end
            if cur == en or (live[key] and cur == live[key]) then rawset(L, key, ua) live[key] = ua end
        elseif live[key] and cur == live[key] then                     -- ours cannot be built now: English
            rawset(L, key, en)
            live[key] = nil
        end
    end
    return waits
end

function S.Restore()
    local L = ns.Swap.Locale()
    if not L then return end
    for key, put in pairs(live) do
        if rawget(L, key) == put then rawset(L, key, orig[key]) end
        live[key] = nil
    end
end

function S.Count()
    local c = 0
    for _ in pairs(live) do c = c + 1 end
    return c
end
