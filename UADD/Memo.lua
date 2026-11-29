-- UADD: answers kept by a line's text, so a tooltip filled again and again costs almost nothing (lesson 53).
-- A bag tooltip is filled again about 5 times a second while hovered: the same lines cost a table look each,
-- never a match again. While /uadd missed is on, the stack's answer for a text is kept too (U.SourceMemo:
-- asked again every REASK-th use), so a shown tooltip makes no debugstack per line.

local U = UADD

-- U.TextMemo(max) -> { Get, Put, Wipe, Size }. Only a plain string of at most MEMO_LEN bytes is a key (U.Plain:
-- never a secret value); any other gets no entry, so its caller asks again each time. Bounded: past max entries
-- the whole table goes. Get(s) wants s already through U.Plain (a hook's text); Put(s, v) returns v.
local MEMO_LEN, MEMO_MAX, REASK = 512, 2000, 64
function U.TextMemo(max)
    max = max or MEMO_MAX
    local t, n = {}, 0
    local M = {}
    function M.Get(s) if type(s) == "string" then return t[s] end end
    function M.Put(s, v)
        if v == nil or type(s) ~= "string" or #s > MEMO_LEN or U.Plain(s) ~= s then return v end
        if t[s] == nil then
            if n >= max then t, n = {}, 0 end
            n = n + 1
        end
        t[s] = v
        return v
    end
    function M.Wipe() t, n = {}, 0 end
    function M.Size() return n end
    return M
end

-- U.SourceMemo() -> { Get, Put, Size }: the stack's answer (true: the addon's code wrote it) for a missed text,
-- kept by its text. Get(s): true / false, or nil (ask the stack, then Put). Asked again on every REASK-th use,
-- so a text the game showed first and the addon shows later is still noted. Bounded as U.TextMemo.
function U.SourceMemo()
    local t, n = {}, 0
    local M = {}
    function M.Get(s)
        local v = type(s) == "string" and t[s]
        if not v then return nil end
        if v == 1 or v == -1 then t[s] = nil n = n - 1 return nil end
        t[s] = v > 0 and v - 1 or v + 1
        return v > 0
    end
    function M.Put(s, yes)
        if type(s) ~= "string" or #s > MEMO_LEN or U.Plain(s) ~= s then return end
        if t[s] == nil then
            if n >= MEMO_MAX then t, n = {}, 0 end
            n = n + 1
        end
        t[s] = yes and REASK or -REASK
    end
    function M.Size() return n end
    return M
end

-- U.MemoMaybe(words, Maybe) -> the kept Maybe, its memo. words: the module's words table, when Maybe(s) depends
-- only on s and those words. Its Forget (wrapped here) and a new words.Index() empty the memo. Any error in
-- Maybe: nothing kept, as before.
function U.MemoMaybe(words, raw)
    local memo, memoIx = U.TextMemo(), nil
    local function Maybe(s)
        local ix = type(words.Index) == "function" and words.Index() or nil
        if ix ~= memoIx then memo.Wipe() memoIx = ix end
        local v = memo.Get(s)
        if v ~= nil then return v end
        return memo.Put(s, raw(s) and true or false)
    end
    local forget = words.Forget
    if type(forget) == "function" then
        words.Forget = function(...) memo.Wipe() return forget(...) end
    end
    return Maybe, memo
end
