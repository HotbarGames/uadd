-- More Lua helpers for flow_dci.py (after flow_dci.lua, same HARNESS.dci): errors in its window, chat, loot line,
-- redraw, game globals. No English of the addon here.
local H = HARNESS
local M = H.dci
local Item = M.Item

local function NS() return H.ns.UADD_DeleteCheapestItem end
local function S() return DCIStandIn end
local function T(fs) return fs and fs:GetText() or nil end

-- n errors in its window's hooks: a text under DCIFrame whose translation throws n times (inside OnSet).
local BOOM = "Harness boom text"
function M.fault(n)
    if not M.boomFs then
        local W = NS().Words
        local tr = W.Translate
        W.Translate = function(t, ...)
            if t == BOOM and (M.boom or 0) > 0 then M.boom = M.boom - 1 error("harness: a broken text") end
            return tr(t, ...)
        end
        M.boomFs = DCIFrame:CreateFontString("DCI_HarnessBoom")
    end
    M.boom = n
end
function M.poke() if M.boomFs then M.boomFs:SetText(BOOM) M.boomFs:SetText(nil) end end
function M.reopen()
    DCIFrame:Hide()
    S().Open(M.STATE)
    M.wait(0.1)
end

-- Every chat line "/uadd msg" printed, joined.
function M.said(msg)
    local from, out = #H.chat, {}
    M.uadd(msg)
    for i = from + 1, #H.chat do out[#out + 1] = tostring(H.chat[i]) end
    return table.concat(out, "\n")
end
-- One chat line of the addon: kind and its argument (an item name or link).
function M.chat(kind, arg) S().Chat(kind, arg) return M.last() end
-- The loot window's top line for a received item, in a frame of the given width (the addon cuts the name to fit).
function M.loot(name, width, link)
    DCIFrame:SetWidth(width or 290)
    S().Open({ mode = "loot", items = { Item(M.ITEM, 4711) }, receive = 1, bind = true,
        recv = { name = name, link = link and M.link(name) or name, vendor = 100 } })
    M.wait(0.1)
    local t = T(DCI_TopSection_Text1)
    DCIFrame:SetWidth(290)
    return t
end
-- The window drawn again while it is shown (no OnShow): the rows' button for a merchant, as the addon does on
-- MERCHANT_SHOW. (its text, the second tooltip's line for it)
function M.redraw(merchant)
    local st = {}
    for k, v in pairs(M.STATE) do st[k] = v end
    st.merchant = merchant
    S().Update(st)
    M.wait(0.1)
    S().RowTip(1, "delete")
    return S().Rows[1].delete:GetText(), T(DCI_SecondTooltipTextLeft1)
end
-- The game's globals the module reads: their values now, joined.
function M.globals() return table.concat({ tostring(DELETE), tostring(YES), tostring(NO), tostring(ITEM_BIND_QUEST) }, "|") end
function M.setGlobal(k, v) _G[k] = v end
function M.translate(t) return (NS().Words.Translate(t)) end
function M.cyrBoxes() return H.cyrBoxes(20) end
