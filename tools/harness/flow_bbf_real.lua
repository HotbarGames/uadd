-- Helpers for the steps on the real BetterBlizzFrames (flow_bbf_real.py). HARNESS.bbfr = M; M.R[name]() is one step and
-- gives { {name, ok, detail}... }. Its texts are read from the addon at run time; none is written down here.
local H = HARNESS
local M, R = {}, {}
H.bbfr, M.R = M, R
local U, ns

function M.Res(out, name, ok, d) out[#out + 1] = { name, ok and true or false, d ~= nil and tostring(d) or "" } return out end
function M.Skip(out, name, why) out[#out + 1] = { name, "skip", why } return out end
function M.wait(s) for _ = 1, math.ceil(s / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    local typing = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
    if down and typing and typing.ClearFocus then typing:ClearFocus() end     -- the key does nothing while one types
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.6)
end
function M.uadd(cmd) SlashCmdList.UADD("bbf " .. cmd) M.wait(0.8) end
function M.Cyr(s) return type(s) == "string" and s:find("[\208-\210]") ~= nil end
local ART = { "|c%x%x%x%x%x%x%x%x", "|cn[^:]*:", "|r", "|A[^|]*|a", "|T[^|]*|t", "|H[^|]*|h", "|h", "|n" }
function M.Bare(s) for _, p in ipairs(ART) do s = s:gsub(p, " ") end return s end
function M.NoMark(s) local m = BBF.ICON_NAME return s:sub(1, #m) == m and s:sub(#m + 1) or s end   -- a print without its mark
function M.Flat(s) return (tostring(s):gsub("\n", "~")) end

-- The build: its two public calls, as its slash command makes them. An error is the step's result, never hidden.
function M.build()
    U, ns = UADD, H.ns.UADD_BetterBlizzFrames
    M.U, M.ns = U, ns
    if M.built then return M.built end
    local out = {}
    local ok, err = pcall(BBF.InitializeOptions)
    out[1] = ok and "" or tostring(err)
    BetterBlizzFramesDB.hasNotOpenedSettings = nil
    ok, err = pcall(BBF.LoadGUI)
    out[2] = ok and "" or tostring(err)
    M.wait(3)                                    -- its font and texture menus are filled a second later
    M.built = out
    return out
end

-- Every page and window of its: the module's roots, and each frame they open (bbfPopups), whatever is shown.
function M.each(fn, roots)
    local seen = {}
    local function Go(f, d, page)
        if d > 40 or type(f) ~= "table" or seen[f] then return end
        seen[f] = true
        for _, r in ipairs(U.Regions(f)) do
            if r.GetObjectType and r:GetObjectType() == "FontString" then fn(r, f, page) end
        end
        for _, k in ipairs(U.Children(f)) do Go(k, d + 1, page) end
    end
    for i, r in ipairs(roots or ns.Screen.Roots()) do Go(r, 0, (r.GetName and r:GetName()) or rawget(r, "name") or ("root " .. i)) end
end

-- A text's kind: nil (nothing to read), "uk", "en" or "mix".
function M.kind(t)
    if type(t) ~= "string" then return nil end
    local s = M.Bare(t)
    if M.Cyr(s) then return M.mix and M.mix(s) and "mix" or "uk" end
    return s:find("%a%l") and "en" or nil
end

function M.list(t, top)
    local out = {}
    for i = 1, math.min(#t, top or 6) do out[i] = M.Flat(t[i]):sub(1, 90) end
    return #t .. (#t > 0 and ": " .. table.concat(out, " ; ") or "")
end

-- A file of its that did not load hides its windows and words from every step here.
function M.Loads(out, Res)
    local broken = {}
    for _, e in ipairs(H.errors) do
        if type(e) == "table" and tostring(e.where):find("^load ") then broken[#broken + 1] = e.where .. ": " .. tostring(e.msg) end
    end
    Res(out, "each of its files loads", #broken == 0, M.list(broken, 20))
end
