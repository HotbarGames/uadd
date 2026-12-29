-- What PriceHead's window (0.32.0) needs of the game, for flow_ph.py: run right after ph/game.lua, before the game
-- starts. The real window, its pages and its kit run on it. Every item, name and sum here is made up.
--   1. frame sizes from their anchors (a page fills its window, a table takes the room left), as the client has them;
--   2. the bags with their links, the bank, the game's loot lines and the filters of the chat;
--   HARNESS.phg: fill() puts trades, transfers and the gold of three weeks in PriceHeadDB, looted(text) a loot message
--   through every filter (what a chat window would draw), bank(open).
local H = HARNESS
local G = H.phg
local Widget = H.Widget

-- ── sizes ───────────────────────────────────────────────────────────────────────────────────

UIParent:SetSize(1920, 1080)
local Rect
local function Side(name, l, b, r, t)
    local x = name:find("LEFT", 1, true) and l or name:find("RIGHT", 1, true) and r or (l + r) / 2
    local y = name:find("BOTTOM", 1, true) and b or name:find("TOP", 1, true) and t or (b + t) / 2
    return x, y
end
local function Read(self, p)                         -- one SetPoint call: its point, whose, that one's point, x, y
    local point, rel, relPoint, x, y = p[1], p[2], p[3], p[4], p[5]
    if type(rel) == "number" then return point, self.__parent, point, rel, relPoint or 0 end
    if type(relPoint) == "number" then return point, rel or self.__parent, point, relPoint, x or 0 end
    if type(rel) == "string" then rel = rawget(_G, rel) end
    return point, rel or self.__parent, relPoint or point, x or 0, y or 0
end
local function Own(self)
    local w, h = self.__w or 0, self.__h or 0
    if self.__type == "FontString" then
        if w <= 0 then w = self:GetStringWidth() or 0 end
        if h <= 0 then h = self:GetStringHeight() or 0 end
    end
    return w, h
end
function Rect(self, deep)
    local w, h = Own(self)
    if self == UIParent then return 0, 0, w, h end
    deep = deep or 0
    local l, r, b, t, cx, cy
    if deep < 40 then
        for _, p in ipairs(self.__points) do
            local point, rel, relPoint, x, y = Read(self, p)
            if type(rel) == "table" and rel ~= self then
                local rl, rb, rr, rt = Rect(rel, deep + 1)
                local ax, ay = Side(relPoint, rl, rb, rr, rt)
                ax, ay = ax + x, ay + y
                if point:find("LEFT", 1, true) then l = ax elseif point:find("RIGHT", 1, true) then r = ax else cx = ax end
                if point:find("TOP", 1, true) then t = ay elseif point:find("BOTTOM", 1, true) then b = ay else cy = ay end
            end
        end
    end
    if l and r then w = r - l elseif l then r = l + w elseif r then l = r - w else l = (cx or 0) - w / 2 r = l + w end
    if b and t then h = t - b elseif b then t = b + h elseif t then b = t - h else b = (cy or 0) - h / 2 t = b + h end
    return l, b, r, t
end
G.Rect = Rect

function Widget:SetPoint(point, ...)                 -- the same point set again takes the place of the old one
    for i, p in ipairs(self.__points) do
        if p[1] == point then self.__points[i] = { point, ... } return end
    end
    self.__points[#self.__points + 1] = { point, ... }
end
function Widget:SetAllPoints(rel)
    rel = type(rel) == "table" and rel or self.__parent
    self.__points = { { "TOPLEFT", rel, "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", rel, "BOTTOMRIGHT", 0, 0 } }
end
local function Placed(self) return #self.__points > 0 and self.__parent ~= nil end
function Widget:GetWidth()
    if not Placed(self) then return self.__w end
    local l, _, r = Rect(self)
    return r - l
end
function Widget:GetHeight()
    if not Placed(self) then return self.__h end
    local _, b, _, t = Rect(self)
    return t - b
end
function Widget:GetSize() return self:GetWidth(), self:GetHeight() end
function Widget:GetLeft() return (Rect(self)) end
function Widget:GetBottom() return (select(2, Rect(self))) end
function Widget:GetRight() return (select(3, Rect(self))) end
function Widget:GetTop() return (select(4, Rect(self))) end
function Widget:GetCenter()
    local l, b, r, t = Rect(self)
    return (l + r) / 2, (b + t) / 2
end
function Widget:SetScale(s) rawset(self, "__own", s) end
function Widget:GetScale() return rawget(self, "__own") or 1 end
function Widget:GetStringHeight()
    local size = self.__font and self.__font[2] or 12
    local room = self.__wrap ~= false and (self.__w or 0) or 0
    local lines = room > 0 and math.max(1, math.ceil(self:GetStringWidth() / room)) or 1
    return size * 1.2 * lines
end
for _, name in ipairs({ "SetTextureSliceMargins", "ClearTextureSlice", "SetTextureSliceMode", "SetNumeric",
    "SetMaxLetters", "SetAutoFocus", "RegisterForDrag", "SetClampedToScreen", "SetMovable" }) do
    if rawget(Widget, name) == nil then Widget[name] = function() end end
end
local child = Widget.SetScrollChild
function Widget:SetScrollChild(c)                    -- the client keeps it at the top left of the scroll frame
    child(self, c)
    if type(c) == "table" then c.__points = { { "TOPLEFT", self, "TOPLEFT", 0, 0 } } end
end
local top = {}
function Widget:SetVerticalScroll(v) top[self] = v end
function Widget:GetVerticalScroll() return top[self] or 0 end

-- ── the bags, the bank, the loot lines ──────────────────────────────────────────────────────

local function Stack(id, count, bound)
    local i = G.ITEMS[id]
    return { itemID = id, stackCount = count, hyperlink = G.link(id), quality = i[2], iconFileID = 134400,
        isBound = bound or false, hasNoValue = i[3] == 0 }
end
G.BAGS = { Stack(1001, 10), Stack(1002, 20), Stack(3001, 1), Stack(1003, 3, true), Stack(3002, 1), Stack(4003, 5) }
G.BANK = { Stack(1001, 40), Stack(4001, 7) }
local open = false
local function At(bag, slot)
    if bag == 0 then return G.BAGS[slot] end
    return bag == -1 and open and G.BANK[slot] or nil
end
C_Container.GetContainerNumSlots = function(bag) return bag == 0 and 16 or bag == -1 and open and 24 or 0 end
C_Container.GetContainerItemInfo = At
C_Container.GetContainerItemLink = function(bag, slot) local i = At(bag, slot) return i and i.hyperlink or nil end
C_Item.RequestLoadItemDataByID = C_Item.RequestLoadItemDataByID or function() end
function G.bank(on)
    open = on
    H.fire(on and "BANKFRAME_OPENED" or "BANKFRAME_CLOSED")
end

-- As UALL Forever and ClassicUA have them; the addon reads them once, at login. The third stays the game's English.
LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE = "Ваша здобич: %s.", "Ваша здобич: %sx%d."
LOOT_ITEM_PUSHED_SELF = "You receive item: %s."
local filters = {}
function ChatFrame_AddMessageEventFilter(event, fn)
    if event == "CHAT_MSG_LOOT" then filters[#filters + 1] = fn end
end
function ChatFrame_RemoveMessageEventFilter(event, fn)
    for i = #filters, 1, -1 do if event == "CHAT_MSG_LOOT" and filters[i] == fn then table.remove(filters, i) end end
end
if type(rawget(_G, "ChatFrameUtil")) == "table" then
    ChatFrameUtil.AddMessageEventFilter = ChatFrame_AddMessageEventFilter
    ChatFrameUtil.RemoveMessageEventFilter = ChatFrame_RemoveMessageEventFilter
end
function G.looted(text)
    for _, fn in ipairs({ unpack(filters) }) do
        local drop, new = fn(ChatFrame1, "CHAT_MSG_LOOT", text, "", "", "", "Tester")
        if drop then return nil end
        text = new or text
    end
    return text
end
function G.filters() return #filters end

-- ── what the player did ─────────────────────────────────────────────────────────────────────

local DAY = 86400
GetMoney = function() return G.money or 1234567 end
function G.fill()
    local db, now = PriceHeadDB, G.now()
    local me = "Tester Harness"
    local function add(ago, kind, id, name, qty, x, y, z)
        db.log[#db.log + 1] = table.concat({ now - ago, kind, id, name, qty, x, y, z, me }, "|")
    end
    db.chars["Zed Bloggs"] = db.chars["Zed Bloggs"] or {}
    local who = db.chars[me]
    who.prof = { [333] = 75 }
    who.gold, who.goldFrom = {}, { 900000, now - 20 * DAY }
    for d = 20, 1, -1 do
        local at = date("*t", now - d * DAY)
        who.gold[at.year * 10000 + at.month * 100 + at.day] = { 900000 + (20 - d) * 11000, now - d * DAY }
    end
    add(40 * DAY, "vs", 1003, "Plonk Junk", 2, 1000, 0, 0)
    add(12 * DAY, "as", 1001, "Plonk Ore", 10, 200000, 10000, 100)
    add(6 * DAY, "tr", 0, "", 1, 9000, 0, 0)
    add(5 * DAY, "tx", 0, "", 1, 1200, 0, 0)
    add(4 * DAY, "rp", 0, "", 1, 30000, 0, 0)
    add(3 * DAY, "tp", 0, "", 1, 5000, 0, 0)
    add(2 * DAY, "ab", 1002, "Plonk Cloth", 20, 4000, 0, 0)
    add(DAY, "po", 0, "", 1, 900, 0, 0)
    add(DAY, "mv", 0, "Zed Bloggs", 1, 0, 50000, 30)
    add(5 * 3600, "mv", 0, "warband", 1, 70000, 0, 0)
    add(4 * 3600, "vs", 3001, "Plonk Widget", 1, 2500, 0, 0)
    add(1200, "as", 1001, "Plonk Ore", 5, 90000, 4500, 100)
    H.fire("PLAYER_MONEY")
end
