-- TEMPORARY: remove this module, slash registration and saved debug flag before public release.
local _, addon = ...
local Diagnostics = { reasons = {}, addons = {}, size = 0, omitted = 0, filterRows = {}, filterIndex = {}, filterOverflow = 0,
    ambiguityPairs = {}, ambiguityIndex = {}, ambiguityOverflow = 0, nativeLoadBoundaries = 0,
    sdkEnableBoundaries = 0, sdkInitializeBoundaries = 0 }
addon.Diagnostics = Diagnostics
local reasonNames = { "typed", "unknown", "uninstalled", "invalid", "ambiguous", "stackerror", "replayprotected" }
local function increment(value) return math.min((value or 0) + 1, 1000000000) end
local function safeName(value)
    return tostring(value):gsub("[^%w _!.%-]", ""):sub(1, 64)
end

function Diagnostics.RecordAmbiguousOrder(stack, installed, selfFolder, pair)
    if Diagnostics.ambiguousOrder or not addon.db or addon.db.debug ~= true or addon.reporting then return end
    if type(stack) ~= "string" or #stack > 32768 or type(installed) ~= "table" or type(pair) ~= "table" then return end
    local first, second = pair[1], pair[2]
    if type(first) ~= "string" or type(second) ~= "string" or not installed[first] or not installed[second]
        or first == second or first == selfFolder or second == selfFolder or first:match("^Blizzard_") or second:match("^Blizzard_") then return end
    local label = "P1:" .. safeName(first) .. "+P2:" .. safeName(second)
    local tokens, truncated, used = {}, false, 0
    local budget = 1536 - #label - 80
    for line in stack:gsub("\\", "/"):gmatch("[^\n\r]+") do
        local token = "OTHER"
        local native = line:match("^%s*%[C%]:%s+in function '([^']+)'%s*$")
            or line:match('^%s*%[C%]:%s+in function "([^"]+)"%s*$')
        if native then
            if native == "LoadAddOn" or native == "C_AddOns.LoadAddOn" then token = "C_LOAD_ADDON"
            elseif native == "pcall" then token = "C_PCALL"
            elseif native == "xpcall" then token = "C_XPCALL"
            elseif native == "securecall" or native == "securecallfunction" then token = "C_SECURECALL"
            else token = "C_OTHER" end
        else
            local folder, path = line:match("[Ii]nterface/[Aa]dd[Oo]ns/([^/]+)/(.+)")
            if folder then
                local relative = path:match("^([^:%]\"]+)")
                local activation = addon.Policy.ActivationFrame(line, installed)
                if activation == "EnableAddon" then token = "SDK_ENABLE"
                elseif activation == "InitializeAddon" then token = "SDK_INITIALIZE"
                elseif relative and relative:match("^[Ll][Ii][Bb][Ss]/AceAddon%-3%.0/AceAddon%-3%.0%.lua$") then token = "SDK_ADDON"
                elseif relative and relative:match("^[Ll][Ii][Bb][Ss]/AceConsole%-3%.0/AceConsole%-3%.0%.lua$") then token = "SDK_CONSOLE"
                elseif folder == first then token = "P1"
                elseif folder == second then token = "P2"
                elseif folder == selfFolder then token = "SELF"
                elseif folder:match("^Blizzard_") then token = "BLIZZARD"
                elseif installed[folder] then token = "OTHER:" .. safeName(folder) end
            end
        end
        local size = #token + (#tokens > 0 and 1 or 0)
        if #tokens >= 24 or used + size > budget then truncated = true; break end
        tokens[#tokens + 1], used = token, used + size
    end
    Diagnostics.ambiguousOrder = { label = label, tokens = tokens, truncated = truncated }
end

function Diagnostics.RecordBoundary()
    if not addon.db or addon.db.debug ~= true or addon.reporting then return end
    Diagnostics.nativeLoadBoundaries = increment(Diagnostics.nativeLoadBoundaries)
end

function Diagnostics.RecordActivation(kind)
    if not addon.db or addon.db.debug ~= true or addon.reporting then return end
    if kind == "EnableAddon" then Diagnostics.sdkEnableBoundaries = increment(Diagnostics.sdkEnableBoundaries)
    elseif kind == "InitializeAddon" then Diagnostics.sdkInitializeBoundaries = increment(Diagnostics.sdkInitializeBoundaries) end
end

function Diagnostics.RecordAmbiguity(first, second)
    if not addon.db or addon.db.debug ~= true or addon.reporting then return end
    if type(first) ~= "string" or type(second) ~= "string" then return end
    first, second = safeName(first), safeName(second)
    if second < first then first, second = second, first end
    local key = first .. "+" .. second
    local pair = Diagnostics.ambiguityIndex[key]
    if not pair then
        if #Diagnostics.ambiguityPairs >= 8 then
            Diagnostics.ambiguityOverflow = increment(Diagnostics.ambiguityOverflow)
            return
        end
        pair = { label = key, count = 0 }
        Diagnostics.ambiguityPairs[#Diagnostics.ambiguityPairs + 1] = pair
        Diagnostics.ambiguityIndex[key] = pair
    end
    pair.count = increment(pair.count)
end

local filterReasons = { metadata = true, ["source-special"] = true, protected = true,
    ["source-allowed-or-unknown"] = true, time = true, id = true, retained = true,
    newhidden = true, postwindow = true, capacity = true, collision = true, error = true }

function Diagnostics.RecordFilter(value)
    if not addon.db or addon.db.debug ~= true or addon.reporting then return end
    if not filterReasons[value.reason] then return end
    local key = table.concat({value.result, value.reason, value.kind, value.event, value.source, value.id, value.time, tostring(value.active)}, "\031")
    local row = Diagnostics.filterIndex[key]
    if not row then
        if #Diagnostics.filterRows >= 32 then
            Diagnostics.filterOverflow = increment(Diagnostics.filterOverflow)
            return
        end
        row = {result = value.result, reason = value.reason, kind = value.kind, event = value.event, source = value.source,
            id = value.id, time = value.time, active = value.active, count = 0}
        Diagnostics.filterRows[#Diagnostics.filterRows + 1] = row
        Diagnostics.filterIndex[key] = row
    end
    row.count = increment(row.count)
end

function Diagnostics.Record(source, hidden, reason)
    if not addon.db or addon.db.debug ~= true then return end
    if source then
        local row = Diagnostics.addons[source]
        if not row then
            if Diagnostics.size >= 100 then
                Diagnostics.omitted = increment(Diagnostics.omitted)
                return
            end
            row = { hidden = 0, passed = 0 }
            Diagnostics.addons[source] = row
            Diagnostics.size = Diagnostics.size + 1
        end
        local key = hidden and "hidden" or "passed"
        row[key] = increment(row[key])
    else
        for _, name in ipairs(reasonNames) do
            if reason == name then
                Diagnostics.reasons[name] = increment(Diagnostics.reasons[name])
                return
            end
        end
    end
end

local function write(line)
    local frame = DEFAULT_CHAT_FRAME or ChatFrame1
    if frame and frame.AddMessage then frame:AddMessage("NoWelcome: " .. line) end
end

local function status()
    local state = addon.GetStatus()
    write(string.format("build=%s debug=%s startup=%s reason=%s installed=%d muted=%d hooks-installed=%d owned=%d replaced=%d",
        addon.Build or "unknown", tostring(addon.db.debug == true), state.active and "active" or "stopped",
        state.reason, state.installed, state.muted, state.hooks, state.owned, state.replaced))
    write(string.format("guard-rebinds=%d generation-cap-frames=%d", state.rebinds, state.cappedFrames))
    if state.elapsed then
        write(string.format("elapsed=%.1fs deadline=%.1fs from start", state.elapsed, state.deadline))
    else
        write("timing=unavailable")
    end
    if addon.Chattynator then
        local adapter = addon.Chattynator.GetStatus()
        write(string.format("Chattynator registered=%s filters=%d unique-hidden-rows=%d decision-cap-overflow=%d",
            tostring(adapter.registered), adapter.filters, adapter.hidden, adapter.overflow))
    end
end

local function report()
    status()
    write("Counts are chat-frame calls, not distinct messages; capture only runs during startup while debug is on.")
    local totals = {}
    for _, reason in ipairs(reasonNames) do totals[#totals + 1] = reason .. "=" .. (Diagnostics.reasons[reason] or 0) end
    write(table.concat(totals, " "))
    local names = {}
    for name in pairs(Diagnostics.addons) do names[#names + 1] = name end
    table.sort(names)
    for index = 1, math.min(20, #names) do
        local name = names[index]
        local row = Diagnostics.addons[name]
        write(string.format("addon=%s hidden=%d passed-untyped=%d", safeName(name), row.hidden, row.passed))
    end
    write(string.format("addon-rows-omitted=%d overflow-frame-calls=%d", math.max(0, #names - 20), Diagnostics.omitted))
    write("Chattynator filter evaluations (not unique messages):")
    for _, row in ipairs(Diagnostics.filterRows) do
        local source = (row.source == "/aceconsole" or row.source == "/loadstring") and row.source or safeName(row.source)
        write(string.format("eval=%d result=%s reason=%s type=%s event=%s source=%s id=%s time=%s active=%s",
            row.count, row.result, row.reason, row.kind, row.event, source, row.id, row.time, tostring(row.active)))
    end
    write("filter-evaluation-overflow=" .. Diagnostics.filterOverflow)
    for _, pair in ipairs(Diagnostics.ambiguityPairs) do
        write("ambiguity-source-pair=" .. pair.label .. " count=" .. pair.count)
    end
    write("ambiguity-pair-overflow=" .. Diagnostics.ambiguityOverflow)
    write("native-load-boundary-calls=" .. Diagnostics.nativeLoadBoundaries)
    write(string.format("sdk-activation-boundary-enable=%d initialize=%d", Diagnostics.sdkEnableBoundaries, Diagnostics.sdkInitializeBoundaries))
    if Diagnostics.ambiguousOrder then
        local order = Diagnostics.ambiguousOrder
        write("ambiguity-order-pair=" .. order.label .. " tokens=" .. table.concat(order.tokens, ",") .. " truncated=" .. tostring(order.truncated))
    end
end

function Diagnostics.Init()
    addon.db.debug = addon.db.debug == true
    SLASH_NOWELCOME1 = "/nowelcome"
    SlashCmdList.NOWELCOME = function(input)
        if addon.reporting then return end
        addon.reporting = true
        -- Always clear the bypass, even if a chat replacement rejects our output.
        local ok = pcall(function()
            local command = type(input) == "string" and input:lower():match("^%s*(.-)%s*$") or ""
            if command == "debug on" then
                addon.db.debug = true
                write("Debug on. Captures the rest of this startup window and the next login or reload.")
            elseif command == "debug off" then
                addon.db.debug = false
                write("Debug off. Existing in-memory counts remain available until reload.")
            elseif command == "status" then status()
            elseif command == "report" then report()
            else write("Temporary diagnostics: /nowelcome debug on | debug off | status | report | help") end
        end)
        addon.reporting = false
        return ok
    end
end
