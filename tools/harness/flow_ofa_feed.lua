-- Step 31 of flow_ofa.py (a game whose glyph tables measure, lesson 5): OneForAll's loot feed lines (UADD_OneForAll/
-- Feed.lua; lessons 5, 56, 103, 108) and its gold buttons' room (ButtonRoom.lua; lesson 5), each built as the pinned
-- 6.20.0 code builds it (6.22.0 the same lines):
--   QoL.lua feedAdd: a nameless row in "OneForAllLootFeed", taken from a pool; its icon shown but for money; e.text 226
--     wide, one line, size 14 "OUTLINE" by hand; lootMessage: "+<item>", "+<n> <item>"; money "+" and coin pictures
--   UI/Widgets.lua GoldButton, the pinned code itself: `_label`, `plate`, icon and words in the middle by the words' width
--     now, its own fit() (words + 18 + icon + gap, never narrower) at its making and in SetLabel, SetArrow (gap 8, no fit)
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local Plain, CyrFont, Res, Key, Uadd = h.Plain, h.CyrFont, h.Res, h.Key, h.Uadd

local function Feed(out, ns)
    local A = UADD.UALL
    local item, byName = A.Item, C_Item.GetItemNameByID
    local LONG = string.rep("Довжелезний ", 6) .. "гаджет"
    local WIDE = "Довжелезний хиткий гаджет для плонку"         -- wider than 226, within the screen's room
    local UK = { ["Plonk Blade"] = "Лезо плонку", ["10 Pound Gizmo"] = "Гаджет на 10 фунтів", ["Wide Gizmo"] = WIDE,
        ["Endless Gizmo"] = LONG }
    local known, asked = {}, 0                              -- UALL Forever's: a name not asked before, in a fight
    A.Item = function(n, id)
        asked = asked + 1
        if n == "Idful Gizmo" then if id == 777 then return "Гаджет за номером" end return nil end
        if n == "Fight Gizmo" or n == "Gone Gizmo" then
            if H.combat and not known[n] then return nil, true end
            known[n] = true
            return "Бойовий гаджет"
        end
        return UK[n]
    end
    C_Item.GetItemNameByID = function(id)
        if id == 777 then return "Idful Gizmo" elseif id == 888 then return "Plonk Blade" end return byName(id) end
    local feed = CreateFrame("Frame", "OneForAllLootFeed", UIParent)
    feed:SetSize(260, 200)
    UIParent.GetRight, feed.GetLeft = function() return 1600 end, function() return 1000 end
    local function Row(text, money)
        local e = CreateFrame("Frame", nil, feed)
        e:SetSize(252, 20)
        e.icon = e:CreateTexture(nil, "ARTWORK") e.icon:SetSize(18, 18)
        e.text = e:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        e.text:SetWidth(226) e.text:SetWordWrap(false)
        local f = e.text:GetFont() e.text:SetFont(f, 14, "OUTLINE")
        e.icon:SetShown(not money)
        e.text:SetText(text)
        return e.text
    end
    local function Is(name, fs, want, width)
        local t, w = fs:GetText() or "", fs:GetWidth()
        Res(out, "feed: " .. name, t == want and (width == nil or w == width)
            and (not want:find("[\208-\210]") or CyrFont(fs)), Plain(t) .. " " .. tostring(w))
    end
    local COIN = "+3|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
    local one, five = Row("+Plonk Blade"), Row("+5 Plonk Blade")
    local ten, unknown = Row("+10 Pound Gizmo"), Row("+Wobbly Gizmo")
    local wide, long, money = Row("+Wide Gizmo"), Row("+Endless Gizmo"), Row(COIN, true)
    Is("one item, at once", one, "+Лезо плонку")
    Is("five of it: its count kept", five, "+5 Лезо плонку")
    Is("a name that starts with a number: no count", ten, "+Гаджет на 10 фунтів")
    Is("a name no source has: whole English, its width", unknown, "+Wobbly Gizmo", 226)
    Is("ours wider than 226: room to the screen's edge", wide, "+" .. WIDE, 420)
    Is("ours longer than that: whole English, its width", long, "+Endless Gizmo", 226)
    Is("money: as it was", money, COIN, 226)
    local _, size, flags = one:GetFont()
    Res(out, "feed: ours at its size 14, its flags kept", size == 14 and flags == "OUTLINE", tostring(size))
    -- near the screen's right edge there is no more room
    feed.GetLeft = function() return 1400 end
    wide:SetText("+3 Wide Gizmo")
    Is("beside the screen's edge: English", wide, "+3 Wide Gizmo", 226)
    feed.GetLeft = function() return 1000 end
    -- the pool: the same row for another line
    wide:SetText("+Wide Gizmo")
    Is("the row again: ours", wide, "+" .. WIDE, 420)
    wide:SetText(COIN)
    Is("the row for money: its own width back", wide, COIN, 226)
    wide:SetText("+2 Wide Gizmo")
    M.key(true)
    Is("held: the English, its own width", wide, "+2 Wide Gizmo", 226)
    Is("held: another", five, "+5 Plonk Blade", 226)
    M.key(false)
    Is("released: ours", wide, "+2 " .. WIDE, 420)
    Uadd("off")
    Is("off: the English, its own width", wide, "+2 Wide Gizmo", 226)
    five:SetText("+6 Plonk Blade")
    Is("off: a new line stays English", five, "+6 Plonk Blade", 226)
    Uadd("on")
    ns.Screen.Sync() M.wait(0.1)
    Is("on again: ours", wide, "+2 " .. WIDE, 420)
    Is("on again: the line written while off", five, "+6 Лезо плонку")
    -- its id from the loot message, which OneForAll may hear first; in a fight too
    H.combat = true
    local late = Row("+Idful Gizmo")
    Is("a fight, no id yet: English", late, "+Idful Gizmo", 226)
    H.fire("CHAT_MSG_LOOT", "You receive loot: |cffffffff|Hitem:777::::::::20:::::|h[Idful Gizmo]|h|r.")
    Is("a fight, its id from the loot message: ours", late, "+Гаджет за номером")
    H.fire("CHAT_MSG_LOOT", "You receive loot: |cffffffff|Hitem:888::::::::20:::::|h[Plonk Blade of the Gizmo]|h|r.")
    Res(out, "feed: a link whose id is another name's gives no id", ns.Words.CardWait.IdOf(888, "Plonk Blade of the Gizmo") == nil, "")
    -- UALL Forever alone: a name not asked before, in a fight; asked once when it ends; then ours in the next fight
    local fight = Row("+Fight Gizmo")
    Is("a fight, a name not asked before: English", fight, "+Fight Gizmo", 226)
    local gone = Row("+Gone Gizmo") gone:SetText(COIN)        -- its row went to another line before the end
    asked = 0 M.wait(2)
    Res(out, "feed: nothing is asked again while the fight goes on", asked == 0, asked)
    H.combat = false M.wait(1.5)
    Is("after the fight: the line still there is ours", fight, "+Бойовий гаджет")
    H.combat = true
    local nextOne = Row("+2 Fight Gizmo")
    Is("the next fight: ours at once", nextOne, "+2 Бойовий гаджет")
    gone:SetText("+Gone Gizmo")
    Is("the next fight: ours for a line gone before the last one ended", gone, "+Бойовий гаджет")
    H.combat = false
    M.wait(0.2)
    A.Item, C_Item.GetItemNameByID, UIParent.GetRight = item, byName, nil
    feed:Hide()
end

-- The pinned GoldButton itself (flow_ofa_shapes.py gold_code), in the size 11 of its tool pages
local function Gold(parent, text, w, tall, icon) return H.ofaGold(parent, text, w, tall, icon and "" or nil, 11) end

-- Where its icon and words start: the first of the two hangs on the button's middle (its own place()); nil, no icon
local function At(b)
    if not (b.icon and b.icon:IsShown()) then return nil end
    local _, _, _, x = (b.iconRight and b._label or b.icon):GetPoint(1)
    return x
end

local function Buttons(out, ns)
    if not H.ofaGold then return Res(out, "button: the pinned GoldButton", nil, "SKIP: OneForAll is not installed") end
    local TOOLS, FAVOR, GO = "Plonks","Wobble favor", "Wobble go"
    local UK = { [TOOLS] = "Інструменти гізмо", [FAVOR] = "Прихильність гаджета", [GO] = "Йти" }
    for en, uk in pairs(UK) do ns.OFA[Key(en)] = uk end
    ns.Words.Forget()
    local win = CreateFrame("Frame", "OneForAllStepRoom", OneForAllFrame)
    win:SetSize(600, 300)
    local slim = CreateFrame("Frame", nil, win)
    slim:SetSize(155, 40)
    local thin = CreateFrame("Frame", nil, win)
    thin:SetSize(118, 40)
    local none, full = Gold(thin, FAVOR, 90, 24, true), Gold(thin, FAVOR, 118, 24, true)
    local back = Gold(win, TOOLS, 90, 24) back:SetArrow("prev")
    local nextB = Gold(win, TOOLS, 90, 24) nextB:SetArrow("next")
    local coin, plain = Gold(win, FAVOR, 100, 24, true), Gold(win, FAVOR, 90, 20)
    local roomy, tight = Gold(win, GO, 90, 24, true), Gold(slim, FAVOR, 90, 24, true)
    -- a material's row: its name ends 50 left of c2, where the English button starts (UI/CraftList.lua)
    local row = CreateFrame("Frame", nil, win)
    row:SetSize(500, 20)
    local ends = {}
    row.c2, row.craftBtn = {}, Gold(row, FAVOR, 90, 20)
    row.name = { GetNumPoints = function() return 1 end, GetPoint = function() return unpack(ends) end,
        SetPoint = function(_, ...) ends = { ... } end }
    row.name:SetPoint("RIGHT", row.c2, "LEFT", -50, 0)
    local all = { craft = row.craftBtn, back = back, next = nextB, coin = coin, plain = plain, roomy = roomy, tight = tight,
        snug = Gold(win, FAVOR, 130, 24, true) }                -- its words alone would fit, not with its icon
    local base, en = {}, {}
    for k, b in pairs(all) do base[k], en[k] = b:GetWidth(), b._label:GetText() end
    local function Look(b)
        local ice = (b.icon and b.icon:IsShown()) and b.icon:GetWidth() + (b.iconGap or 5) or 0
        local words = b._label:GetStringWidth()
        local at = At(b)
        return words + ice, not at or math.abs(at + (words + ice) / 2) < 0.01, b:GetWidth()
    end
    local function Ours(when)
        for k, b in pairs(all) do
            local need, placed, w = Look(b)
            Res(out, "button " .. k .. ", " .. when .. ": ours whole inside it, placed by its own width",
                b._label:GetText() == UK[en[k]] and CyrFont(b._label) and need <= w and placed,
                Plain(b._label:GetText() or "") .. ", " .. need .. " of " .. w .. (placed and "" or ", not placed"))
        end
    end
    local function Own(when)
        for k, b in pairs(all) do
            local _, placed, w = Look(b)
            Res(out, "button " .. k .. ", " .. when .. ": the English, its own width and place",
                b._label:GetText() == en[k] and w == base[k] and placed, w .. " of " .. base[k])
        end
    end
    ns.Screen.Sync() M.wait(0.3)
    Ours("shown")
    Res(out, "button: ours that fits leaves its width", roomy:GetWidth() == base.roomy, roomy:GetWidth())
    Res(out, "button: never past its parent", tight:GetWidth() <= 151, tight:GetWidth())
    Res(out, "button: no room for ours even at its parent's width: the English", none._label:GetText() == FAVOR
        and full._label:GetText() == FAVOR, Plain(none._label:GetText()) .. ", " .. Plain(full._label:GetText()))
    -- as wide as its parent, ours just inside it: OneForAll's own fit() would push it 14 past
    local brim, wide = CreateFrame("Frame", nil, win), math.ceil((Look(coin))) + 4
    brim:SetSize(wide, 40)
    local brimful = Gold(brim, FAVOR, wide, 24, true)
    ns.Screen.Sync() M.wait(0.3)
    Res(out, "button: as wide as its parent: ours, never wider", brimful:GetWidth() == wide
        and brimful._label:GetText() == UK[FAVOR], brimful:GetWidth() .. " of " .. wide .. ", " .. Plain(brimful._label:GetText()))
    local function Ends(when, rel) Res(out, "button craft, " .. when .. ": where the name beside it ends", ends[2] == rel, ends[4]) end
    Ends("shown", row.craftBtn)
    M.key(true) Own("held")
    Ends("held", row.c2)
    M.key(false) Ours("released")
    Ends("released", row.craftBtn)
    Uadd("off") Own("off")
    Uadd("on") ns.Screen.Sync() M.wait(0.1) Ours("on again")
    -- its rows: SetLabel, then the row's width again (UI/CraftList.lua)
    coin:SetLabel(FAVOR) coin:SetWidth(base.coin)
    Ours("its width set after its words")
    back:SetLabel("Wobbly gizmo of nobody")
    local _, placed = Look(back)
    Res(out, "button: words of its own again: placed", placed and back._label:GetText() == "Wobbly gizmo of nobody", "")
    win:Hide()
    for key in pairs(UK) do ns.OFA[Key(key)] = nil end
    ns.Words.Forget()
end

R.feed = function()
    local out = {}
    M.inject()
    local ns = H.ns.UADD_OneForAll
    Feed(out, ns)
    Buttons(out, ns)
    return out
end
