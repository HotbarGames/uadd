-- Game globals TellMeWhen shows in its own texts, with their glossary meaning. UALL Forever leaves them English
-- there. The global itself is never written; ours only while the global is English (lesson 15), the English back
-- always (lesson 23).
--   * WORDS sit in the lines it copied at its load (condition names, alone or glued: "MANA - Max"): Copies.lua.
--   * LABELS sit only on its option frames (a header, a dropdown's shown pick, its Okay button): Redraw.lua and
--     Fonts.lua swap the exact label, and only at the spot TellMeWhen itself puts that global (Gm.At, lesson 13:
--     by source, never by the words; a group or icon the player names "Combat" or "None" shows that name in its
--     lists, tips and titles). NONE is never a WORD: TellMeWhen compares its registry texts with NONE.
--   * Sense (lesson 55): a global's English must be one of its glossary entry's English; a client whose global
--     says something else keeps it English.

local _, ns = ...
local U = UADD
local Gm = {}
ns.Game = Gm

local WORDS = {
    HEALTH = "game.health", PET = "game.pet", MANA = "game.mana", ENERGY = "game.energy", RAGE = "game.rage",
    FOCUS = "game.focus_resource", RUNIC_POWER = "game.runic_power",
    SPELL_STAT1_NAME = "stat.strength", SPELL_STAT2_NAME = "stat.agility", SPELL_STAT3_NAME = "stat.stamina",
    SPELL_STAT4_NAME = "stat.intellect", SPELL_STAT5_NAME = "stat.spirit", STAT_CRITICAL_STRIKE = "stat.crit",
    STAT_HASTE = "stat.haste", STAT_SPELLPOWER = "stat.spell_power", RANGED_ATTACK_POWER = "stat.ranged_attack_power",
    STAT_ATTACK_POWER = "stat.attack_power", MELEE_ATTACK_POWER = "stat.attack_power", MANA_REGEN = "stat.mana_regen",
    MANA_REGEN_COMBAT = "stat.combat_regen", ARMOR = "stat.armor", STAT_DODGE = "stat.dodge", STAT_PARRY = "stat.parry",
    STAT_BLOCK = "stat.block", DEFENSE = "stat.defense", STAT_EXPERTISE = "stat.expertise",
    -- the weapon slots it glues after a key (ITEMTYPEEQUIPPED - the slot, the swing timer, weapon imbues)
    INVTYPE_WEAPONMAINHAND = "gear.main_hand", INVTYPE_WEAPONOFFHAND = "gear.off_hand", INVTYPE_RANGED = "gear.ranged",
}
local LABELS = {
    OKAY = "ui.ok", COMBAT = "meter.combat", ROLE = "ui.role", SPECIALIZATION = "game.specialization",
    PRIMARY = "ui.dir_primary", SECONDARY = "ui.dir_secondary", NONE = "ui.none",
    SOUND_VOLUME = "ui.sound_effects", FX_VOLUME = "ui.sound_effects", MUSIC_VOLUME = "ui.music",
    AMBIENCE_VOLUME = "ui.ambience", DIALOG_VOLUME = "ui.dialog_channel",
}
-- The one spot each label's global has in TellMeWhen's code (Gm.At):
--   head: a panel's title, its Header (SetTitle(COMBAT / ROLE / SPECIALIZATION); the layout direction boxes'
--         SetTexts(PRIMARY / SECONDARY), which only set their Header);
--   pick: the shown pick (Text) of the sound channel and Cooldown Manager dropdowns (SoundChannel,
--         CDMViewerDropdown: NONE, a channel), and the rows of the sound channel list while it is open;
--   okay: the label of an Okay button of its own (OkayButton, Okay, AcceptButton, Exit).
local SPOT = {
    OKAY = "okay", COMBAT = "head", ROLE = "head", SPECIALIZATION = "head", PRIMARY = "head", SECONDARY = "head",
    NONE = "pick", SOUND_VOLUME = "pick", FX_VOLUME = "pick", MUSIC_VOLUME = "pick", AMBIENCE_VOLUME = "pick",
    DIALOG_VOLUME = "pick",
}
local PICKS = { "SoundChannel", "CDMViewerDropdown" }
local OKAYS = { "OkayButton", "Okay", "AcceptButton", "Exit" }
Gm.WORDS, Gm.LABELS, Gm.SPOT = WORDS, LABELS, SPOT

local find = string.find
local CYR = "[\208\209]"
local words, labels, back = nil, nil, {}
local spots, labelBack = {}, {}                 -- English of a label -> its spot; ours -> its label's English

-- Ours for global `name` with meaning `id`: (its English, ours) when the meaning fits, else nil.
local function One(name, id)
    local en = rawget(_G, name)
    local G = U.Glossary
    local e = type(en) == "string" and en ~= "" and G and type(G.entries) == "table" and G.entries[id]
    if type(e) ~= "table" or type(e.en) ~= "table" then return nil end
    for _, x in ipairs(e.en) do
        if x == en then
            local ua = G.Text(id)
            if type(ua) == "string" and ua ~= "" and ua ~= en then return en, ua end
            return nil
        end
    end
    return nil
end

local function Fill(list, into, extra, bk, spot)
    for name, id in pairs(list) do
        local en, ua = One(name, id)
        if en then
            if not find(en, CYR) then
                local had = into[en]
                if had == nil then into[en] = ua elseif had ~= ua then into[en] = false end
            end
            local b = bk[ua]
            if b == nil then bk[ua] = en elseif b ~= en then bk[ua] = false end
            if spot then
                local s = spots[en]
                if s == nil then spots[en] = spot[name] elseif s ~= spot[name] then spots[en] = false end
            end
        end
    end
    if extra then extra(into) end
end

-- The expertise rating's name sits under a number the client gives (COMBAT_RATING_NAME .. CR_EXPERTISE).
local function Expertise(into)
    local cr = rawget(_G, "CR_EXPERTISE")
    if type(cr) ~= "number" then return end
    local en, ua = One("COMBAT_RATING_NAME" .. cr, "stat.expertise")
    if en and not find(en, CYR) and into[en] == nil then into[en] = ua end
    if ua and back[ua] == nil then back[ua] = en end
end

-- The maps again (the globals may have turned Cyrillic since: UALL Forever loads after us).
function Gm.Refresh()
    words, labels = {}, {}
    for _, t in ipairs({ back, spots, labelBack }) do
        for k in pairs(t) do t[k] = nil end
    end
    Fill(WORDS, words, Expertise, back)
    Fill(LABELS, labels, nil, labelBack, SPOT)
end

local function Ready() if not words then Gm.Refresh() end end

-- Ours for a whole copied text that is one game word, or nil.
function Gm.Word(en)
    if type(en) ~= "string" then return nil end
    Ready()
    return words[en] or nil
end

-- Ours for a whole label's English, wherever it shows, or nil (only to tell a known text: Module.lua's missed test).
function Gm.Label(en)
    if type(en) ~= "string" then return nil end
    Ready()
    return labels[en] or nil
end

-- The English of a copied word that is exactly ours, or nil.
function Gm.Back(ua)
    if type(ua) ~= "string" then return nil end
    Ready()
    return back[ua] or nil
end

local function Parent(f)
    if type(f) ~= "table" or type(f.GetParent) ~= "function" then return nil end
    local ok, p = pcall(f.GetParent, f)
    return ok and type(p) == "table" and p or nil
end

local function Keyed(parent, child, keys)
    if not parent then return false end
    for i = 1, #keys do
        local ok, v = pcall(rawget, parent, keys[i])
        if ok and v == child then return true end
    end
    return false
end

-- The sound channel dropdown, when its list is the one open (TMW.DD.OPEN_MENU) and fs is a row of that list.
local function ChannelRow(fs)
    local TMW = rawget(_G, "TMW")
    local DD = type(TMW) == "table" and rawget(TMW, "DD")
    local open = type(DD) == "table" and rawget(DD, "OPEN_MENU")
    if not open or not Keyed(Parent(open), open, { "SoundChannel" }) then return false end
    local lists, f = rawget(_G, "TMWDropDowns"), fs
    for _ = 1, 4 do
        f = Parent(f)
        if not f then return false end
        if f == lists then return true end
    end
    return false
end

-- The spot fs has in TellMeWhen's own UI (SPOT), or nil: any other text, a player's name among them, is left.
function Gm.At(fs)
    local p = Parent(fs)
    if not p then return nil end
    if Keyed(p, fs, { "Header" }) then return "head" end
    local gp = Parent(p)
    if Keyed(p, fs, { "Text" }) and Keyed(gp, p, PICKS) then return "pick" end
    if Keyed(gp, p, OKAYS) and type(p.GetFontString) == "function" then
        local ok, own = pcall(p.GetFontString, p)
        if ok and own == fs then return "okay" end
    end
    if ChannelRow(fs) then return "pick" end
    return nil
end

-- Ours for a label fs shows, only at its global's own spot; or nil.
function Gm.LabelAt(fs, en)
    if type(en) ~= "string" then return nil end
    Ready()
    local ua = labels[en]
    if not ua or not spots[en] or Gm.At(fs) ~= spots[en] then return nil end
    return ua
end

-- The English of a label of ours fs shows, only at that global's own spot; or nil.
function Gm.BackAt(fs, ua)
    if type(ua) ~= "string" then return nil end
    Ready()
    local en = labelBack[ua]
    if not en or not spots[en] or Gm.At(fs) ~= spots[en] then return nil end
    return en
end
