local selfFolder, addon = ...
local Policy = addon.Policy
local installed, wrappers = {}, {}
local frameRecords = {}
local active, enteredWorld = false, false
local hiddenThisSession = 0
local events = CreateFrame("Frame")

-- Per-session feedback only; nothing is printed to chat. The settings panel reads this.
function addon.RecordHidden()
    hiddenThisSession = hiddenThisSession + 1
    if addon.RefreshSessionStatus then addon.RefreshSessionStatus() end
end

function addon.SessionHidden()
    return hiddenThisSession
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

local function stop()
    active = false
    -- Disable every live guard before restoring any chain. Older generations are already disabled.
    for _, item in ipairs(wrappers) do item.token.enabled = false end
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
            return
        end
    else
        item = { frame = frame, generation = 0 }
        frameRecords[frame] = item
        wrappers[#wrappers + 1] = item
    end
    local original = frame.AddMessage
    local token = { enabled = true }
    local function wrapper(self, ...)
        -- Typed messages carry routing IDs in positions 5–7 after text/RGB.
        if token.enabled and active and select(5, ...) == nil and select(6, ...) == nil and select(7, ...) == nil then
            local ok, stack = pcall(debugstack, 2, 40, 0)
            -- Cheap pre-check: stacks with no addon path cannot be attributed or replayed.
            if ok and type(stack) == "string" and stack:find("AddOns/", 1, true) then
                local replay, source = Policy.Scan(stack:gsub("\\", "/"), installed, selfFolder)
                if not replay and Policy.ShouldHide(addon.db, active, source) then
                    addon.RecordHidden()
                    return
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
        addon.ListAddons()
        local epoch
        if type(time) == "function" then
            local ok, value = pcall(time)
            if ok and type(value) == "number" then epoch = value end
        end
        if addon.Chattynator then
            addon.Chattynator.Init({ SessionStart = epoch,
                IsActive = function() return active end,
                IsMuted = function(folder) return installed[folder] == true and not Policy.IsAllowed(addon.db, folder) end,
                NoteHidden = function() addon.RecordHidden() end })
        end
        addon.CreateSettings()
        -- Missing timing support fails open; no permanent chat interception.
        if C_Timer and C_Timer.After and not InCombatLockdown() then
            active = true
            reconcile()
            events:RegisterEvent("PLAYER_ENTERING_WORLD")
            events:RegisterEvent("PLAYER_REGEN_DISABLED")
            C_Timer.After(60, stop)
        else
            stop()
        end
        if addon.Chattynator then pcall(addon.Chattynator.TryRegister) end
    elseif event == "ADDON_LOADED" and addon.db then
        reconcile()
        addon.CreateSettings()
        if addon.Chattynator then pcall(addon.Chattynator.TryRegister) end
    elseif event == "PLAYER_ENTERING_WORLD" and not enteredWorld then
        enteredWorld = true
        reconcile()
        C_Timer.After(15, stop)
        if addon.Chattynator then pcall(addon.Chattynator.TryRegister) end
    elseif event == "PLAYER_REGEN_DISABLED" then
        stop()
    end
end)
addon.events = events
