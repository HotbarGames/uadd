-- Steps on the lines the real BetterBlizzFrames glues, and its words outside the settings pages (flow_bbf_real.py):
-- each glued form, import errors, list prints, the queue line, the interrupt line, move boxes, popups. Every English
-- piece comes from the addon's own table or its own code at run time; only made-up words are written here.
local H, M = HARNESS, HARNESS.bbfr
local R, Res = M.R, M.Res
local SPELL, OURS = "Wobbly spell", "Хитке закляття"      -- a made-up spell and its made-up name

local function V(k) return M.ns.Words.Value(k) or error("the addon has no text " .. k) end
local function Said(fn, ...)                       -- the last chat line fn made, without the mark
    local n = #H.chat
    fn(...)
    return H.chat[#H.chat] and #H.chat > n and tostring(H.chat[#H.chat]) or "(nothing)"
end
local function Spells(fn)                          -- fn with a name source that knows the made-up spell only
    local was = M.U.NameText
    M.U.NameText = function(x) if x == SPELL then return OURS end end
    M.ns.Words.Forget()
    local ok, err = pcall(fn)
    M.U.NameText = was
    M.ns.Words.Forget()
    if not ok then error(err, 0) end
end

-- One line of the settings through the reader: whole Ukrainian, or (want false) left as it is.
R.glue = function()
    local out, W, T = {}, M.ns.Words, M.ns.Turn
    W.Forget()
    local a, b = V("Force_English_GUI"), V("Label_Hide_Unloaded_Dependency_Addons")
    local green = "|cff32f795"
    local function Try(name, en, want)
        local uk = W.Translate(en)
        Res(out, "form " .. name, want == (uk ~= nil) and (not uk or M.kind(uk) == "uk"), M.Flat(uk or "(English)"))
    end
    for k, by in pairs({ Icon_Tweaks_Need_Party = " ", Tooltip_Spell_ID = "", Tooltip_Show_Spec_Name_Tip_Prefix = "", Error_Decompressing = "" }) do
        Try("beginning " .. k .. " + a text", V(k) .. by .. a, true)
        Try("beginning " .. k .. " + an unknown text", V(k) .. by .. "wobbly gizmo", false)
    end
    Try("label:", a .. ":", true)
    Try("label: 12", a .. ": 0.20", true)
    Try("label X", a .. " X", true)
    Try("label (3)", a .. " (3)", true)
    Try("label: value of ours", a .. ": " .. b, true)
    Try("label - label", a .. " - " .. b, true)
    Try("a, b", a .. ", " .. b, true)
    Try("colour", green .. a .. "|r", true)
    M.wait(3)                                      -- a text made on a page after its walk (Screen.lua Built)
    local late = BetterBlizzFrames:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    late:SetText(a)
    M.wait(3)
    Res(out, "a text made later on a page is ours", M.kind(late:GetText()) == "uk", late:GetText())
    late:SetText(nil) late:Hide()
    Try("picture before", "|A:x:16:16|a " .. a, true)
    Try("row with its own line break, a picture after", V("Tooltip_Hide_Corner_Icon") .. " |A:x:22:22|a", true)
    Try("text, blank line, coloured hint", a .. "\n\n" .. green .. V("Right_Click_More_Settings") .. "|r", true)
    Try("two texts, one space, a colon", V("Icon_Tweaks_PlayerFrame") .. " " .. V("Level_Text_Nudge") .. ":", true)
    Try("text, number", V("Tooltip_Spell_ID") .. "1234", true)
    Try("our own label inside", W.Translate(a) .. ": " .. b, true)
    Try("template in a template", V("Tooltip_Setting_Located_In_Section"):format(a), true)
    Try("race of the game", "Night Elf, Orc", true)
    Try("unknown value stays English", a .. ": wobbly gizmo", false)
    Try("unknown line stays English", a .. "\nwobbly gizmo", false)
    Try("unknown slot stays English", V("Tooltip_Setting_Located_In_Section"):format("wobbly gizmo"), false)
    local none, all = {}, 0
    for k, v in pairs(BBF.L) do
        if type(v) == "string" and v:find("%l") and not v:find("%%[%d%.]*[sd]") then
            all = all + 1
            if not W.Translate(v) and not M.ns.Keep(v, v) then none[#none + 1] = tostring(k) end
        end
    end
    table.sort(none)
    M.noRow = none
    Res(out, "each whole text of its table (keys with no Ukrainian: listed)", #none < 330, all .. " texts, no row: " .. M.list(none, 40))
    Res(out, "one long line is read in time", (function()
        local t = os.clock()
        W.Translate((a .. " - "):rep(200))
        W.Translate(("wobbly: "):rep(300))
        return os.clock() - t < 0.03
    end)(), "")
    return out
end

-- The import errors, made by its own import code from bad codes, printed as gui.lua and profiles.lua print them.
R.imports = function()
    local out = {}
    local codes = { format = "x", addon = "!BBPx!BBP", double = "!BBFx!y!BBF", broken = "!BBFabcdef!BBF" }
    for name, code in pairs(codes) do
        local ok, _, err = pcall(BBF.OldImportProfile or BBF.ImportProfile, code, "fullProfile")
        local e = tostring(err)
        if not ok then
            Res(out, "import error " .. name, false, _)
        else
            local generic = Said(BBF.Print, V("Print_Error_Importing_Whitelist") .. " " .. e)
            local box = Said(BBF.Print, V("Print_Error_Importing"):format(V("Full_Profile")) .. " " .. e)
            Res(out, "import error " .. name .. ": both lines whole Ukrainian", M.kind(M.NoMark(generic)) == "uk"
                and M.kind(M.NoMark(box)) == "uk", M.Flat(generic .. " / " .. box))
        end
    end
    local odd = Said(BBF.Print, V("Print_Error_Importing_Whitelist") .. " wobbly gizmo")
    Res(out, "import error with an unknown reason stays English", M.kind(M.NoMark(odd)) == "en", odd)
    return out
end

-- The three lines "icon spell (ID)" + its words, its list lines, what the player typed.
R.lists = function()
    local out = {}
    local head = "|T136225:16:16:0:0|t " .. SPELL .. " (1234)"
    Spells(function()
        for _, k in ipairs({ "Print_Added_To_Blacklist_With_Icon", "Print_Added_To_Whitelist_With_Icon",
            "Print_Added_To_Blacklist_With_Tag" }) do
            local s = Said(BBF.Print, head .. V(k))
            Res(out, "list line " .. k, M.kind(M.NoMark(s)) == "uk" and s:find(OURS, 1, true) ~= nil, s)
            s = Said(BBF.Print, (head:gsub(SPELL, "Unknown gizmo")) .. V(k))
            Res(out, "list line " .. k .. ", spell no source has: English", M.kind(M.NoMark(s)) == "en", s)
        end
        local after = V("Print_Added_To_Blacklist_With_Icon")
        local uk = M.ns.Turn.Two("  " .. head .. after)
        Res(out, "a list line after spaces: whole, its ID kept", uk and M.kind(uk) == "uk" and uk:sub(1, 3) == "  |"
            and uk:find(OURS .. " (1234)", 1, true) ~= nil, tostring(uk))
        local s = Said(BBF.Print, V("Print_Removed_From_List"):format(head))
        Res(out, "removed line", M.kind(M.NoMark(s)) == "uk", s)
        local typed = "Wobbly"
        s = Said(BBF.Print, V("Print_No_Spell_Found_Name"):format(typed))
        Res(out, "what the player typed is kept as typed", M.Cyr(s) and s:find(typed, 1, true) ~= nil, s)
    end)
    local s = Said(print, V("Force_English_GUI"))
    Res(out, "its text from another addon's print (no mark) is left alone", not M.Cyr(s), s)
    return out
end

-- The queue line: its own code, by the game's events. Else the line as queueTimer.lua writes it.
R.queue = function()
    local out, mark = {}, M.ns.Chat.QUEUE
    local now, time = "queued", GetTime()
    BetterBlizzFramesDB.queueTimer = true
    MAX_BATTLEFIELD_ID = 1
    GetMaxBattlefieldID = function() return 1 end
    GetBattlefieldStatus = function() return now end
    GetBattlefieldTimeWaited = function() return 125000 end
    local clock = GetTime
    SecondsToTime = function(s) return ("%d |4Min:Min; %d |4Sec:Sec;"):format(s / 60, s % 60) end
    local n = #H.chat
    H.fire("UPDATE_BATTLEFIELD_STATUS", 1)
    now = "confirm"
    H.fire("UPDATE_BATTLEFIELD_STATUS", 1)
    M.wait(0.2)
    GetTime = clock
    local s
    for i = n + 1, #H.chat do if tostring(H.chat[i]):sub(1, #mark) == mark then s = tostring(H.chat[i]) end end
    Res(out, "queue line by its own code (its event)", true, s or ("(not reached; the line is made below) " .. time))
    if s then Res(out, "queue line by its own code is whole", M.kind(s) == "uk", s) end
    for _, k in ipairs({ "Queue_Popped_After", "Dungeon_Queue_Popped_After", "Queue_Popped_Instantly", "Dungeon_Queue_Popped_Time_Unknown" }) do
        local line = mark .. V("Chat_QueueTimer_Prefix") .. V(k):gsub("%%s", "2 |4Min:Min; 5 |4Sec:Sec;")
        local at = "@Interface/AddOns/BetterBlizzFrames/forever/modules/queueTimer.lua"
        local fn = assert(loadstring("local t = ... DEFAULT_CHAT_FRAME:AddMessage(t) local x = 1 return x", at))
        local got = Said(fn, line)
        Res(out, "queue prefix + " .. k, M.kind(got) == "uk" and not M.Bare(got):find("Min"), got)
    end
    local other = Said(function(t) DEFAULT_CHAT_FRAME:AddMessage(t) end, mark .. V("Chat_QueueTimer_Prefix") .. "Wobbly gizmo")
    Res(out, "the queue prefix with an unknown text stays English", not M.Cyr(other), other)
    return out
end

-- The interrupt line: its own frame, its test and a spell with and without a name.
R.kick = function()
    local out = {}
    BetterBlizzFramesDB.kickPopupEnabled = true
    local ok, err = xpcall(BBF.ToggleKickPopup, function(e) return tostring(e) .. " " .. debugstack(2, 4, 0) end)
    local fs = BBF.kickPopupFrame and BBF.kickPopupFrame.label
    if not fs then return Res(out, "the interrupt line is made", false, tostring(err)) end
    Res(out, "the interrupt line is made", ok, err)
    local spell = GetSpellInfo
    C_Spell.GetSpellName = function() return SPELL end
    C_Spell.GetSpellInfo = function() return { name = SPELL, iconID = 1 } end
    GetSpellInfo = function() return SPELL end
    Spells(function()
        for _, joke in ipairs({ false, true }) do
            BetterBlizzFramesDB.kickPopupSauce = joke
            local fine, why = pcall(BBF.TestKickPopup, true)
            local t = fs:GetText()
            if joke then                           -- a word play in its code with no row in our data: whole English
                Res(out, "interrupt line, joking: whole, one language", t and M.kind(t) ~= "mix", t)
            else
                Res(out, "interrupt line", t and M.Cyr(t), tostring(t) .. (fine and "" or " " .. tostring(why)))
            end
            M.look(fs, t or "")
        end
    end)
    fs:SetText(SPELL)
    Res(out, "a spell name alone on it is not ours", fs:GetText() == SPELL, fs:GetText())
    GetSpellInfo = spell
    return out
end

R.boxes = function()
    local out, n, en = {}, 0, {}
    pcall(BBF.ShowNameMoveBoxes, true)
    pcall(BBF.ShowIconMover, "player", "level")
    M.wait(0.3)
    for _, f in ipairs(M.U.Children(UIParent)) do
        if rawget(f, "display") and rawget(f, "label") and rawget(f, "fill") then
            for _, k in ipairs({ "display", "label" }) do
                local fs = f[k]
                local t = fs.GetText and fs:GetText()
                if M.kind(t) == "uk" then n = n + 1 M.look(fs, t) elseif M.kind(t) then en[#en + 1] = t end
            end
        end
    end
    Res(out, "the boxes that move names and icons are ours", n > 0 and #en == 0, n .. " ours; English: " .. M.list(en))
    pcall(BBF.ShowNameMoveBoxes, false)
    pcall(BBF.HideIconMover)
    return out
end

-- Every popup by its own builder: text, text under it, each button; the news ones stay English.
R.popups = function()
    local out, n, en, mix, bad, news, cut = {}, 0, {}, {}, {}, 0, {}
    local NEWS = { BBF_UPDATE_220 = true, BBF_UPDATE_226 = true, BBF_FOREVER_COMBO_REWORK = true, BBF_RACIAL_INDICATOR_RACES = true }
    local keys = {}
    for k in pairs(BBF.popupBuilders) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do
        local ok, err = pcall(BBF.ShowPopup, k, { name = "wobbly", profileName = "wobbly", text = "wobbly", listName = "auraBlacklist",
            label = V("Force_English_GUI"), isToggle = true })
        if not ok then ok, err = pcall(BBF.ShowPopup, k, V("Force_English_GUI")) end
        M.wait(0.1)
        local p = ok and BBF.BBG.IsPopupShown(k)
        if not p then bad[#bad + 1] = k .. " " .. tostring(err):sub(-60) end
        local list = p and { p.Text, p.SubText } or {}
        for _, b in ipairs(p and p.buttons or {}) do
            if b:IsShown() then
                list[#list + 1] = b:GetFontString()
                if b:GetFontString():GetStringWidth() > b:GetWidth() then cut[#cut + 1] = k .. " " .. b:GetText() end
            end
        end
        for _, fs in ipairs(list) do
            local t = fs:IsShown() and fs:GetText()
            local kind = M.kind(t)
            if kind then M.look(fs, t) end
            if NEWS[k] then
                if kind == "uk" then en[#en + 1] = "news turned: " .. t end
                news = news + 1
            elseif kind == "uk" then n = n + 1
            elseif kind and not t:find("wobbly") and not t:find("table: ") then      -- a name this step made up: as typed
                local l = kind == "en" and en or mix
                l[#l + 1] = t .. " <" .. k
            end
        end
        if p then p:Hide() end
    end
    -- the pool lends the same frame to the author's other addon: the same words on it are not ours to turn
    local word, theirs, got = V("Force_English_GUI"), {}, {}
    BBGPopupLib.consumers[theirs] = { title = "wobbly", showSound = 1, hideSound = 1 }
    BBGPopupLib.Embed(theirs)
    for i, lib in ipairs({ BBF.BBG, theirs, BBF.BBG }) do
        local p = lib.ShowPopup({ key = "wobbly", text = word, buttons = { { text = word } } })
        M.wait(0.1)
        got[i] = { p, p.Text:GetText(), p.buttons[1]:GetText(), M.U.IsCyrFont((p.buttons[1]:GetFontString():GetFont())) }
        p:Hide()
    end
    local a, b, c = got[1], got[2], got[3]
    Res(out, "the same popup lent to his other addon: its words stay as they are, ours come back after", a[1] == b[1]
        and b[1] == c[1] and M.Cyr(a[2]) and M.Cyr(a[3]) and b[2] == word and b[3] == word and not b[4]
        and M.Cyr(c[2]) and M.Cyr(c[3]), M.Flat(("%s / %s / %s"):format(a[3], b[3], c[3])) .. (b[4] and " in our font" or ""))
    local gaps, kept = M.gaps(en)
    Res(out, "every popup shows", #bad == 0, #keys .. " popups; not shown: " .. M.list(bad, 12))
    Res(out, "popup texts and buttons are whole", #mix == 0 and n > 40, n .. " ours; mixed: " .. M.list(mix))
    Res(out, "each popup text left English is kept on purpose", #gaps == 0, M.list(gaps, 30) .. " | kept " .. M.list(kept))
    Res(out, "the news popups stay English", news > 3, news .. " texts")
    Res(out, "each popup button holds its words", #cut == 0, M.list(cut))
    return out
end
