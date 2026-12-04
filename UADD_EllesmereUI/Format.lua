-- UADD - EllesmereUI: its templates filled in our own code. The game's string.format knows positional slots (%2$s);
-- the checks' Lua does not, so we fill one slot at a time and the game and the checks give the same line.
-- No English of EllesmereUI is stored here.

local _, ns = ...
local find, sub, type, pcall, tonumber = string.find, string.sub, type, pcall, tonumber

local F = {}
ns.Format = F

local SPEC = "[-+#0 ]*%d*%.?%d*[sdifgxXcq]"

-- How many values a template takes (positional slots: the highest number), and whether it has positional ones.
function F.Slots(s)
    local plain = s:gsub("%%%%", "")
    local n, pos, top = 0, false, 0
    for num, dollar in plain:gmatch("%%(%d*)(%$?)" .. SPEC) do
        n = n + 1
        if dollar == "$" and num ~= "" then
            pos = true
            top = math.max(top, tonumber(num))
        end
    end
    return pos and top or n, pos
end

-- Template t filled with args[1..n] as string.format does (%s, %.1f, %2$s, %%). nil when a slot or value does not fit.
function F.Fill(t, args, n)
    local out, pos, auto = {}, 1, 0
    while true do
        local a = find(t, "%", pos, true)
        if not a then out[#out + 1] = sub(t, pos) break end
        out[#out + 1] = sub(t, pos, a - 1)
        if sub(t, a + 1, a + 1) == "%" then
            out[#out + 1] = "%"
            pos = a + 2
        else
            local _, e, num, dollar, spec = find(t, "^(%d*)(%$?)(" .. SPEC .. ")", a + 1)
            if not e then return nil end
            local i
            if dollar == "$" and num ~= "" then
                i = tonumber(num)
            else
                spec, auto = num .. dollar .. spec, auto + 1
                i = auto
            end
            if i < 1 or i > n then return nil end
            local ok, s = pcall(string.format, "%" .. spec, args[i])
            if not ok or type(s) ~= "string" then return nil end
            out[#out + 1] = s
            pos = e + 1
        end
    end
    return table.concat(out)
end
