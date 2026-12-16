-- UADD.WalkFrames: the small frame questions UADD.Walk (Walk.lua) asks while it walks a module's windows. Each one
-- runs under a pcall: a frame that throws on a question is taken as forbidden or nameless, never as an error.
-- Each pcall calls a named function with the frame as its argument, never a closure made per call: the walks and
-- the name net ask these for every frame, and a closure each time was most of the name net's garbage.

local U = UADD
local sub = string.sub
local F = {}
U.WalkFrames = F

F.CYR = "[\208-\210]"

-- A secret answer (lesson 98: even its boolean test throws, outside the pcall) is the safe side: forbidden,
-- protected, not shown. Each question asks the client's issecretvalue straight, inside its own pcall (a busy path:
-- U.Secret's call and pcall on every frame cost the key judge ~30k steps a press, lesson 84). The kind is never
-- secret (no setter can make it so): it costs no test.
local isSecret = U.IsSecret
local function IsForbidden(f)
    if not f.IsForbidden then return false end
    local v = f:IsForbidden()
    if isSecret(v) then return true end
    return v and true or false
end
local function IsProtected(f)
    if not f.IsProtected then return nil end
    local yes, own = f:IsProtected()
    if isSecret(yes) then return true, true end
    if not yes then return false end
    if isSecret(own) then return true, true end
    return yes, own
end
local function GetName(f) return f.GetName and f:GetName() end
local function GetKind(f) return f.GetObjectType and f:GetObjectType() end
local function GetLabel(b) return b.GetFontString and b:GetFontString() end
local function IsVisible(f)
    if not f.IsVisible then return false end
    local v = f:IsVisible()
    if isSecret(v) then return false end
    return v and true or false
end

function F.Forbidden(f)
    if type(f) ~= "table" then return true end
    local ok, yes = pcall(IsForbidden, f)
    return not ok or yes
end

-- True only for a frame that is secure itself (lesson 57). A window with one secure button inside reads protected
-- too (implicitly: the second return is false); skipping it lost every page built after that button. A client that
-- gives no second return, or a question that throws: protected (the old way, the text stays English).
function F.Protected(f)
    local ok, yes, own = pcall(IsProtected, f)
    if not ok then return true end
    if not yes then return false end
    return own ~= false
end

function F.Name(f)
    local ok, n = pcall(GetName, f)
    return ok and U.Plain(n) or nil
end

function F.Kind(f)
    local ok, k = pcall(GetKind, f)
    return ok and k or nil
end

-- Shown with all its parents (IsVisible); a question that throws: not shown.
function F.Visible(f)
    local ok, yes = pcall(IsVisible, f)
    return ok and yes
end

-- A Button's label (it draws into it without the label's SetText).
function F.Label(b)
    local ok, fs = pcall(GetLabel, b)
    if ok and type(fs) == "table" and not F.Forbidden(fs) then return fs end
end

-- spec.skip: a set of frame names, or a function(frame, name).
function F.Skip(spec, f, name)
    local s = spec.skip
    if type(s) == "function" then
        local ok, yes = pcall(s, f, name)
        return not ok or yes and true or false
    end
    return type(s) == "table" and name and s[name] and true or false
end

-- spec.roots: a list of global frame names (or frames), or a function giving a list of frames.
function F.Roots(spec)
    local r = spec.roots
    if type(r) == "function" then
        local ok, list = pcall(r)
        return ok and type(list) == "table" and list or {}
    end
    local list = {}
    for _, name in ipairs(type(r) == "table" and r or {}) do
        local f = type(name) == "string" and rawget(_G, name) or name
        if type(f) == "table" then list[#list + 1] = f end
    end
    return list
end

-- A text box's hint FontStrings (a "Search..." the addon draws in it, lesson 44): each one already `hooked`, or
-- with a text that is not what the box holds. The typed text is the box's own, never one of these.
function F.Hints(box, hooked)
    local out = {}
    local okT, typed = pcall(box.GetText, box)
    for _, r in ipairs(U.Regions(box)) do
        if not F.Forbidden(r) and F.Kind(r) == "FontString" then
            local ok, t = pcall(r.GetText, r)
            t = ok and U.Plain(t) or nil
            if hooked[r] or (t and t ~= "" and not (okT and t == U.Plain(typed))) then out[#out + 1] = r end
        end
    end
    return out
end

-- spec.prefix: a frame name prefix, or a list of them.
function F.Starts(spec, name)
    local p = spec.prefix
    if type(p) == "string" then return sub(name, 1, #p) == p end
    for _, one in ipairs(type(p) == "table" and p or {}) do
        if sub(name, 1, #one) == one then return true end
    end
    return false
end
