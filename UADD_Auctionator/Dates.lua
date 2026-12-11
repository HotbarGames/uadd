-- Auctionator's dates (Utilities/PrettyDate.lua): weekday .. ", " .. month .. " " .. day, all three
-- from its own DAY_n / MONTH_n words. Ukrainian puts the day before the month: "Вівторок, 25 лютого"
-- (our months are in the "of" form). Only a whole text made of those words; nil for anything else.
-- Words.lua builds the tables (D.Build, in W.Build) and asks D.Text for every text it looks up.

local _, ns = ...
local D = {}
ns.Dates = D

local days, months = {}, {}   -- English weekday (DAY_1..7) / month (MONTH_1..12) -> our Ukrainian

-- EN(key): Auctionator's English of a locale key; UA: our Ukrainian by key (ns.UA).
function D.Build(EN, UA)
    wipe(days) wipe(months)
    for _, d in ipairs({ { days, "DAY_", 7 }, { months, "MONTH_", 12 } }) do
        for i = 1, d[3] do
            local en, uk = EN(d[2] .. i), UA[d[2] .. i]
            if type(en) == "string" and type(uk) == "string" and uk ~= "" then d[1][en] = uk end
        end
    end
end

function D.Text(t)
    local d, m, n = t:match("^(%a+), (%a+) (%d%d?)$")
    if not d or not days[d] or not months[m] then return nil end
    return days[d] .. ", " .. n .. " " .. months[m]
end
