-- A SimpleHTML text type's font (lessons 18, 44). A SimpleHTML frame has no FontString for U.CyrOnOwn: its fonts go
-- per text type ("p", "h1", ...), SetFont(kind, path, size, flags), SetFontObject(kind, object), GetFont(kind).
-- U.HtmlCyrOn puts our Cyrillic file on `kind` at its own size and flags, read back (lesson 2), and returns the record
-- U.HtmlFontBack needs; nil: it did not take, its own font is back. The record keeps the type's font object
-- (GetFontObject(kind), else `object`: the one the addon gives it), so the object goes back first (its family again,
-- lesson 18); its file by path only when no object took. The caller puts its English back first (the font follows the
-- text, lesson 45). Never a menu region (U.Locked).

local U = UADD

function U.HtmlCyrOn(h, kind, object)
    if type(h) ~= "table" or type(kind) ~= "string" or U.Locked(h) then return nil end
    if type(h.SetFont) ~= "function" or type(h.GetFont) ~= "function" then return nil end
    local path = U.CyrFontPath()
    if not path then return nil end
    local ok, p, size, flags = pcall(h.GetFont, h, kind)
    if not ok then return nil end
    local okO, o = false, nil
    if type(h.GetFontObject) == "function" then okO, o = pcall(h.GetFontObject, h, kind) end
    if not okO or type(o) ~= "table" then o = object end
    if type(o) ~= "table" or U.OurObject(o) then o = nil end
    local was = { kind = kind, object = o, path = p, size = tonumber(size), flags = flags }
    local okS = pcall(h.SetFont, h, kind, path, tonumber(size) or 12, flags or "")
    local okG, now = pcall(h.GetFont, h, kind)
    if okS and okG and U.IsCyrFont(now) then return was end
    U.HtmlFontBack(h, was)
    return nil
end

function U.HtmlFontBack(h, was)
    if type(h) ~= "table" or type(was) ~= "table" or type(was.kind) ~= "string" or U.Locked(h) then return end
    if was.object and type(h.SetFontObject) == "function" and pcall(h.SetFontObject, h, was.kind, was.object) then
        local ok, now = pcall(h.GetFont, h, was.kind)
        if ok and (not U.IsCyrFont(now) or U.IsCyrFont(was.path)) then return end   -- the object took
    end
    if type(was.path) == "string" and was.size then pcall(h.SetFont, h, was.kind, was.path, was.size, was.flags or "") end
end
