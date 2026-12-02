-- Steps 14 and 16 of flow_spf.py: the names of the settings sub-pages in the game's settings tree (Pages.lua, lesson
-- 30); a services row whose NPC name is Cyrillic already (Screen.lua's detail hook, Words.lua 5b).
-- Runs after flow_spf.lua and flow_spf2.lua, which lend their helpers (HARNESS.spf.h). The four pages' English names
-- are read from the installed addon by flow_spf.py (M.names.pages); the stand-in builds the tree the way the game links
-- it (the parent's GetSubcategories, the child's GetParentCategory, SetName), as flow_fqp_pages.lua does.
local H = HARNESS
local M, R = H.spf, H.spf.R
local h = M.h
local Res, Whole, Uadd = h.Res, h.Whole, h.Uadd     -- h.S, h.T, h.ns: filled by inject() before the steps run

local function Link(parent, name)
    local c = { name = name, ID = {}, parentCategory = parent, subcategories = {} }
    c.GetName = function(s) return s.name end
    c.GetParentCategory = function(s) return s.parentCategory end
    c.SetName = function(s, n) s.name = n end
    c.GetSubcategories = function(s) return s.subcategories end
    return c
end

-- The tree: SPF's main (the stand-in's own settings category) with 4 pages, another addon's main with a page of the
-- same English name as the first, and one page of that other main linked in SPF's list by mistake (its parent says no).
local tree
local function Tree()
    if tree then return tree end
    h.S.BuildSettings()
    local main = h.S.category
    main.GetParentCategory = nil
    main.GetSubcategories = function(s) return s.subcategories end
    main.subcategories = {}
    local other = Link(nil, "Harness Other Addon")
    other.ID = "Harness Other Addon"
    local ours = {}
    for i, en in ipairs(M.names.pages) do
        ours[i] = Link(main, en)
        main.subcategories[i] = ours[i]
    end
    local same = Link(other, M.names.pages[1])          -- the game's own page of the same name, under another main
    other.subcategories[1] = same
    local stray = Link(other, M.names.pages[2])         -- linked in SPF's list, but its parent is another's
    other.subcategories[2] = stray
    main.subcategories[#main.subcategories + 1] = stray
    -- the game's category lookup finds a main by its id
    local get = Settings.GetCategory
    Settings.GetCategory = function(id) if id == "Harness Other Addon" then return other end return get(id) end
    tree = { main = main, other = other, ours = ours, same = same, stray = stray }
    return tree
end

local function Names(list)
    local out = {}
    for i, c in ipairs(list) do out[i] = c:GetName() end
    return out
end

R[14] = function()
    local out = {}
    if not M.names then return Res(out, "settings sub-pages (needs the installed addon's texts)", nil, "SKIP: texts not read") end
    local ns = h.ns
    local t = Tree()
    local en, uk = M.names.pages, {}
    for i, e in ipairs(en) do uk[i] = ns.Words.Translate(e) end
    local function Is(want, list) for i, c in ipairs(list or t.ours) do if c:GetName() ~= want[i] then return false end end return true end
    local function Show() return table.concat(Names(t.ours), " | ") end
    local function Untouched()
        return t.same:GetName() == en[1] and t.stray:GetName() == en[2] and t.main:GetName() == "Shortest Path Forever"
            and t.other:GetName() == "Harness Other Addon"
    end
    local function Open() SettingsPanel:Hide() SettingsPanel:Show() M.wait(0.1) end

    Uadd("off") Uadd("on")
    Res(out, "settings pages: ours on install, each page found through its main's links", Is(uk) and Whole(uk[1]) and Whole(uk[4]), Show())
    Res(out, "settings pages: the page of the same name under another main is never touched", Untouched(),
        t.same:GetName() .. " | " .. t.stray:GetName())
    M.key(true)
    local held, heldOk = Show(), Is(en)
    M.key(false)
    Res(out, "settings pages: English while the hold key is held", heldOk, held)
    Res(out, "settings pages: ours again on release", Is(uk), Show())
    Res(out, "settings pages: the other main's pages stay as they were through hold and release", Untouched(), "")

    -- a name someone else changed in between is left alone, in every state
    t.ours[4]:SetName("Zork Mod")
    M.key(true) M.key(false) Uadd("off") Uadd("on") Open()
    Res(out, "settings pages: a name another addon changed is left alone", t.ours[4]:GetName() == "Zork Mod" and
        t.ours[1]:GetName() == uk[1], Show())
    t.ours[4]:SetName(uk[4] or en[4])

    -- a fight: nothing changes in it; the next window show after it renames
    local fight = InCombatLockdown
    InCombatLockdown = function() return true end
    M.key(true)
    local inFight = Show()
    Open()
    local inFightOpen, stillOurs = Show(), Is(uk)
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.1)
    Open()
    local after, english = Show(), Is(en)
    M.key(false)
    Res(out, "settings pages: nothing changes in a fight (hold key, window show)", stillOurs, inFight .. " || " .. inFightOpen)
    Res(out, "settings pages: after the fight the window's show renames (English, the key is held)", english, after)
    Res(out, "settings pages: ours on release after the fight", Is(uk), Show())

    Uadd("off")
    local off = Is(en)
    Res(out, "settings pages: English when off", off and Untouched(), Show())
    Uadd("on")
    Res(out, "settings pages: ours again on", Is(uk), Show())
    return out
end

-- Step 16 (run before 15, which turns the module off): a services row whose NPC name came in Ukrainian already
-- (UADD_Questie writes them into the Questie database the addon reads) and its title English: the walker leaves any
-- Cyrillic line alone, so Screen.lua's own detail hook makes it whole: name — our title, else the line as drawn.
R[16] = function()
    local out, S, T, UK, NPC = {}, h.S, h.T, h.UK, h.NPC_UK
    local CyrFont, Boxes = h.CyrFont, h.Boxes
    local b0 = Boxes()
    local drawn, unknown = T.join:format(NPC, T.title), T.join:format(NPC, T.unknownTitle)
    local want = NPC .. " \226\128\148 " .. UK.title
    local row, other = S.NamedRow(NPC, T.title, 5), S.NamedRow(NPC, T.unknownTitle, 6)
    M.wait(0.2)
    local function Shown(r) return r.Detail:GetText() end
    local function Real(r) return UADD.Glue.Real(r.Detail, r.Detail:GetText()) end
    Res(out, "Cyrillic name, title of ours: name, then our title, whole Ukrainian in a Cyrillic font",
        Shown(row) == want and Whole(Shown(row)) and CyrFont(row.Detail), Shown(row))
    Res(out, "Cyrillic name, a title nobody has: the line as the addon drew it", Real(other) == unknown, Shown(other))
    S.Paint(row, NPC, T.title) M.wait(0.1)
    Res(out, "Cyrillic name: ours again after the addon paints the row again", Shown(row) == want, Shown(row))
    M.key(true)
    local held = Real(row)
    M.key(false)
    Res(out, "Cyrillic name: the addon's line while the hold key is held", held == drawn, held)
    Res(out, "Cyrillic name: ours again on release", Shown(row) == want, Shown(row))
    Uadd("off")
    local off, font = Real(row), CyrFont(row.Detail)
    S.Paint(row, NPC, T.title) M.wait(0.1)
    local repaint = Real(row)
    Uadd("on")
    Res(out, "Cyrillic name: off gives the addon's line back, also after a repaint", off == drawn and repaint == drawn,
        off .. " | " .. repaint)
    Res(out, "Cyrillic name: off gives the addon's own font back (its game family draws the name: lesson 70)", not font, "")
    Res(out, "Cyrillic name: ours again on", Shown(row) == want, Shown(row))
    Res(out, "Cyrillic name: no box", Boxes() == b0, Boxes() - b0)
    return out
end
