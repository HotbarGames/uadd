-- UADD core: a table addons may not read (docs/LESSONS17.md, "Lesson 98 again", 2026-12-28).
-- The client keeps some frames from addons. type() says "table", but any index, call or loop on one throws ("attempted
-- to index a table that cannot be accessed while tainted"), and U.Secret need not say yes: it asks of the value, not of
-- what is inside. The game hands us such a frame as a CreateFrame parent, a GetParent or GetOwner answer, a hook's
-- argument. By reference it is safe: ==, or as a table's key.
--   U.CanRead(t)     true only for a table we may index. Ask it in place of `type(t) == "table"` for every frame we did
--                    not make, before its first index. Busy paths keep it as a local (lesson 84).
--   U.ParentOf(f)    f's parent when both may be read, else nil (none, f is no frame, or the question threw).
--   U.OwnerOf(tip)   the same for a tooltip's owner.
-- A climb is `while f do ... f = ParentOf(f) end`, its first frame asked with U.CanRead. No answer: not ours (English).

local U = UADD
local type, pcall = type, pcall

-- The client's own question, a C call, asked once here on a table of ours: one that throws or says no to it is not used.
local access = rawget(_G, "canaccesstable")
if type(access) == "function" then
    local ok, yes = pcall(access, {})
    if not ok or U.Secret(yes) or yes ~= true then access = nil end
else
    access = nil
end

local CanRead
if access then
    CanRead = function(t) return type(t) == "table" and access(t) end
else
    CanRead = function(t) return type(t) == "table" end
end
U.CanRead = CanRead

-- (An f we may not read throws inside the pcall: it is not asked first, the busy paths climb with this.)
local function Parent(f) return f:GetParent() end
function U.ParentOf(f)
    local ok, p = pcall(Parent, f)
    if ok and CanRead(p) then return p end
    return nil
end

local function Owner(tip) return tip:GetOwner() end
function U.OwnerOf(tip)
    local ok, o = pcall(Owner, tip)
    if ok and CanRead(o) then return o end
    return nil
end
