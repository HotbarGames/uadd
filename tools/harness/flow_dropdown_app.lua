-- Part of the dropdown list checks (flow_dropdown.lua; flow.py loads this file right after it): an options
-- window of our own, served by UADD/AceFont.lua as Questie's older window is.
local H = HARNESS
local F = H.flow

-- Hidden FontStrings still in our font that show one of `words`: parts of released widgets that
-- AceGUI keeps in its pool for any addon (its pools are local, so they are found this way). The box guard's own
-- hidden width probes (UADD/BoxGuard.lua, under UADD.BoxProbes) keep the last text they measured: not pooled.
-- Returns how many, and their texts.
local function Pooled(D, words)
    local n, seen = 0, {}
    local probes = UADD.BoxProbes
    for _, w in ipairs(H.widgets()) do
        if w.GetObjectType and w:GetObjectType() == "FontString" and not w:IsVisible() and words[w:GetText() or ""]
            and D.IsCyr(w) and not (probes and w:GetParent() == probes) then
            n = n + 1
            seen[#seen + 1] = w:GetText()
        end
    end
    return n, table.concat(seen, ", ")
end

-- An options window of our own, served by UADD/AceFont.lua as OpenMap's is (UADD_OpenMap/Module.lua):
-- a Ukrainian header, toggle and select in one tab, a toggle in the other.
-- D: flow_dropdown.lua's helpers (IsCyr, Font, Show, FindOf, Open, Close, Count).
function F.dropdownApp(Check, D)
    local IsCyr, Font, Show = D.IsCyr, D.Font, D.Show
    local AF, ACD, on = UADD.AceFont, LibStub("AceConfigDialog-3.0"), true
    AF.Register("UADDTest", function() return on end)
    local function Get() return "a" end
    local function Set() end
    LibStub("AceConfigRegistry-3.0"):RegisterOptionsTable("UADDTest", { type = "group", childGroups = "tab",
        args = {
            g1 = { type = "group", name = "Перша", order = 1, args = {
                h = { type = "header", name = "Заголовок", order = 1 },
                t = { type = "toggle", name = "Їжак", order = 2, get = Get, set = Set },
                s = { type = "select", name = "Ґанок", order = 3, values = { a = "Єнот", b = "Кіт" }, get = Get, set = Set },
            } },
            g2 = { type = "group", name = "Друга", order = 2, args = {
                t = { type = "toggle", name = "Інше", get = Get, set = Set },
            } },
        } })
    ACD:Open("UADDTest")
    local d = D.FindOf("UADDTest")
    Check("own app: a select dropdown", d)
    if not d then return end
    Check("own app: the select's label and closed value in our font", IsCyr(d.label) and IsCyr(d.text),
        Show(Font(d.label)) .. " / " .. Show(Font(d.text)))
    D.Open(d)
    local cyr, latin = D.Count(d)
    Check("own app: the open select's items in our font", cyr == 2 and latin == 0, cyr .. " ours, " .. latin .. " not")
    D.Close(d)
    local n1 = AF.Count("UADDTest")
    local first = { ["Заголовок"] = 1, ["Їжак"] = 1, ["Ґанок"] = 1, ["Єнот"] = 1, ["Кіт"] = 1 }
    local all = { ["Перша"] = 1, ["Друга"] = 1, ["Інше"] = 1 }
    for k in pairs(first) do all[k] = 1 end
    ACD:SelectGroup("UADDTest", "g2")                -- drawn again on the next frame
    H.step()
    H.step()
    local p, left = Pooled(D, first)
    Check("own app: other tab: the first tab's widgets released in their own fonts", p == 0, p .. ": " .. left)
    Check("own app: other tab: its toggle in our font", n1 > 0 and AF.Count("UADDTest", "CheckBox") >= 1,
        n1 .. " before, " .. AF.Count("UADDTest", "CheckBox") .. " check boxes")
    ACD:Close("UADDTest")                            -- AceConfigDialog closes it on the next frame
    H.pump(5, function() return not ACD.OpenFrames["UADDTest"] end)
    p, left = Pooled(D, all)
    Check("own app: closed: nothing in our font, nothing pooled in it", AF.Count("UADDTest") == 0 and p == 0,
        AF.Count("UADDTest") .. " counted; " .. p .. " hidden: " .. left)
    on = false
end
