local selfFolder, addon = ...
local Policy = addon.Policy
local installed, wrappers = {}, {}
local frameRecords = {}
local active, enteredWorld = false, false
local started, deadline, stopReason, hookCount
local lastOwned, lastReplaced = 0, 0
local rebinds, cappedFrames = 0, 0
addon.Build = "0.1.0-alpha.11"
local events = CreateFrame("Frame")

local function now()
    if type(GetTime) == "function" then
        local ok, value = pcall(GetTime)
        if ok and type(value) == "number" then return value end
    end
end

-- Diagnostics are optional; instrumentation failure must never change chat policy.
local function record(source, hidden, reason, pair, boundary, stack, activation)
    if addon.Diagnostics then pcall(addon.Diagnostics.Record, source, hidden, reason) end
    if pair and active and addon.db.debug == true and not addon.reporting and addon.Diagnostics then
        pcall(addon.Diagnostics.RecordAmbiguity, pair[1], pair[2])
        if reason == "ambiguous" then
            pcall(addon.Diagnostics.RecordAmbiguousOrder, stack, installed, selfFolder, pair)
        end
    end
    if boundary and active and addon.db.debug == true and not addon.reporting and addon.Diagnostics then
        pcall(addon.Diagnostics.RecordBoundary)
    end
    if activation and active and addon.db.debug == true and not addon.reporting and addon.Diagnostics then
        pcall(addon.Diagnostics.RecordActivation, activation)
    end
end

local function ownership()
    local owned, replaced = 0, 0
    for _, item in ipairs(wrappers) do
        if item.frame.AddMessage == item.wrapper then owned = owned + 1 else replaced = replaced + 1 end
    end
    return owned, replaced
end

function addon.GetStatus()
    local count, muted = 0, 0
    for folder in pairs(installed) do
        count = count + 1
        if not Policy.IsAllowed(addon.db, folder) then muted = muted + 1 end
    end
    local current = now()
    local owned, replaced = lastOwned, lastReplaced
    if #wrappers > 0 then owned, replaced = ownership() end
    return { active = active, reason = stopReason or "startup", installed = count, muted = muted,
        owned = owned, replaced = replaced,
        rebinds = rebinds, cappedFrames = cappedFrames,
        hooks = hookCount or 0, elapsed = current and started and math.max(0, current - started),
        deadline = started and deadline and deadline - started }
end

function addon.ListAddons()
    local entries = {}
    if not C_AddOns or not C_AddOns.GetNumAddOns then return entries end
    for index = 1, C_AddOns.GetNumAddOns() do
        local folder, title = C_AddOns.GetAddOnInfo(index)
        if type(folder) == "string" and folder ~= selfFolder and not folder:match("^Blizzard_") then
            installed[folder] = true
            title = type(title) == "string" and title or folder
            -- Addon titles may include WoW color escapes; sort and display plain names.
            title = title:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            entries[#entries + 1] = { folder = folder, title = title }
        end
    end
    table.sort(entries, function(a, b)
        if a.title:lower() == b.title:lower() then return a.folder < b.folder end
        return a.title:lower() < b.title:lower()
    end)
    return entries
end

local function stop(reason)
    if not stopReason then stopReason = reason end
    active = false
    -- Disable every live guard before restoring any chain. Older generations are already disabled.
    for _, item in ipairs(wrappers) do item.token.enabled = false end
    if #wrappers > 0 then lastOwned, lastReplaced = ownership() end
    for _, item in ipairs(wrappers) do
        if item.frame.AddMessage == item.wrapper then item.frame.AddMessage = item.original end
    end
    wrappers = {}
    events:UnregisterEvent("PLAYER_ENTERING_WORLD")
    events:UnregisterEvent("PLAYER_REGEN_DISABLED")
end

local function wrap(frame)
    if not frame or type(frame.AddMessage) ~= "function" then return end
    local item = frameRecords[frame]
    if item and (item.capped or frame.AddMessage == item.wrapper) then return end
    if item then
        item.token.enabled = false
        if item.generation >= 32 then
            item.capped = true
            cappedFrames = cappedFrames + 1
            return
        end
        rebinds = rebinds + 1
    else
        item = { frame = frame, generation = 0 }
        frameRecords[frame] = item
        wrappers[#wrappers + 1] = item
        hookCount = (hookCount or 0) + 1
    end
    local original = frame.AddMessage
    local token = { enabled = true }
    local function wrapper(self, ...)
        -- Typed messages carry routing IDs in positions 5–7 after text/RGB.
        if token.enabled and active and not addon.reporting then
            if select(5, ...) ~= nil or select(6, ...) ~= nil or select(7, ...) ~= nil then
                record(nil, false, "typed")
            else
                local ok, stack = pcall(debugstack, 2, 40, 0)
                if ok then
                    if Policy.IsReplaySource(stack) then
                        record(nil, false, "replayprotected")
                    else
                        local source, reason, pair, boundary, activation = Policy.Source(stack, installed, selfFolder)
                        local hidden = Policy.ShouldHide(addon.db, active, source)
                        record(source, hidden, reason, pair, boundary, stack, activation)
                        if hidden then return end
                    end
                else
                    record(nil, false, "stackerror")
                end
            end
        end
        return original(self, ...)
    end
    frame.AddMessage = wrapper
    item.wrapper, item.original, item.token = wrapper, original, token
    item.generation = item.generation + 1
end

local function reconcile()
    if not active or InCombatLockdown() then return end
    for i = 1, (NUM_CHAT_WINDOWS or 10) do wrap(_G["ChatFrame" .. i]) end
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, event, loaded)
    if event == "ADDON_LOADED" and loaded == selfFolder then
        NoWelcomeDB = Policy.Open(NoWelcomeDB)
        addon.db = NoWelcomeDB
        started = now()
        if started then deadline = started + 60 end
        if addon.Diagnostics then pcall(addon.Diagnostics.Init) end
        addon.ListAddons()
        local epoch
        if type(time) == "function" then
            local ok, value = pcall(time)
            if ok and type(value) == "number" then epoch = value end
        end
        if addon.Chattynator then
            addon.Chattynator.Init({ SessionStart = epoch,
                IsActive = function() return active end,
                IsReporting = function() return addon.reporting == true end,
                IsInstalled = function(folder) return installed[folder] == true end,
                IsMuted = function(folder) return installed[folder] == true and not Policy.IsAllowed(addon.db, folder) end })
        end
        addon.CreateSettings()
        -- Missing timing support fails open; no permanent chat interception.
        if C_Timer and C_Timer.After and not InCombatLockdown() then
            active = true
            reconcile()
            events:RegisterEvent("PLAYER_ENTERING_WORLD")
            events:RegisterEvent("PLAYER_REGEN_DISABLED")
            C_Timer.After(60, function() stop("fallback-timeout") end)
        else
            stop(InCombatLockdown() and "combat-at-load" or "timing-unavailable")
        end
        if addon.Chattynator then pcall(addon.Chattynator.TryRegister) end
    elseif event == "ADDON_LOADED" and addon.db then
        reconcile()
        addon.CreateSettings()
        if addon.Chattynator then pcall(addon.Chattynator.TryRegister) end
    elseif event == "PLAYER_ENTERING_WORLD" and not enteredWorld then
        enteredWorld = true
        reconcile()
        local current = now()
        if current and deadline then deadline = math.min(deadline, current + 15) end
        C_Timer.After(15, function() stop("startup-complete") end)
        if addon.Chattynator then pcall(addon.Chattynator.TryRegister) end
    elseif event == "PLAYER_REGEN_DISABLED" then
        stop("combat")
    end
end)
addon.events = events
