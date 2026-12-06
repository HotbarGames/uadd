-- Step 25 of flow_ofa.py (a game whose glyph tables measure, lesson 5): OneForAll's trainer window
-- (UADD_OneForAll/Trained.lua, the trainer footer in Routed.lua Coins; lessons 5, 6, 9, 17, 20, 31, 78), each label
-- built as the pinned 6.8.0 code builds it (lesson 60):
--   UI/TrainerSpells.lua:350-364  the frame "OneForAllTrainerSpells" 470 x 632; f.title (GameFontNormalLarge, then
--                                 SetFont size 20), no width; after a crest 46 wide at 16, 12 from it
--   :429-431                      f.total (GameFontHighlight) and f.legend (GameFontHighlightSmall) on one row
--   :996, :1021, :1030            f.title: format(L["Class quests - %s"] / ["Weapon skills - %s"] /
--                                 ["Class trainer - %s"], className(c))
--   :1066                         row.name (290 wide, no wrap): spell .. "   |cff9d9d9d" .. format(L["Rank %s"], rank)
--                                 .. "|r" .. "  |cff9d9d9d" .. L["(talent)"] .. "|r" .. sideTag
--   :1100-1101                    row.id (a spell's), row.label, then a spell alone when it has no tail (rank 0)
--   :786                          a pet row: name .. rank .. "   |cff9d9d9d" .. format(L["%s TP"], tp) .. "|r"
--   :918                          a grimoire row: spell .. rank .. "   |cffa38ad6" .. L[e.demon] .. "|r"
--   :817, :950, :1087             f.total: format(L["Available now: %d  |  Cost: %s%s"], n, money(c), " + ?" or "")
-- All parts known: whole Ukrainian in our font; one unknown, or ours too wide: whole English. Held, off: the
-- English; on again: ours.
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local Plain, CyrFont, Res, Key, Uadd = h.Plain, h.CyrFont, h.Res, h.Key, h.Uadd

R.trainer = function()
    local out = {}
    M.inject()
    local ns = H.ns.UADD_OneForAll
    local A = UADD.UALL
    local spell, npc = A.Spell, A.Npc
    local LONG = string.rep("Довжелезне ", 9) .. "заклинання"
    local SPELLS = { ["Plonk Bolt"] = "Плонк-стріла", ["Wobble Ward"] = LONG }
    A.Spell = function(n) return SPELLS[n] end
    A.Npc = function(n) if n == "Plonkling" then return "Плонкеня" end return nil end
    ns.Words.Forget()
    UADD.NameForget()
    local function O(en) return ns.OFA[Key(en)] end
    local function F(en, ...) local t = O(en) return t and string.format(t, ...) end
    local GREY3, GREY2, DEMON = "   |cff9d9d9d", "  |cff9d9d9d", "   |cffa38ad6"
    local BLUE, RED = "  |cff4a90ff", "  |cffff4a4a"
    local mage = UADD.Glossary.Text("class.mage")

    local f = CreateFrame("Frame", "OneForAllTrainerSpells", UIParent)
    f:SetSize(470, 632)
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    do local font, _, flags = f.title:GetFont() f.title:SetFont(font, 20, flags) end
    f.total = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.legend = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.legend:SetText("Wobble = plonk, ? = gizmo")
    f.child = CreateFrame("Frame", nil, f)
    f.child:SetSize(430, 500)
    local other = CreateFrame("Frame", nil, f)        -- not its scroll child: another view's rows
    -- a row as getRow (:452-463) makes it; `refresh` (:1100) sets row.id (a spell's) and row.label before its text
    local function Row(text, id, label, parent)
        local r = CreateFrame("Frame", nil, parent or f.child)
        r:SetSize(430, 22)
        r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        r.name:SetWidth(290) r.name:SetWordWrap(false)
        do local font, _, flags = r.name:GetFont() if font then r.name:SetFont(font, 12, flags) end end
        r.id, r.label = id, label
        r.name:SetText(text)
        return r.name
    end
    local rows = {
        Row("Plonk Bolt" .. GREY3 .. "Rank 3|r"),                                          -- 1 a spell, its rank
        Row("Plonk Bolt" .. GREY2 .. "(talent)|r"),                                        -- 2 a talent, no rank
        Row("Plonk Bolt" .. GREY3 .. "Rank 2|r" .. GREY2 .. "(talent)|r" .. BLUE .. "(only Alliance)|r"),
        Row("Plonk Bolt" .. GREY3 .. "Rank 4|r" .. GREY3 .. "12 TP|r"),                    -- 4 a pet row
        Row("Plonk Bolt" .. GREY3 .. "Rank 1|r" .. DEMON .. "Plonkling|r"),                -- 5 a grimoire row
        Row("Wobbly Gizmo" .. GREY3 .. "Rank 3|r"),                                        -- 6 a spell no source has
        Row("Plonk Bolt" .. GREY3 .. "Rank 3|r" .. GREY2 .. "wobbly gizmo|r"),             -- 7 a tail not its
        Row("Plonk Bolt" .. DEMON .. "Wobblekin|r"),                                       -- 8 a demon no source has
        Row("Wobble Ward" .. GREY3 .. "Rank 3|r"),                                         -- 9 ours wider than 290
        Row("Plonk Bolt" .. RED .. "(only Horde)|r"),                                      -- 10
        Row("Plonk Bolt", 101, "Plonk Bolt"),                                              -- 11 a spell alone (rank 0)
        Row("Wobbly Gizmo", 102, "Wobbly Gizmo"),                                          -- 12 alone, no source has it
        Row("Plonk Bolt", nil, "Plonk Bolt"),                                              -- 13 another view (no id)
        Row("Plonk Bolt", 103, "Wobbly Gizmo"),                                            -- 14 not its row's spell
        Row("Plonk Bolt", 104, "Plonk Bolt", other),                                       -- 15 not on its scroll child
    }
    local en = {}
    for i, fs in ipairs(rows) do en[i] = fs:GetText() end
    local rank = function(n) return GREY3 .. (F("Rank %s", n) or "?") .. "|r" end
    local talent = GREY2 .. (O("(talent)") or "?") .. "|r"
    local want = {
        "Плонк-стріла" .. rank(3),
        "Плонк-стріла" .. talent,
        "Плонк-стріла" .. rank(2) .. talent .. BLUE .. (O("(only Alliance)") or "?") .. "|r",
        "Плонк-стріла" .. rank(4) .. GREY3 .. (F("%s TP", 12) or "?") .. "|r",
        "Плонк-стріла" .. rank(1) .. DEMON .. "Плонкеня|r",
        en[6], en[7], en[8], en[9],
        "Плонк-стріла" .. RED .. (O("(only Horde)") or "?") .. "|r",
        "Плонк-стріла", en[12], en[13], en[14], en[15],
    }
    local NAMES = { "row: a spell and its rank", "row: a talent with no rank", "row: rank, talent and its side",
        "row: a pet skill, its rank and TP", "row: a grimoire, its rank and demon", "row: a spell no source has: English",
        "row: a tail not its: English", "row: a demon no source has: English",
        "row: ours wider than its 290: English", "row: only Horde", "row: a spell alone, known by its row",
        "row: a spell alone no source has: English", "row: a spell's name on a row with no spell id: English",
        "row: a name not its row's spell: English", "row: a spell's row off its scroll child: English" }
    local function Texts(list)
        local t = {}
        for i, fs in ipairs(rows) do
            if fs:GetText() ~= list[i] then t[#t + 1] = NAMES[i] .. "=" .. Plain(fs:GetText()) end
        end
        return table.concat(t, " | ")
    end
    local function Shown(list) return Texts(list) == "" end

    f.title:SetText("Class trainer - Mage")
    local MONEY = "1|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t 20|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
    local FOOT = "Available now: %d  |  Cost: %s%s"
    f.total:SetText(string.format(FOOT, 5, MONEY, " + ?"))
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.1)
    for i, fs in ipairs(rows) do
        Res(out, NAMES[i], want[i] == fs:GetText() and (want[i] == en[i] or CyrFont(fs)), Plain(fs:GetText()))
    end
    -- its title, each shape set again on the label (its SetText hook, as the addon redraws it)
    local function Title(s, w, name)
        f.title:SetText(s)
        M.wait(0.1)
        Res(out, name, w ~= nil and f.title:GetText() == w and (w == s or CyrFont(f.title)), Plain(f.title:GetText()))
    end
    Title("Class trainer - Mage", F("Class trainer - %s", mage), "title: class trainer, the glossary's class")
    Title("Class quests - Mage", F("Class quests - %s", mage), "title: class quests")
    Title("Weapon skills - Mage", F("Weapon skills - %s", mage), "title: weapon skills")
    Title("Class trainer - Wobbler", "Class trainer - Wobbler", "title: a class the glossary lacks: English")
    Title("Class trainer - Маг", "Class trainer - Маг", "title: the game's class word in Cyrillic: left as it shows")
    Title("Class trainer - Mage, Wobbler", "Class trainer - Mage, Wobbler", "title: one class unknown: English")
    f:SetWidth(200)                                   -- a narrow window: ours past its room, wider than its English
    Title("Class quests - Mage", "Class quests - Mage", "title: ours wider than its room and its English: English")
    f:SetWidth(470)
    Title("Class trainer - Mage", F("Class trainer - %s", mage), "title: back to the class trainer")
    -- its footer: the money run (coins are pictures: |T...|t), the tail " + ?" or none. Each set as `refresh` does
    -- (:1122), then its own rule (:1127): total + legend + 24 > width - 40 hides the legend (shown again per page).
    -- Never the two over each other: the legend hidden, or both within width - 40 (2 px of rounding).
    local function Apart()
        return not f.legend:IsShown()
            or f.total:GetStringWidth() + f.legend:GetStringWidth() + 24 <= f:GetWidth() - 40 + 2
    end
    local function Foot(n, money, tail, w, name, legend)
        f.legend:Show()
        local s = string.format(FOOT, n, money, tail)
        f.total:SetText(s)
        if f.total:GetStringWidth() + f.legend:GetStringWidth() + 24 > f:GetWidth() - 40 then f.legend:Hide() end
        M.wait(0.1)
        local ours = w and UADD.Plural(string.format(O(FOOT) or "", n, money, tail), true)
        Res(out, name, f.total:GetText() == (w and ours or s) and (not w or CyrFont(f.total))
            and (legend == nil or f.legend:IsShown() == legend) and Apart(),
            Plain(f.total:GetText()) .. " legend " .. tostring(f.legend:IsShown()))
    end
    Foot(5, MONEY, " + ?", true, "footer: a cost not known yet (\" + ?\"), the legend beside it", true)
    Foot(3, MONEY, "", true, "footer: no tail")
    Foot(2, "45|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t", "", true, "footer: copper only")
    Foot(5, MONEY, " + wobble", false, "footer: a tail with words: English")
    Foot(5, MONEY, " + ü", false, "footer: a tail with a letter past ASCII: English")
    Foot(5, MONEY, ": ?", false, "footer: a tail with a mark not its: English")
    local wide = "1|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t 99|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
    f:SetWidth(380)                                   -- a narrow window: ours past the legend shown: English
    Foot(7, wide, " + ?", false, "footer: ours past the legend shown beside it: English")
    f:SetWidth(250)                                   -- narrower: ours past the window and wider than its English
    Foot(8, wide, " + ?", false, "footer: ours wider than its window and than its English: English")
    f:SetWidth(470)
    Foot(5, MONEY, " + ?", true, "footer: back to its width, the legend beside it", true)
    -- held, off, on again
    local titleOurs, footOurs = f.title:GetText(), f.total:GetText()
    local function Labels(list, t, ft)
        return Shown(list) and f.title:GetText() == t and f.total:GetText() == ft
    end
    local tEn, fEn = "Class trainer - Mage", string.format(FOOT, 5, MONEY, " + ?")
    M.key(true)
    Res(out, "held: the English", Labels(en, tEn, fEn), Texts(en) .. " / " .. Plain(f.title:GetText()))
    M.key(false)
    Res(out, "released: ours again", Labels(want, titleOurs, footOurs), Texts(want) .. " / " .. Plain(f.title:GetText()))
    Uadd("off")
    Res(out, "off: the English back", Labels(en, tEn, fEn), Texts(en) .. " / " .. Plain(f.title:GetText()))
    Uadd("on")
    ns.Screen.Sync() M.wait(0.1)
    Res(out, "on again: ours", Labels(want, titleOurs, footOurs), Texts(want) .. " / " .. Plain(f.title:GetText()))
    -- a long legend beside it, then ours swapped in out of a refresh (the hold key's release: its rule never runs):
    -- the legend grown while held until its English total just fits beside it; ours, wider, must stay English
    local room = f:GetWidth() - 40
    local oursW = f.total:GetStringWidth()
    M.key(true)
    local enW = f.total:GetStringWidth()
    local leg = "Wobble = plonk, ? = gizmo"
    f.legend:Show()
    f.legend:SetText(leg)
    while #leg < 400 do
        f.legend:SetText(leg .. "o")
        if enW + f.legend:GetStringWidth() + 24 > room then f.legend:SetText(leg) break end
        leg = leg .. "o"
    end
    M.key(false)
    Res(out, "footer: ours past a long legend drawn beside it, swapped out of a refresh: English",
        oursW > enW + 4 and f.total:GetText() == fEn and f.legend:IsShown() and Apart(),
        Plain(f.total:GetText()) .. string.format(" ours %.0f en %.0f legend %.0f room %d", oursW, enW,
            f.legend:GetStringWidth(), room))
    f.legend:SetText("Wobble = plonk, ? = gizmo")
    Foot(5, MONEY, " + ?", true, "footer: its legend short again: ours beside it", true)
    f:Hide()
    A.Spell, A.Npc = spell, npc
    ns.Words.Forget()
    UADD.NameForget()
    return out
end
