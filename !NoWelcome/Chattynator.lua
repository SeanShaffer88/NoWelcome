-- Optional adapter for Chattynator's public, non-destructive display-filter API.
local selfFolder, addon = ...
local Adapter = {}
addon.Chattynator = Adapter
local context, registered = nil, {}
-- Public filters receive copies. Retain only bounded scalar identities, never chat rows or text.
local marked = {}
local filters, hidden, overflow = 0, 0, 0

local function filter(data)
    -- Validate typed metadata before retained decisions: a changed player/system row must pass.
    if type(data) ~= "table" or context.IsReporting() then return true, "metadata" end
    local info = data.typeInfo
    if type(info) ~= "table" or info.type ~= "ADDON" or info.event ~= "NONE" then return true, "metadata" end
    local source = info.source
    if type(source) ~= "string" then return true, "source-allowed-or-unknown" end
    if source:sub(1, 1) == "/" then return true, "source-special" end
    if addon.Policy.IsProtectedSource(source) then return true, "protected" end
    if not context.IsMuted(source) then return true, "source-allowed-or-unknown" end
    local timestamp, id = data.timestamp, data.id
    if type(timestamp) ~= "number" or timestamp ~= timestamp or timestamp == math.huge or timestamp == -math.huge
        or type(context.SessionStart) ~= "number" or not (timestamp >= context.SessionStart) then return true, "time" end
    if type(id) ~= "string" or #id > 64 or not id:match("^l%d+$") then return true, "id" end
    local decision = marked[id]
    if decision then
        -- ID collisions or changed metadata fail open and never overwrite an earlier decision.
        local collision = decision.source ~= source or decision.timestamp ~= timestamp
        return collision, collision and "collision" or "retained"
    end
    if not context.IsActive() then return true, "postwindow" end
    if hidden >= 4096 then
        overflow = math.min(overflow + 1, 1000000000)
        return true, "capacity"
    end
    marked[id] = { source = source, timestamp = timestamp }
    hidden = hidden + 1
    return false, "newhidden"
end

local function capture(data, reason, accepted)
    if not context or not addon.db or addon.db.debug ~= true or context.IsReporting() or not context.IsActive() or not addon.Diagnostics then return end
    local info = type(data) == "table" and data.typeInfo
    info = type(info) == "table" and info or {}
    local kind = (info.type == "ADDON" or info.type == "SYSTEM" or info.type == "DUMP") and info.type or "OTHER"
    local source = "unknown"
    if info.source == selfFolder then source = "self"
    elseif info.source == "/aceconsole" or info.source == "/loadstring" then source = info.source
    elseif type(info.source) == "string" and context.IsInstalled(info.source) then source = info.source end
    local id = type(data) == "table" and data.id
    local idKind = "invalid"
    if type(id) == "string" and #id <= 64 then
        if id:match("^l%d+$") then idKind = "transient"
        elseif id:sub(1, 1) == "s" then idKind = "saved" end
    end
    local timestamp = type(data) == "table" and data.timestamp
    local timeKind = "invalid"
    if type(timestamp) == "number" and timestamp == timestamp and timestamp ~= math.huge and timestamp ~= -math.huge and type(context.SessionStart) == "number" then
        timeKind = timestamp >= context.SessionStart and "current" or "pre-session"
    end
    addon.Diagnostics.RecordFilter({reason = reason, kind = kind, event = info.event == "NONE" and "NONE" or "OTHER",
        source = source, id = idKind, time = timeKind, active = true, result = accepted and "accept" or "reject"})
end

local function safeFilter(data)
    local ok, accept, reason = pcall(filter, data)
    local accepted = not ok or accept == true
    -- Instrumentation failure must never alter this callback's established accept/reject result.
    pcall(capture, data, ok and reason or "error", accepted)
    return accepted
end

function Adapter.Init(host)
    context = host
end

function Adapter.TryRegister()
    local api = type(Chattynator) == "table" and Chattynator.API
    if not context or type(api) ~= "table" or type(api.AddFilter) ~= "function" or type(api.GetWindowsAndTabs) ~= "function" then return end
    local ok, windows = pcall(api.GetWindowsAndTabs)
    if not ok or type(windows) ~= "table" then return end
    local examined = 0
    for windowIndex = 1, math.min(#windows, 128) do
        local tabs = windows[windowIndex]
        if type(tabs) == "table" then
            for tabIndex = 1, math.min(#tabs, 128) do
                examined = examined + 1
                if examined > 128 or filters >= 128 then return end
                local key = windowIndex .. "_" .. tabIndex
                if not registered[key] then
                    -- Failed registrations remain retryable on the next existing lifecycle event.
                    local added = pcall(api.AddFilter, safeFilter, windowIndex, tabIndex)
                    if added then registered[key], filters = true, filters + 1 end
                end
            end
        end
    end
end

function Adapter.GetStatus()
    return { registered = filters > 0, filters = filters, hidden = hidden, overflow = overflow }
end
