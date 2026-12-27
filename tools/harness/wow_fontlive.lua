-- Font objects are live (docs/LESSONS18.md lesson 114). In the client a text follows its font object: a SetFont on the
-- object (or its SetFontObject / CopyFontObject) changes every text on it at once, with no call on the text, so no hook
-- of a text sees it. A text with a file set by hand keeps that file (lesson 44). GetFonts() lists the names of every
-- font object, the game's and each addon's (UADD's too). Loaded last: the box check (boxes.lua) looks at each text again.
local H = HARNESS
local W = H.Widget

function GetFonts()
    local out = {}
    for _, w in ipairs(H.widgets()) do
        local name = rawget(w, "__type") == "Font" and rawget(w, "__name")
        if type(name) == "string" and rawget(_G, name) == w then out[#out + 1] = name end
    end
    return out
end

local function Key(o)
    local f = rawget(o, "__font")
    return type(f) == "table" and tostring(f[1]) .. "|" .. tostring(f[2]) .. "|" .. tostring(f[3]) or ""
end

local function Pass(o)
    local f = rawget(o, "__font")
    for _, w in ipairs(H.widgets()) do
        if rawget(w, "__fontObject") == o and rawget(w, "__type") ~= "Font" and not rawget(w, "__hand") then
            rawset(w, "__font", { f[1], f[2], f[3] })
            H.boxMark(w)
        end
    end
end

for _, m in ipairs({ "SetFont", "SetFontObject" }) do      -- CopyFontObject runs SetFontObject (wow_widgets.lua)
    local was = W[m]
    W[m] = function(self, ...)
        if type(self) ~= "table" or rawget(self, "__type") ~= "Font" then return was(self, ...) end
        local before, r = Key(self), { was(self, ...) }
        if Key(self) ~= before then Pass(self) end
        return unpack(r)
    end
end
