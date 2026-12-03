local selfFolder, addon = ...
local Policy = addon.Policy
local installed, wrappers = {}, {}
local active, enteredWorld = false, false
local events = CreateFrame("Frame")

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
    for _, item in ipairs(wrappers) do
        if item.frame.AddMessage == item.wrapper then item.frame.AddMessage = item.original end
    end
    wrappers = {}
    events:UnregisterEvent("PLAYER_ENTERING_WORLD")
    events:UnregisterEvent("PLAYER_REGEN_DISABLED")
end

local function wrap(frame)
    if not frame or type(frame.AddMessage) ~= "function" then return end
    local original = frame.AddMessage
    local function wrapper(self, ...)
        -- Typed messages carry routing IDs in positions 5–7 after text/RGB.
        if active and select(5, ...) == nil and select(6, ...) == nil and select(7, ...) == nil then
            local ok, stack = pcall(debugstack, 2, 40, 0)
            if ok then
                local source = Policy.Source(stack, installed, selfFolder)
                if Policy.ShouldHide(addon.db, active, source) then return end
            end
        end
        return original(self, ...)
    end
    frame.AddMessage = wrapper
    wrappers[#wrappers + 1] = { frame = frame, wrapper = wrapper, original = original }
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, event, loaded)
    if event == "ADDON_LOADED" and loaded == selfFolder then
        NoWelcomeDB = Policy.Open(NoWelcomeDB)
        addon.db = NoWelcomeDB
        addon.ListAddons()
        addon.CreateSettings()
        -- Missing timing support fails open; no permanent chat interception.
        if C_Timer and C_Timer.After and not InCombatLockdown() then
            active = true
            for i = 1, (NUM_CHAT_WINDOWS or 10) do wrap(_G["ChatFrame" .. i]) end
            events:RegisterEvent("PLAYER_ENTERING_WORLD")
            events:RegisterEvent("PLAYER_REGEN_DISABLED")
            C_Timer.After(60, stop)
        end
    elseif event == "ADDON_LOADED" and addon.db then
        addon.CreateSettings()
    elseif event == "PLAYER_ENTERING_WORLD" and not enteredWorld then
        enteredWorld = true
        C_Timer.After(15, stop)
    elseif event == "PLAYER_REGEN_DISABLED" then
        stop()
    end
end)
addon.events = events
