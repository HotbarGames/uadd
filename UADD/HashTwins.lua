-- Twin keys (docs/LESSONS13.md, lesson 92). Hash.lua's djb2 (h * 33 + byte) gives two different texts one hash by
-- construction ("No" and "ON": one byte 1 up, the next 33 down), so one addon's two texts read one Ukrainian. A text
-- whose djb2 hash is listed here is keyed by a 2nd hash of it instead (h * 1000003 + byte), which tells the twins
-- apart; every other text keeps its djb2 key. tools/hashtext.py reads this list (the generators key our data by it),
-- and tools/hash_twins.py fails the push when a data key of a module is hit by two texts its addon shows.

UADD = UADD or {}
local byte = string.byte

UADD.HashTwins = {
    [0x005973e0] = true,    -- two 2-byte literals of Deadly Boss Mods
    [0x005974bf] = true,    -- two 2-byte literals of Mastercraft and OneForAll
    [0x005974c2] = true,    -- two 2-byte buttons of Details!, EllesmereUI (the shared DF framework)
    [0x005974e2] = true,    -- a 2-byte word of Mastercraft and one of OneForAll
    [0x00597841] = true,    -- two 2-byte literals of EllesmereUI (a word and a key in a comment)
    [0x0b883af6] = true,    -- two 3-byte literals of EllesmereUI
    [0x7c888a41] = true,    -- two 4-byte literals of EllesmereUI
    [0x470376c4] = true,    -- two long literals of Shortest Path Forever
}

-- The 2nd hash: h * 1000003 + byte stays below 2^53, so a double holds it exactly.
function UADD.HashAlt(s)
    local h = 5381
    for i = 1, #s do h = (h * 1000003 + byte(s, i)) % 4294967296 end
    return h
end
