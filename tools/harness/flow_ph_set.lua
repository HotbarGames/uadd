-- flow_ph.py's steps 18-20: the window's inventory and settings pages, and the price after a loot line. Run after
-- flow_ph_page.lua, whose M.win looks at the window.
local H = HARNESS
local G = H.phg
local M, R = H.ph, H.ph.R
local h, w = M.h, M.win
local IT, Forget, CYR, Res, Uadd, Hold, Ph = h.IT, h.Forget, h.CYR, h.Res, h.Uadd, h.Hold, h.Ph
local Win, Go, Press, Cycle, Has, Like, Want, Ours = w.Win, w.Go, w.Press, w.Cycle, w.Has, w.Like, w.Want, w.Ours

-- 18: the inventory: the bags, a bank not seen, open and closed; how a piece is bound
R[18] = function()
    local out = {}
    w.Start()
    IT["Plonk Junk"] = "Плонковий мотлох"
    Forget()
    Go("inventory")
    local uk = Cycle(out, "bags")
    Want(out, "bags: its words", uk, { "Плонковий мотлох|cff949494 персональний|r", "Розчаклування",
        "Платить найбільше", "Отримаєте за все", "Купують за день" })
    Res(out, "bags: the foot", Like(uk, "^Предметів на продаж: %d+"), "")
    Press("Tabs", "bank")
    uk = Cycle(out, "bank not seen")
    Want(out, "bank not seen: its words", uk, { "Відкрийте банк один раз, щоб побачити його тут" })
    G.bank(true)
    M.wait(3)
    G.bank(false)
    M.wait(1.6)
    uk = Cycle(out, "bank closed")
    Res(out, "bank closed: when it was seen", Like(uk, "^Предметів на продаж: %d+; Банк бачили [^%a]+$"), "")
    Press("Tabs", "bags")
    IT["Plonk Junk"] = nil
    Forget()
    Uadd("off")
    Uadd("on")
    Res(out, "a name with no Ukrainian: the whole cell as it was", Has(M.look(), "Plonk Junk|cff949494 soulbound|r"), "")
    return out
end

-- 19: the settings; the window on in a fight; closed and open again; nothing done while nothing changes
R[19] = function()
    local out = {}
    w.Start()
    Go("settings")
    local uk = Cycle(out, "settings")
    Want(out, "settings: its words", uk, { "Скинути до типових", "Ціна розчаклування", "Рідкісний+", "PH Ціна (12 хв тому)" })
    Ph("loot off")
    M.wait(0.3)
    Res(out, "its switch from the chat: ours", Ours(M.look()) == "", Ours(M.look()))
    Ph("loot on")
    Uadd("off")
    local fight = InCombatLockdown
    InCombatLockdown = function() return true end
    Uadd("on")
    local during = Has(M.look(), "Скинути до типових")
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.2)
    Res(out, "on in a fight: waits for its end", not during and Ours(M.look()) == "", Ours(M.look()))
    local W, n = H.ns.UADD_PriceHead.Words, 0
    local translate = W.Translate
    M.wait(3)
    local seen
    W.Translate = function(t, ...) n, seen = n + 1, t return translate(t, ...) end
    M.wait(5)
    local idle = n
    Win():Hide()
    M.wait(5)
    W.Translate = translate
    Res(out, "open or closed with nothing new: no text looked at", n == 0, idle .. " open, " .. n - idle .. " closed; " .. tostring(seen))
    Ph("")
    M.wait(0.3)
    uk = M.look()
    Res(out, "open again: its first page, ours", Has(uk, "Дохід за днями") and Ours(uk) == "", Ours(uk))
    Win():Hide()
    return out
end

-- 20: the price after a loot line
R[20] = function()
    M.inject()
    local out = {}
    G.data("main")
    local en1 = LOOT_ITEM_PUSHED_SELF:format(G.link(1003))
    Uadd("off")
    local plain = G.looted(en1)
    Uadd("on")
    Res(out, "the game's line is English: whole English", G.looted(en1) == plain and plain ~= en1, G.looted(en1))
    local ore = LOOT_ITEM_SELF_MULTIPLE:format(G.link(1001), 2)
    local junk = LOOT_ITEM_SELF:format(G.link(1003))
    Uadd("off")
    local en, en2 = G.looted(ore), G.looted(junk)
    Uadd("on")
    local uk, uk2 = G.looted(ore), G.looted(junk)
    Res(out, "off: its own word", en:sub(1, #ore) == ore and #en > #ore and not en:find(CYR, #ore + 1), en)
    Res(out, "the auction's word", uk == en:sub(1, -10) .. "аукціон|r", uk)
    Res(out, "the vendor's word, one piece", uk2 == en2:sub(1, -9) .. "торговець|r" and en2 ~= junk, uk2)
    Hold(true)
    Res(out, "held: English", G.looted(ore) == en, G.looted(ore))
    Hold(false)
    Res(out, "released: ours", G.looted(ore) == uk, "")
    local other = LOOT_ITEM_SELF:format("|cffffffff|Hitem:9999::|h[Wobbly gizmo]|h|r")
    Res(out, "a line with no price stays", G.looted(other) == other, G.looted(other))
    local mine = "Ваша здобич: |cff949494\194\183 wobbly|r |cff949494gizmo|r"
    Res(out, "another's grey words stay", G.looted(mine) == mine, G.looted(mine))
    local n = G.filters()
    Uadd("off")
    local without = G.filters()
    Uadd("on")
    Uadd("on")
    Res(out, "off: our filter is out; on twice: one of ours", without == n - 1 and G.filters() == n,
        n .. ", off " .. without .. ", on " .. G.filters())
    return out
end
