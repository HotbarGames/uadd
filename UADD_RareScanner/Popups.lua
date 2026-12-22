-- Its pop-ups' button labels: LibDialog (its own copy) reads each delegate's buttons[i].text when it spawns
-- the pop-up, and RareScanner filled them from its locale table at load, before our words were there (like
-- the delegate's text, Options.lua Popups). Each label goes through Options.lua's own Put, so it is kept and
-- O.Restore gives RareScanner's English back. Options.lua is at its size limit: this part lives here.

local _, ns = ...

function ns.PopupButtons(d, put)
    local list = type(d) == "table" and d.buttons
    if type(list) ~= "table" then return end
    for _, b in pairs(list) do                  -- pairs: a list with a hole still gives every label
        if type(b) == "table" then put(b, "text") end
    end
end
