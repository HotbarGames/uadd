-- Harness stand-in for DeleteCheapestItem Reloaded: its Broker tooltip, chat lines, slash help and popups
-- (not the addon). S.Broker, S.Chat, S.Slash, S.Delete, S.ShardChat, S.ShardPopup: see Stand.lua's head.
local S = DCIStandIn
local F = S.F
local L = setmetatable({}, { __index = function(_, k) return k end })  -- private, keyed by the English
local function W(role) return L[S.T[role]] end
local function G(name, alt) local v = rawget(_G, name) if v == nil then return alt end return v end
local Say = S.Say

function S.Broker(tip)
  tip = tip or GameTooltip
  tip:AddLine(F.title)
  tip:AddLine(W("brokerLeft"), 1, 1, 1)
  tip:AddLine(W("brokerRight"), 1, 1, 1)
  tip:AddLine(W("brokerCtrl"), 1, 1, 1)
end

function S.Chat(kind, arg)
  if kind == "ignore" then Say(W("chatIgnore") .. tostring(arg))
  elseif kind == "reset" then Say(W("chatReset"))
  else Say(W("chatDelete") .. tostring(arg or "")) end
end

function S.Slash(msg)
  local cmd = (msg or ""):lower():match("^%s*(.-)%s*$")
  local d, h = F.slash[1] or { "", "", "" }, F.slash[2] or { "" }
  if cmd:find("^debug") then
    if cmd == "debug" then S.debug = not S.debug else S.debug = cmd:find("on$") ~= nil end
    Say(d[1] .. (S.debug and d[2] or d[3]))
  else
    Say(h[1])
  end
end

function S.Delete(text, link)
  StaticPopupDialogs["DCI_RELOADED_DELETE_ITEM"] = {
    text = G("DELETE_ITEM", "") .. "\n\n%s\n\n", button1 = G("YES", ""), button2 = G("NO", ""),
    OnAccept = function(_, data) if data then data() end end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3, showAlert = true,
  }
  return StaticPopup_Show("DCI_RELOADED_DELETE_ITEM", text, link, function() end)
end

-- SoulShards.lua (v1.14.0): its chat line through DebugPrint's forced output, and its question.
function S.ShardChat(n, keep) Say(string.format(W("shardChat"), n, keep)) end

function S.ShardPopup(extra)
  StaticPopupDialogs["DCI_SOUL_SHARD_CLEANUP"] = {
    text = W("shardPop"), button1 = G("YES", ""), button2 = G("NO", ""),
    OnAccept = function() end, timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    showAlert = true,
  }
  return StaticPopup_Show("DCI_SOUL_SHARD_CLEANUP", extra)
end
