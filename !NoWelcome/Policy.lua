local _, addon = ...
local Policy = {}
addon.Policy = Policy

function Policy.Open(saved)
    local db = type(saved) == "table" and saved or {}
    -- Keep unfamiliar fields; malformed allow choices always fail open.
    if type(db.allowed) ~= "table" then db.allowed = {} end
    if db.schema == nil then db.schema = 1 end
    return db
end

function Policy.IsAllowed(db, folder)
    return db.allowed[folder] ~= false
end

function Policy.SetAllowed(db, folder, allowed)
    if type(folder) == "string" and type(allowed) == "boolean" then
        db.allowed[folder] = allowed
    end
end

-- Chattynator metadata has no originating file, so protect these history sources conservatively.
function Policy.IsProtectedSource(folder)
    return folder == "Leatrix_Plus" or folder == "EnhanceQoLChatSocial" or folder == "BasicChatMods"
end

function Policy.IsReplaySource(stack)
    if type(stack) ~= "string" or #stack > 32768 then return false end
    stack = stack:gsub("\\", "/")
    for path in stack:gmatch("[Ii]nterface/[Aa]dd[Oo]ns/([^\n\r]+)") do
        if path:match("^Leatrix_Plus/") or path:match("^EnhanceQoLChatSocial/ChatIM/ChannelHistory%.lua[:\"]")
            or path:match("^BasicChatMods/gmotd%.lua[:\"]") then return true end
    end
    return false
end

-- Exact installed SDK dispatch frame, not anonymous safecall/OnEvent or a line-number inference.
function Policy.ActivationFrame(line, installed)
    if type(line) ~= "string" or type(installed) ~= "table" then return nil end
    local folder, path = line:match("[Ii]nterface/[Aa]dd[Oo]ns/([^/]+)/(.+)")
    if not folder or installed[folder] ~= true then return nil end
    local relative = path:match("^([^:%]\"]+)")
    if not relative or not relative:match("^[Ll][Ii][Bb][Ss]/AceAddon%-3%.0/AceAddon%-3%.0%.lua$") then return nil end
    local name = line:match(":%d+:%s+in function '([^']+)'%s*$")
        or line:match(':%d+:%s+in function "([^"]+)"%s*$')
    if name == "EnableAddon" or name == "InitializeAddon" then return name end
end

function Policy.Source(stack, installed, selfFolder)
    if type(stack) ~= "string" or #stack > 32768 then return nil, "invalid", nil, false end
    local source, failure, pair, boundary, activation
    stack = stack:gsub("\\", "/")
    for line in stack:gmatch("[^\n\r]+") do
        local native = line:match("^%s*%[C%]:%s+in function '([^']+)'%s*$")
            or line:match('^%s*%[C%]:%s+in function "([^"]+)"%s*$')
        if native == "LoadAddOn" or native == "C_AddOns.LoadAddOn" then boundary = true; break end
        activation = Policy.ActivationFrame(line, installed)
        if activation then break end
        local folder, path
        if not failure then folder, path = line:match("[Ii]nterface/[Aa]dd[Oo]ns/([^/]+)/(.+)") end
        if folder then
            local relative = path:match("^([^:%]\"]+)")
            local infrastructure = relative and (relative:match("^[Ll][Ii][Bb][Ss]/AceConsole%-3%.0/AceConsole%-3%.0%.lua$")
                or relative:match("^[Ll][Ii][Bb][Ss]/AceAddon%-3%.0/AceAddon%-3%.0%.lua$"))
            if not infrastructure and folder ~= selfFolder and not folder:match("^Blizzard_") then
                if not installed[folder] then failure = "uninstalled"
                elseif source and source ~= folder then failure, pair = "ambiguous", { source, folder }
                else source = folder end
            end
        end
    end
    if failure then return nil, failure, pair, boundary == true, activation end
    return source, source and "identified" or "unknown", nil, boundary == true, activation
end

function Policy.ShouldHide(db, active, source)
    return active == true and source ~= nil and not Policy.IsAllowed(db, source)
end
