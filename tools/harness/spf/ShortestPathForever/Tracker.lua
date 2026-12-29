-- Harness stand-in for Shortest Path Forever's section of the shared Forever tracker (not the addon): UI/Tracker.lua on
-- ForeverCore's TrackerSection and TrackerHost, drawn the way they draw it. No words here: the flow gives every text.
--   section   a frame with SPF's fixed name under UIParent, made when its files load (ns.Init), with Header.Text and a
--             ContentsFrame; SetHeader sets the header's text
--   pool      ONE pool of blocks for every section of the column, as ForeverCore's pools are: a block another section
--             let go is lent to SPF's (no new frame: only SetParent), and SPF's to another's
--   blocks    a nameless frame under the ContentsFrame with HeaderText; its lines (nameless frames under it) with Text
--   passes    LayoutContents (a method on the frame, called as self:LayoutContents(): every block given back, then taken
--             again and every text set) when the rows' shape changed; else UpdateText (a text set again only when its
--             GetText() differs from the row's text, TrackerSection.UpdateText)
-- S.Track(header, entries) / S.OtherTrack(entries): one refresh of SPF's section / of another addon's section ("Forever
-- Other Section", a made-up one); entries: { { title = ..., rows = { { text = ... }, ... } }, ... }.
local S = ShortestPathForeverStandIn
local pool = {}

local function Text(f, template) return f:CreateFontString(nil, "OVERLAY", template) end

local function NewBlock(sec)
    local b = CreateFrame("Frame", nil, sec.ContentsFrame)
    b:SetSize(240, 20)
    b.HeaderText = Text(b, "GameFontNormal")
    b.lines = {}
    return b
end

local function Take(sec)
    local b = table.remove(pool)
    if b then b:SetParent(sec.ContentsFrame) else b = NewBlock(sec) end
    b:Show()
    return b
end

local function GiveBack(sec)
    for i = #sec.used, 1, -1 do
        local b = sec.used[i]
        b:Hide()
        for _, l in ipairs(b.lines) do l:Hide() end
        pool[#pool + 1] = b
        sec.used[i] = nil
    end
end

local function Line(b, i)
    local l = b.lines[i]
    if not l then
        l = CreateFrame("Frame", nil, b)
        l:SetSize(240, 14)
        l.Text = Text(l, "GameFontHighlightSmall")
        b.lines[i] = l
    end
    l:Show()
    return l
end

local function Shape(entries)
    local out = {}
    for _, e in ipairs(entries) do out[#out + 1] = #e.rows end
    return table.concat(out, ",")
end

local function NewSection(name)
    local f = CreateFrame("Frame", name, UIParent)
    f:SetSize(260, 300)
    f.Header = CreateFrame("Frame", nil, f)
    f.Header.Text = Text(f.Header, "GameFontNormal")
    f.ContentsFrame = CreateFrame("Frame", nil, f)
    f.used, f.blocks, f.shape = {}, {}, nil
    function f:SetHeader(t) self.Header.Text:SetText(t) end
    function f:LayoutContents()
        GiveBack(self)
        for i, e in ipairs(self.blocks) do
            local b = Take(self)
            self.used[i] = b
            b.HeaderText:SetText(e.title)
            for j, r in ipairs(e.rows) do Line(b, j).Text:SetText(r.text) end
        end
    end
    function f:UpdateText()
        for i, e in ipairs(self.blocks) do
            local b = self.used[i]
            if b then
                if b.HeaderText:GetText() ~= e.title then b.HeaderText:SetText(e.title) end
                for j, r in ipairs(e.rows) do
                    local l = b.lines[j]
                    if l and l.Text:GetText() ~= r.text then l.Text:SetText(r.text) end
                end
            end
        end
    end
    return f
end

local function Refresh(sec, entries)
    sec.blocks = entries
    local shape = Shape(entries)
    if shape ~= sec.shape then
        sec.shape = shape
        sec:LayoutContents()
    else
        sec:UpdateText()
    end
end

-- Called at the end of the load (Late.lua), or later when the addon starts late.
function S.MakeTracker() S.tracker = S.tracker or NewSection("ShortestPathForeverObjectiveTracker") end
S.other = NewSection("ForeverOtherSectionStandIn")

function S.Track(header, entries)
    local sec = S.tracker
    if header ~= sec.headerText then
        sec.headerText = header
        sec:SetHeader(header)
    end
    Refresh(sec, entries or {})
end
function S.OtherTrack(entries) Refresh(S.other, entries or {}) end
-- A relayout of the same rows (the column laid out again: another section changed).
function S.Relayout() S.tracker:LayoutContents() end
function S.Pool() return #pool end
