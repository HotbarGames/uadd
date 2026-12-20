-- Step 24 of flow_ofa.py, its flight bar's line below with no time under its clock (UADD_OneForAll/FlightRoom.lua),
-- called by flow_ofa_cards.lua with its "OneForAllFlightTimer" and its Zone route's stub table. The owner's shot of
-- 2026-12-20: the destination's zone alone stayed English, ours wider than the room its time column leaves and than
-- its English. The bar is built and painted as the pinned Flights.lua does (GPL-3.0-or-later): makeBar :127 (W 210,
-- PAD 7), :161-176 (its button 22 wide, the clock at size 14, bar.ntime under it, bar.dest and bar.next one line each);
-- paint :219-239 (the clock, the place, the line and its time, then both lines' width: the room its time column leaves).
local H = HARNESS
local M = H.ofa
local h = M.h
local Plain, CyrFont, Res, Uadd = h.Plain, h.CyrFont, h.Res, h.Uadd

function M.flightRoom(out, parent, ZONES)
    local ns = H.ns.UADD_OneForAll
    local W, PAD = 210, 7
    local b = CreateFrame("Frame", nil, parent)
    b:SetSize(W, 44)
    b.stop = CreateFrame("Button", nil, b)
    b.stop:SetSize(22, 20)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    do local font, _, flags = b.text:GetFont() if font then b.text:SetFont(font, 14, flags) end end
    b.ntime = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.dest = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.dest:SetWordWrap(false)
    b.next = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.next:SetWordWrap(false)
    local room = 0
    local function Paint(clock, line, ntime)
        b.text:SetText(clock)
        b.dest:SetText("Plonk Point")
        b.next:SetText(line or "") b.ntime:SetText(ntime or "")
        local tw = math.max(b.text:GetStringWidth() or 36, ntime and b.ntime:GetStringWidth() or 0)
        room = math.max(40, W - PAD - 26 - 6 - tw - 6 - 22 - PAD - 4)
        b.dest:SetWidth(room) b.next:SetWidth(room)
    end
    local ZONE, UK = "Eastern Gizmolands", "Східні Хиткі гізмоземлі"
    local FAR, FARUK = "Gizmo Wastes", "Дуже довгі східні хиткі гізмові пустки"
    ZONES[ZONE], ZONES[FAR] = UK, FARUK
    local NEXT = string.format("Next: %s", "|cffffffffPlonk Point|r")
    local function Wide() return room + b.text:GetStringWidth() end
    local function State() return Plain(b.next:GetText() or "") .. " @" .. tostring(b.next:GetWidth()) .. " (room "
        .. room .. ", up to its button " .. Wide() .. ")" end
    -- the case is the owner's: ours wider than the room its time column leaves, and than its English by over 5%
    Paint("~12:17", ZONE)
    local F = ns.Fit
    Res(out, "flight zone: the case is real (ours past its room and past its English)", not F.Room(b.next, ZONE, UK,
        room) and F.Room(b.next, ZONE, UK, Wide(), true), State())
    ns.Screen.Sync() M.wait(0.1)
    Paint("~12:16", ZONE)
    local function Ours(w) return b.next:GetText() == UK and CyrFont(b.next) and b.next:GetWidth() == w end
    Res(out, "flight zone: ours, up to its button (no time under its clock)", Ours(Wide()), State())
    Paint("~12:15", NEXT, "0:42")
    Res(out, "flight zone: a next stop with its time: its own room", b.next:GetText() ~= UK and b.next:GetWidth() == room,
        State())
    Paint("~12:14", ZONE) Paint("~12:13", ZONE)
    Res(out, "flight zone: ours again, up to its button", Ours(Wide()), State())
    -- a time under its clock beside the zone (not in its paint today, 6.16.1 to 6.18.0; a later one might): its own room
    b.ntime:SetText("0:30") b.next:SetWidth(room)
    Res(out, "flight zone: a time under its clock: its own room", b.next:GetWidth() == room, State())
    b.ntime:SetText("")
    M.key(true)
    Res(out, "flight zone held: the English in its own room at once", b.next:GetText() == ZONE
        and b.next:GetWidth() == b.dest:GetWidth(), State())
    Paint("~12:12", ZONE)
    Res(out, "flight zone held, a new second: its own room", b.next:GetText() == ZONE and b.next:GetWidth() == room,
        State())
    M.key(false)
    Res(out, "flight zone released: ours up to its button at once", Ours(Wide()), State())
    Uadd("off")
    Res(out, "flight zone off: the English in its own room", b.next:GetText() == ZONE
        and b.next:GetWidth() == b.dest:GetWidth(), State())
    Paint("~12:11", ZONE)
    Res(out, "flight zone off, a new second: its own room", b.next:GetText() == ZONE and b.next:GetWidth() == room,
        State())
    Uadd("on")
    ns.Screen.Sync() M.wait(0.1)
    Paint("~12:10", ZONE)
    Res(out, "flight zone on again: ours up to its button", Ours(Wide()), State())
    Paint("~12:09", FAR) Paint("~12:08", FAR)
    Res(out, "flight zone: ours wider than up to its button: English in its own room", b.next:GetText() == FAR
        and b.next:GetWidth() == room, State())
    b:Hide()
    -- its place at its first paint (lesson 5 again, 2026-12-20): paint sets bar.dest's text before its width, so its
    -- label has no width yet; ours (wider than its English, within the room set next) asked again after its SetWidth
    local DEST, DESTUK = "Gizmo Rest", "Відпочинок гізмо"
    ZONES[DEST] = DESTUK
    local d = CreateFrame("Frame", nil, parent)
    d:SetSize(W, 44)
    d.dest = d:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    d.dest:SetWordWrap(false)
    d.dest:SetText(DEST)
    ns.Screen.Sync() M.wait(0.1)
    local first = d.dest:GetText()
    d.dest:SetWidth(140)
    M.wait(0.1)
    Res(out, "flight place: painted before its width: English, then ours after its SetWidth", first == DEST
        and d.dest:GetText() == DESTUK and CyrFont(d.dest), Plain(first or "") .. " -> " .. Plain(d.dest:GetText() or ""))
    d:Hide()
end
