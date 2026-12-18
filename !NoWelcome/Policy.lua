local _, addon = ...
local Policy = {}
addon.Policy = Policy

function Policy.Open(saved)
    local db = type(saved) == "table" and saved or {}
    -- Keep unfamiliar fields; malformed allow choices always fail open.
    if type(db.allowed) ~= "table" then db.allowed = {} end
    if db.schema == nil then db.schema = 1 end
    db.debug = nil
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

-- History/replay addons whose stored chat must never be treated as a fresh startup notice.
-- Single source for both consumers: folder identity (Chattynator metadata) and the exact
-- stack file paths that replay stored history (native AddMessage attribution).
local PROTECTED_SOURCES = {
    { folder = "Leatrix_Plus", replayPaths = { "^Leatrix_Plus/" } },
    { folder = "EnhanceQoLChatSocial", replayPaths = { "^EnhanceQoLChatSocial/ChatIM/ChannelHistory%.lua[:\"]" } },
    { folder = "BasicChatMods", replayPaths = { "^BasicChatMods/gmotd%.lua[:\"]" } },
}

-- Chattynator metadata has no originating file, so protect these history sources conservatively.
function Policy.IsProtectedSource(folder)
    for _, entry in ipairs(PROTECTED_SOURCES) do
        if folder == entry.folder then return true end
    end
    return false
end

-- One pass over an already slash-normalized stack answers both questions the host needs:
-- whether any frame sits in a protected replay file, and which addon produced the call.
-- Returns replay (boolean), source (folder or nil), reason (Source's second value).
function Policy.Scan(stack, installed, selfFolder)
    if type(stack) ~= "string" or #stack > 32768 then return false, nil, "invalid" end
    local source, failure, stopped
    for line in stack:gmatch("[^\n\r]+") do
        for path in line:gmatch("[Ii]nterface/[Aa]dd[Oo]ns/([^\n\r]+)") do
            for _, entry in ipairs(PROTECTED_SOURCES) do
                for _, pattern in ipairs(entry.replayPaths) do
                    if path:match(pattern) then return true, nil, "replay" end
                end
            end
        end
        -- Replay detection always covered the full stack; source attribution stops at
        -- load/activation boundaries. Past a boundary, only the replay check keeps running.
        if not stopped then
            local native = line:match("^%s*%[C%]:%s+in function '([^']+)'%s*$")
                or line:match('^%s*%[C%]:%s+in function "([^"]+)"%s*$')
            if native == "LoadAddOn" or native == "C_AddOns.LoadAddOn" then stopped = true end
            if not stopped and Policy.ActivationFrame(line, installed) then stopped = true end
        end
        local folder, path
        if not stopped and not failure then folder, path = line:match("[Ii]nterface/[Aa]dd[Oo]ns/([^/]+)/(.+)") end
        if folder then
            local relative = path:match("^([^:%]\"]+)")
            local infrastructure = relative and (relative:match("^[Ll][Ii][Bb][Ss]/AceConsole%-3%.0/AceConsole%-3%.0%.lua$")
                or relative:match("^[Ll][Ii][Bb][Ss]/AceAddon%-3%.0/AceAddon%-3%.0%.lua$"))
            if not infrastructure and folder ~= selfFolder and not folder:match("^Blizzard_") then
                if not installed[folder] then failure = "uninstalled"
                elseif source and source ~= folder then failure = "ambiguous"
                else source = folder end
            end
        end
    end
    if failure then return false, nil, failure end
    return false, source, source and "identified" or "unknown"
end

function Policy.IsReplaySource(stack)
    if type(stack) ~= "string" or #stack > 32768 then return false end
    local replay = Policy.Scan(stack:gsub("\\", "/"), {}, nil)
    return replay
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
    if type(stack) ~= "string" or #stack > 32768 then return nil, "invalid" end
    local _, source, reason = Policy.Scan(stack:gsub("\\", "/"), installed, selfFolder)
    return source, reason
end

function Policy.ShouldHide(db, active, source)
    return active == true and source ~= nil and not Policy.IsAllowed(db, source)
end
