-- UADD: key pieces, a cheap test before a template is tried on a text (lesson 84; docs/HASH.md, Speed).
-- A template fits only when each of its pieces is in the text. So each template with a middle piece keeps one key
-- piece, and the hashes of all the text's windows of that length are made once a text, for every index: a template
-- whose key is not among them is never tried. Only a hash compare, the one Try makes itself: the same answers.
-- Loaded before Hash.lua (it asks for these when they are there); a check that loads Hash.lua alone tries every
-- template, as before.

UADD = UADD or {}
local U = UADD
local byte, M = string.byte, 4294967296

-- U.HashKeys(recs): each template record's key piece (rec.kL, rec.kH): a middle one, of 3 bytes or more when it
-- has one, of the length most middle pieces share (this index's and the ones made before it: fewer lengths, fewer
-- windows to hash a text), then the longest.
local freq = {}                                     -- piece length -> how many middle pieces have it

function U.HashKeys(recs)
    for _, rec in ipairs(recs) do
        for i = 2, rec.N do local L = rec.L[i] if L > 0 then freq[L] = (freq[L] or 0) + 1 end end
    end
    for _, rec in ipairs(recs) do
        local k, best = nil, 0
        for i = 2, rec.N do
            local L = rec.L[i]
            local score = L > 0 and (L >= 3 and 1e9 or 0) + freq[L] * 1000 + L or 0
            if score > best then k, best = i, score end
        end
        if k then rec.kL, rec.kH = rec.L[k], rec.H[k] end
    end
end

-- U.HashHas(S, SN, L, h, POW): has the text S (SN bytes) a window of L bytes with the hash h? POW[i] = 33^i % 2^32.
-- The windows' hashes of one length are kept for the last text (WS, its number TICK), so the next template and
-- index ask a table. No garbage a text (a chat line is hashed many times a second): B (the text's bytes) and one
-- table a length (SET[L]: a window's rolled hash -> the number of the last text that had it) are used again; a
-- table that has seen CAP new windows is dropped (its old texts' windows, which no text since had, are dead).
local WS, TICK, B, SET, DONE, NEW, CAP = nil, 0, {}, {}, {}, {}, 4096
function U.HashHas(S, SN, L, h, POW)
    if WS ~= S then
        WS, TICK = S, TICK + 1
        for k = 1, SN, 8 do                             -- 8 bytes a C call (past SN: nil, never read)
            B[k], B[k + 1], B[k + 2], B[k + 3], B[k + 4], B[k + 5], B[k + 6], B[k + 7] = byte(S, k, k + 7)
        end
    end
    local set, tick = SET[L], TICK
    if DONE[L] ~= tick then
        DONE[L] = tick
        if not set or NEW[L] > CAP then set = {} SET[L], NEW[L] = set, 0 end
        if L <= SN then         -- rolled as Try rolls: a window's hash is (5381 * 33^L + r) % M; r is kept
            local b, top, r, new = B, POW[L - 1], 0, 0
            for k = 1, L do r = (r * 33 + b[k]) % M end
            if not set[r] then new = new + 1 end
            set[r] = tick
            for p = L + 1, SN do                        -- |r - b * top| * 33 < 2^46: exact in a double
                r = ((r - b[p - L] * top) * 33 + b[p]) % M
                if not set[r] then new = new + 1 end
                set[r] = tick
            end
            NEW[L] = NEW[L] + new
        end
    end
    return set[(h - 5381 * POW[L]) % M] == tick
end
