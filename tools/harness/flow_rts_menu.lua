-- The game's menu for the Road to Sixty flow: tools/harness/menu_compositor.lua (rows lent out locked, lesson 38),
-- loaded before the game starts, plus the two parts of Blizzard_Menu that UADD_RoadToSixty/Menu.lua uses and the
-- shared stand-in lacks: Menu.PopulateDescription (every menu's generator runs through it, so a post-hook there
-- sees the built description) and a description's EnumerateElementDescriptions. Run after menu_compositor.lua.
local open = MenuUtil.CreateContextMenu

function Menu.PopulateDescription(generator, owner, root, ...)
    generator(owner, root, ...)
end

function MenuUtil.CreateContextMenu(owner, generator)
    return open(owner, function(o, root)
        root.EnumerateElementDescriptions = function(self) return ipairs(self.items) end
        Menu.PopulateDescription(generator, o, root)
    end)
end
