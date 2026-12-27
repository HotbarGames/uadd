-- Lua helpers for flow_font_chat.py (docs/LESSONS18.md lesson 114): a chat window whose font has no Ukrainian letters.
-- Run after flow_button.lua (its cuts), before the game starts. Every text, font and addon name is made up, but for
-- Questie's own keys. Each M.<step>() returns a list of what went wrong (empty: passed).
local H = HARNESS
local M = H.btn
local Bad, Pump = M.h.Bad, M.h.Pump

local DIR = "Interface\\AddOns\\FlowChat\\"
local LATIN, NOGHE, NEW, NEVER = DIR .. "Latin.ttf", DIR .. "NoGhe.ttf", DIR .. "New.ttf", DIR .. "Never.ttf"
for _, f in ipairs({ LATIN, NOGHE, NEW, NEVER }) do H.fontFiles[f:lower()] = true end
local OURS = "Хитка штучка: їй є що сказати"
local OURS_LATIN = "Khytka shtuchka: yii ye shcho skazaty"

local function HasCyr(t) return t:find("[\208\209\210][\128-\191]") ~= nil end
local function Said(fn, ...)
    local n = #H.chat
    fn(...)
    return table.concat(H.chat, " / ", n + 1)
end
-- The files whose letters the glyph table knows, for the made-up fonts; NEW and NEVER stay unknown.
local function Known()
    UADD.GLYPH_HAVE[LATIN:lower()] = { full = true, lack = {}, 32, 126 }
    UADD.GLYPH_HAVE[NOGHE:lower()] = { full = true, lack = {}, 32, 126, 1025, 1036, 1038, 1103, 1105, 1116, 1118, 1119 }
end
local function Hooks()
    if M.hooks then return end
    M.hooks = true
    Known()
    UADD.ChatHook({ marks = { "Gizmo" }, line = function(m) if m == "Gizmo ready" then return "Штучка готова" end end }).Start()
    UADD.PrintHook({ line = function(m) if m == "Gizmo printed" then return "Штучку надруковано" end end }).Start()
end
-- The three kinds of line UADD itself puts in the chat; uk: Ukrainian is right.
local function Lines(bad, what, uk)
    Hooks()
    local a = Said(function() DEFAULT_CHAT_FRAME:AddMessage("Gizmo ready") end)
    local b = Said(print, "Gizmo printed")
    local c = Said(UADD.Print, OURS)
    Bad(bad, a == (uk and "Штучка готова" or "Gizmo ready"), what .. ", a chat hook's line: " .. a)
    Bad(bad, b == (uk and "Штучку надруковано" or "Gizmo printed"), what .. ", a printed line: " .. b)
    Bad(bad, c:find(uk and OURS or OURS_LATIN, 1, true) and HasCyr(c) == uk, what .. ", UADD's own message: " .. c)
end
local function Face(file, size) ChatFrame1:SetFont(file, size or 14, "") end
local function Low(file) return file:gsub("/", "\\"):lower() end

-- 1 the client's own chat, and its file on another object
function M.chatDefault()
    local bad = {}
    Bad(bad, ChatFrame1:GetFontObject() == ChatFontNormal, "the harness chat is not on ChatFontNormal")
    Lines(bad, "the client's chat", true)
    local o = CreateFont("FlowChatArial")
    o:SetFont("Fonts\\ARIALN.TTF", 14, "")
    ChatFrame1:SetFontObject(o)
    Lines(bad, "the client's file on another object", true)
    return bad
end

-- 1b an addon sets a standard Latin file by hand on the chat window AND on ChatFontNormal: both name the same file, and
-- that is no family with a Cyrillic member any more
function M.chatStandard()
    local bad = {}
    for _, f in ipairs({ "FRIZQT__", "MORPHEUS", "SKURRI" }) do
        local file = "Fonts\\" .. f .. ".TTF"
        ChatFontNormal:SetFont(file, 14, "")
        Face(file)
        Bad(bad, Low(ChatFrame1:GetFont()) == Low(ChatFrame1:GetFontObject():GetFont()), "the setup: two files")
        Lines(bad, f .. " on the window and its object", false)
        ChatFontNormal:SetFont("Fonts\\ARIALN.TTF", 14, "")
        Face("Fonts\\ARIALN.TTF")
        Lines(bad, f .. ", the client's file again", true)
    end
    return bad
end

-- 2 the chat's font size changed in the game's menu: it sets the file GetFont names by hand
function M.chatSize()
    local bad = {}
    for _, size in ipairs({ 12, 18 }) do
        local path, _, flags = ChatFrame1:GetFont()
        ChatFrame1:SetFont(path, size, flags or "")
        Lines(bad, "size " .. size, true)
    end
    return bad
end

-- 3 an addon's Latin file on the chat: whole English, UADD's own words in Latin letters; the font back: Ukrainian
function M.chatLatin()
    local bad = {}
    Hooks()
    Face(LATIN)
    Lines(bad, "a Latin chat font", false)
    Face("Fonts\\ARIALN.TTF")
    Lines(bad, "the client's file again", true)
    return bad
end

-- 4 a line another addon, a player or the game puts in the chat is never changed
function M.chatForeign()
    local bad = {}
    Hooks()
    Face(LATIN)
    local line = "[Тінь]: зґвинчена |cff00ff00штучка|r |Hquest:1:2|h[Їжа]|h"
    for name, say in pairs({ AddMessage = "DEFAULT_CHAT_FRAME:AddMessage(...)", print = "print(...)" }) do
        local got = Said(assert(loadstring(say, "@Interface/AddOns/FlowOther/Core.lua")), line)
        Bad(bad, got == line, "another addon's line by " .. name .. " changed: " .. got)
    end
    return bad
end

-- 5 a font nobody can judge draws; it is asked again, and a sure answer then counts
function M.chatUnsure()
    local bad = {}
    Hooks()
    local width, asks, ready = UADD.BoxWidth, 0, false
    UADD.BoxWidth = function(path, size, flags, text)
        asks = asks + 1
        if not ready then return nil end
        if text:find("[\208\209]") then return 60 end            -- every Cyrillic letter one box
        return text:find("W") and 90 or 20
    end
    Face(NEW)
    Lines(bad, "a font not loaded yet", true)
    ready = true
    Pump(11)
    Lines(bad, "the font once it can be measured", false)
    Face(NEVER)
    ready, asks = false, 0
    for _ = 1, 40 do
        Pump(5)
        UADD.ChatDraws(ChatFrame1, OURS)
    end
    Lines(bad, "a font that never can", true)
    Bad(bad, asks > 0 and asks <= 20, "asked for ever: " .. asks .. " widths")
    UADD.BoxWidth = function() error("odd") end
    Face(DIR .. "New.ttf")
    Bad(bad, UADD.ChatDraws({ GetFont = function() error("odd") end }, OURS), "a window that throws: not drawn")
    Bad(bad, UADD.ChatDraws(nil, OURS), "no window: not drawn")
    UADD.BoxWidth = width
    return bad
end

-- 6 Cyrillic but no ґ: only a line with ґ is boxes. The table not sure about ґ: it draws
function M.chatGhe()
    local bad = {}
    Hooks()
    Face(NOGHE)
    Lines(bad, "a font with no ghe", true)
    Bad(bad, Said(UADD.Print, "ґанок"):find("ganok", 1, true), "a font with no ghe: ґ is a box")
    local has = UADD.GlyphHas
    UADD.GlyphHas = function(path, cp) if cp == 0x491 then return nil end return has(path, cp) end
    Bad(bad, HasCyr(Said(UADD.Print, "ґанок")), "ghe not known: taken as missing")
    UADD.GlyphHas = has
    return bad
end

-- 7 the Latin letters: only what is shown changes
function M.chatLetters()
    local bad = {}
    for from, to in pairs({
        ["Згорання, розгін"] = "Zghorannia, rozghin", ["Юля її Й є"] = "Yulia yii Y ye", ["ы э ъ ё Ы"] = "y e  yo Y",
        ["об'єкт м’ята"] = "obiekt miata",
        ["|Hquest:5:Їжа|h[Їжа]|h і |cff00ff00щит|r"] = "|Hquest:5:Їжа|h[Yizha]|h i |cff00ff00shchyt|r",
        ["|TInterface\\Щит:16|t щит |Aщит:1:1|a |Kщ1|k"] = "|TInterface\\Щит:16|t shchyt |Aщит:1:1|a |Kщ1|k",
        ["а||Hщ |Hщ"] = "a||Hshch |Hshch", ["Plain 100%"] = "Plain 100%", [""] = "",
    }) do
        local got = UADD.ChatLatin(from)
        Bad(bad, got == to, "«" .. from .. "» gave «" .. got .. "»")
    end
    return bad
end

-- ── Questie's own chat lines ──────────────────────────────────────────────────────────────────────────────────
local function Q(name) return QuestieLoader:ImportModule(name) end
local n = 0
-- Its real code: an accepted quest, the help list, a word event with a name kept from login, a copied journey.
local function Questie_(bad, what, uk)
    local l10n, P = Q("l10n"), Questie.db.profile
    P.questAnnounceLocally, P.questAnnounceAccepted, P.questieShutUp = true, true, false
    local got = {}
    n = n + 1
    got.quest = Said(function() Q("QuestieAnnounce"):AcceptedQuest(M.ids[n]) end)      -- each once
    got.help = Said(function() Q("QuestieSlash").HandleCommands("help") end)
    got.bread = Said(function() Q("QuestieAnnounce").IncompleteBreadcrumbQuest(M.ids[1], M.ids[2]) end)
    got.event = Said(function() Questie:Print(l10n('The "%s" world event is active!', M.event)) end)
    got.npc = Said(function() Questie:Print(l10n("Exact match found, added %s to map.", M.npcUk)) end)
    for name, t in pairs(got) do
        Bad(bad, t ~= "" and HasCyr(t) == uk, what .. ", " .. name .. ": " .. (t == "" and "nothing printed" or t:sub(1, 300)))
    end
    if not uk then
        Bad(bad, got.quest:find("Quest Accepted: ", 1, true) and got.quest:find("|Hquestie:" .. M.ids[n], 1, true)
            and got.quest:find(M.questEn[n], 1, true), what .. ", the quest's line: " .. got.quest)
        Bad(bad, got.event:find('The "Darkmoon Faire" world event is active!', 1, true), what .. ": " .. got.event)
        Bad(bad, got.npc:find("added " .. M.npcEn .. " to map", 1, true), what .. ": " .. got.npc)
    end
    M.last = got
end
local function Prepare()
    Known()
    Hooks()
    M.event = Q("l10n")("Darkmoon Faire")                         -- asked once and kept, as Questie does at login
    local ns = H.ns.UADD_Questie
    local N = ns.Names
    H.pump(6000, function() return N.maps.Npc and N.maps.Item and N.maps.Quest end, 0.05)
    local back = ns.Original.Back()
    M.ids, M.questEn = {}, {}
    for id = 1, 2000 do                                          -- quests with a name of ours
        local fixed, raw = N.EnglishNames("Quest", id)
        local uk, en = N.maps.Quest[id], fixed or raw
        if #M.ids < 9 and uk and HasCyr(uk) and en and Q("QuestieDB").QueryQuestSingle(id, "name") then
            M.ids[#M.ids + 1], M.questEn[#M.questEn + 1] = id, en
        end
    end
    for id = 1, 5000 do                                          -- an NPC whose name of ours only it has
        local uk = N.maps.Npc[id]
        local fixed, raw = N.EnglishNames("Npc", id)
        if not M.npcUk and uk and HasCyr(uk) and #back[uk] == 2 and (fixed or raw) then M.npcUk, M.npcEn = uk, fixed or raw end
    end
end
local function Hold(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    Pump(1.2)
end

-- 8 Questie's lines: ours in the client's chat, whole English in a Latin one, at once, ours again after
function M.chatQuestie()
    local bad = {}
    Prepare()
    Questie_(bad, "the client's chat", true)
    Face(LATIN)
    Questie_(bad, "a Latin chat font", false)
    local key = "Toggles the Config window"
    Bad(bad, Q("l10n").translations[key].ukUA:find("[\208\209]"), "Questie's table changed")
    Bad(bad, HasCyr(Q("l10n")("Show Map Icons") .. Q("l10n")("Options")) or HasCyr(Q("l10n")("Tracker Options")),
        "a text not printed is English too")
    Face("Fonts\\ARIALN.TTF")
    Questie_(bad, "the client's file again", true)
    return bad
end

-- 9 the same in an instance, where the chat hooks are off
function M.chatInside()
    local bad, was = {}, IsInInstance
    Prepare()
    IsInInstance = function() return true, "party" end
    H.fire("PLAYER_ENTERING_WORLD", false, false)
    Pump(1)
    Questie_(bad, "in an instance", true)
    Face(LATIN)
    Questie_(bad, "in an instance, a Latin chat font", false)
    IsInInstance = was
    return bad
end

-- 10 the key held, the module off: Questie's English as before; on again: ours
function M.chatOff()
    local bad = {}
    Prepare()
    Hold(true)
    Bad(bad, not HasCyr(Said(function() Q("QuestieSlash").HandleCommands("help") end)), "held: not English")
    Hold(false)
    Bad(bad, HasCyr(Said(function() Q("QuestieSlash").HandleCommands("help") end)), "let go: not Ukrainian")
    Face(LATIN)
    local O = H.ns.UADD_Questie.Original                         -- our part throwing: Questie's line still goes out
    local names = O.EnglishText
    O.EnglishText = function() error("odd") end
    local ok, got = pcall(Said, function() Questie:Print(Q("l10n")("Exact match found, added %s to map.", M.npcUk)) end)
    O.EnglishText = names
    Bad(bad, ok and got:find("Questie|r: ", 1, true) and not HasCyr(got), "our part throwing: " .. tostring(got))
    SlashCmdList.UADD("questie off")                             -- on again needs a /reload (Module.lua)
    Pump(1)
    Bad(bad, not HasCyr(Said(function() Q("QuestieSlash").HandleCommands("help") end)), "off: not English")
    return bad
end

-- 11 what Questie sends: flow_font_chat_sent.lua
M.c = { HasCyr = HasCyr, Said = Said, Face = Face, Prepare = Prepare, Q = Q, LATIN = LATIN }
