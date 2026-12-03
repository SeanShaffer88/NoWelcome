-- TEMPORARY: remove this module, slash registration and saved debug flag before public release.
local _, addon = ...
local Diagnostics = { reasons = {}, addons = {}, size = 0, omitted = 0, filterRows = {}, filterIndex = {}, filterOverflow = 0,
    ambiguityPairs = {}, ambiguityIndex = {}, ambiguityOverflow = 0, nativeLoadBoundaries = 0 }
addon.Diagnostics = Diagnostics
local reasonNames = { "typed", "unknown", "uninstalled", "invalid", "ambiguous", "stackerror", "replayprotected" }
local function increment(value) return math.min((value or 0) + 1, 1000000000) end
local function safeName(value)
    return tostring(value):gsub("[^%w _!.%-]", ""):sub(1, 64)
end

function Diagnostics.RecordBoundary()
    if not addon.db or addon.db.debug ~= true or addon.reporting then return end
    Diagnostics.nativeLoadBoundaries = increment(Diagnostics.nativeLoadBoundaries)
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
