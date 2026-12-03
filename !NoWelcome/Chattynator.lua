-- Optional adapter for Chattynator's public, non-destructive display-filter API.
local _, addon = ...
local Adapter = {}
addon.Chattynator = Adapter
local context, registered = nil, {}
local marked = setmetatable({}, { __mode = "k" })
local filters, hidden, overflow = 0, 0, 0

local function filter(data)
    -- Validate typed metadata before retained decisions: a changed player/system row must pass.
    if type(data) ~= "table" or context.IsReporting() then return true end
    local info = data.typeInfo
    if type(info) ~= "table" or info.type ~= "ADDON" or info.event ~= "NONE" then return true end
    local source = info.source
    if type(source) ~= "string" or source:sub(1, 1) == "/" or addon.Policy.IsProtectedSource(source) or not context.IsMuted(source) then return true end
    if type(data.timestamp) ~= "number" or type(context.SessionStart) ~= "number" or not (data.timestamp >= context.SessionStart) then return true end
    if marked[data] then return false end
    if not context.IsActive() then return true end
    if hidden >= 4096 then
        overflow = math.min(overflow + 1, 1000000000)
        return true
    end
    marked[data] = true
    hidden = hidden + 1
    return false
end

local function safeFilter(data)
    local ok, accept = pcall(filter, data)
    return not ok or accept == true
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
