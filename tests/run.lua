local root = arg[1] or "!NoWelcome"
local checks = 0
local function equal(a, b, label)
    checks = checks + 1
    assert(a == b, (label or "check") .. ": expected " .. tostring(b) .. ", got " .. tostring(a))
end
local function pack(...) return { n = select("#", ...), ... } end
local function boot(saved, combat, chatty, extraNames)
    local addon, frames, timers, output = {}, {}, {}, {}
    local stack, failStack, stackCalls = nil, nil, 0
    local function widget()
        local w = { scripts = {}, registered = {}, shown = true, text = "", checked = false }
        function w:SetScript(k, v) self.scripts[k] = v end
        function w:RegisterEvent(k) self.registered[k] = true end
        function w:UnregisterEvent(k) self.registered[k] = nil end
        function w:Hide() self.shown = false end
        function w:Show() self.shown = true end
        function w:SetText(v) self.text = v end
        function w:GetText() return self.text end
        function w:SetChecked(v) self.checked = v end
        function w:GetChecked() return self.checked end
        function w:ClearFocus() self.focus = false end
        function w:SetHeight(v) self.height = v end
        function w:SetSize(width, height) self.width, self.height = width, height end
        function w:SetWidth(v) self.width = v end
        function w:GetWidth() return self.width or 420 end
        function w:SetWordWrap(value) self.wordWrap = value end
        function w:SetScrollChild(v) self.child = v end
        function w:SetVerticalScroll(v) self.scroll = v end
        function w:CreateFontString() return widget() end
        function w:CreateTexture() return widget() end
        for _, name in ipairs({"SetPoint", "SetJustifyH", "SetAutoFocus", "ClearAllPoints", "SetColorTexture"}) do
            w[name] = function() end
        end
        return w
    end
    local env = setmetatable({}, { __index = _G })
    env._G = env
    env.NoWelcomeDB = saved
    env.SlashCmdList = {}
    env.GetTime = function() return 100 end
    env.time = function() return 1000 end
    env.Chattynator = chatty
    env.NUM_CHAT_WINDOWS = 2
    env.InCombatLockdown = function() return combat == true end
    env.CreateFrame = function(_, _, _, template)
        local w = widget()
        if template == "InterfaceOptionsCheckButtonTemplate" then w.Text = widget() end
        frames[#frames + 1] = w
        return w
    end
    env.C_Timer = { After = function(delay, callback) timers[#timers + 1] = { delay = delay, callback = callback } end }
    env.Settings = {
        RegisterCanvasLayoutCategory = function(panel, name) return { panel = panel, name = name } end,
        RegisterAddOnCategory = function(category) equal(category.name, "NoWelcome", "AddOns category registration") end,
    }
    local names = {{"!NoWelcome", "NoWelcome"}, {"Foo", "|cffffffffFoo|r"}, {"Bar", "Bar"}, {"Blizzard_Test", "Internal"}}
    for i = 1, 25 do names[#names + 1] = {"Extra" .. i, "Extra " .. i} end
    for _, name in ipairs(extraNames or {}) do names[#names + 1] = {name, name} end
    env.C_AddOns = {
        GetNumAddOns = function() return #names end,
        GetAddOnInfo = function(index) return unpack(names[index]) end,
    }
    env.debugstack = function()
        stackCalls = stackCalls + 1
        if failStack then error("no stack") end
        return stack
    end
    for i = 1, 2 do
        env["ChatFrame" .. i] = { AddMessage = function(self, ...)
            output[#output + 1] = pack(...)
            return "forwarded", nil, 7
        end }
    end
    local original = env.ChatFrame1.AddMessage
    for _, file in ipairs({"Policy.lua", "Diagnostics.lua", "Chattynator.lua", "Settings.lua", "Host.lua"}) do
        local chunk = assert(loadfile(root .. "/" .. file))
        setfenv(chunk, env)
        chunk("!NoWelcome", addon)
    end
    local events = addon.events
    local function event(name, ...)
        if events.registered[name] then events.scripts.OnEvent(events, name, ...) end
    end
    event("ADDON_LOADED", "!NoWelcome")
    return {
        addon = addon, env = env, event = event, timers = timers, output = output, original = original,
        stackCalls = function() return stackCalls end,
        stack = function(value, fails) stack, failStack = value, fails end,
        timer = function(delay)
            for _, t in ipairs(timers) do if t.delay == delay then t.callback(); return end end
            error("timer absent " .. delay)
        end,
    }
end

local h = boot({ allowed = { Foo = false, Bar = true, Extra1 = "false" }, unrelated = 42 })
local P = h.addon.Policy
equal(h.env.NoWelcomeDB.unrelated, 42, "preserve saved fields")
equal(P.IsAllowed(h.addon.db, "Foo"), false)
equal(P.IsAllowed(h.addon.db, "Extra1"), true, "malformed choice")
equal(P.IsAllowed(P.Open("broken"), "Foo"), true)
equal(P.IsAllowed(P.Open({allowed = 3}), "Foo"), true)
local installed = { Foo = true, Bar = true }
equal(P.Source("Interface\\AddOns\\Foo\\Core.lua:2", installed, "!NoWelcome"), "Foo")
equal(P.Source("Interface/AddOns/Foo/Core.lua:2\nInterface/AddOns/Foo/Main.lua:9", installed, "!NoWelcome"), "Foo")
equal(P.Source("Interface/AddOns/Foo/Core.lua:2\nInterface/AddOns/Bar/Main.lua:9", installed, "!NoWelcome"), nil)
equal(P.Source("Interface/AddOns/Unknown/Core.lua:2", installed, "!NoWelcome"), nil)
equal(P.Source("Interface/AddOns/!NoWelcome/Host.lua:2\nInterface/AddOns/Blizzard_ChatFrameBase/Shared.lua:1", installed, "!NoWelcome"), nil)
equal(P.Source(false, installed, "!NoWelcome"), nil)
equal(P.Source(string.rep("x", 32769), installed, "!NoWelcome"), nil)
h.stack("Interface/AddOns/Foo/Core.lua:2")
h.env.ChatFrame1:AddMessage("welcome", 1, 1, 1)
equal(#h.output, 0, "mute direct startup")
for position = 5, 7 do
    local values = {"game chat", 1, 1, 1}
    values[position] = 0
    h.env.ChatFrame1:AddMessage(unpack(values, 1, 7))
end
equal(#h.output, 3, "typed game/system messages")
h.stack("Interface/AddOns/Bar/Core.lua:2")
local returns = pack(h.env.ChatFrame1:AddMessage("allowed", nil, .3, nil, nil, nil, nil, "extra", nil))
equal(returns.n, 3, "return arity")
equal(returns[1], "forwarded")
equal(returns[2], nil)
equal(returns[3], 7)
equal(h.output[4].n, 9, "forward argument arity")
equal(h.output[4][3], .3)
equal(h.output[4][8], "extra")
equal(h.output[4][9], nil)
h.stack(nil, true)
h.env.ChatFrame1:AddMessage("unknown")
equal(#h.output, 5, "stack errors fail open")
h.stack("Interface/AddOns/Foo/Core.lua:2\nInterface/AddOns/Bar/Core.lua:3")
h.env.ChatFrame1:AddMessage("ambiguous")
equal(#h.output, 6)
h.event("PLAYER_ENTERING_WORLD", false, true)
h.event("PLAYER_ENTERING_WORLD", false, false)
equal(#h.timers, 2, "one world timer")
h.timer(15)
equal(h.env.ChatFrame1.AddMessage, h.original, "restore original")
h.stack("Interface/AddOns/Foo/Core.lua:2")
h.env.ChatFrame1:AddMessage("after window")
equal(#h.output, 7)
h.timer(60)
equal(h.env.ChatFrame1.AddMessage, h.original, "idempotent stop")

local c = boot({allowed = {Foo = false}})
local inner = c.env.ChatFrame1.AddMessage
local outer = function(self, ...) return inner(self, ...) end
c.env.ChatFrame1.AddMessage = outer
c.event("PLAYER_REGEN_DISABLED")
equal(c.env.ChatFrame1.AddMessage, outer, "preserve other addon wrapper")
c.stack("Interface/AddOns/Foo/Main.lua:1")
c.env.ChatFrame1:AddMessage("combat")
equal(#c.output, 1, "chained wrapper passes after stop")
local fallback = boot({allowed = {Foo = false}})
fallback.timer(60)
equal(fallback.env.ChatFrame1.AddMessage, fallback.original, "fallback timeout")
local combat = boot({allowed = {Foo = false}}, true)
equal(#combat.timers, 0, "no interception if combat at initialization")

local ui = boot()
equal(ui.addon.panel.name, "NoWelcome", "settings panel exists")
ui.addon.panel.scripts.OnShow()
equal(#ui.addon.rows, 27, "all installed third party rows")
equal(ui.addon.rows[1].folder, "Bar", "alphabetical titles")
equal(ui.addon.rows[1]:GetChecked(), true, "allow by default")
ui.addon.rows[1]:SetChecked(false)
ui.addon.rows[1].scripts.OnClick(ui.addon.rows[1])
equal(ui.env.NoWelcomeDB.allowed.Bar, false, "checkbox persists")
ui.addon.search:SetText("Foo")
ui.addon.search.scripts.OnTextChanged()
equal(ui.addon.rows[1].folder, "Foo", "search selects exact row")
equal(ui.addon.rows[2].shown, false, "search hides unused rows")
equal(ui.addon.scroll.scroll, 0, "search resets scroll")
ui.addon.search:SetText("not found")
ui.addon.search.scripts.OnTextChanged()
equal(ui.addon.rows[1].shown, false, "empty results")
ui.addon.search:SetText("")
ui.addon.search.scripts.OnTextChanged()
equal(ui.addon.scroll.child.height, 972, "scroll content exceeds viewport")
equal(ui.addon.counts.text, "27 Addons · 1 Muted", "muted count updates")
equal(ui.addon.showing.text, "Showing 27 of 27", "visible count updates")
ui.addon.scroll.scripts.OnSizeChanged(ui.addon.scroll, 360)
equal(ui.addon.scroll.child.width, 348, "list width follows viewport")
equal(ui.addon.rows[1].Text.wordWrap, false, "long addon titles stay on one line")
equal(ui.addon.rows[1].hint.wordWrap, false, "long folder hints stay on one line")
equal(ui.addon.rows[1].Text.height, 16, "title height fits row")
equal(ui.addon.rows[1].hint.height, 12, "hint height fits row")
local reloaded = boot(ui.env.NoWelcomeDB)
equal(reloaded.addon.Policy.IsAllowed(reloaded.addon.db, "Bar"), false, "choices survive reload")
local bulk = boot({allowed = {Bar = true, Foo = true, Stale = false, ["!NoWelcome"] = false, Blizzard_Test = true}, other = 73})
bulk.addon.panel.scripts.OnShow()
bulk.addon.uncheckAll.scripts.OnClick()
for _, entry in ipairs(bulk.addon.ListAddons()) do
    equal(bulk.env.NoWelcomeDB.allowed[entry.folder], false, "unfiltered uncheck all")
end
equal(bulk.addon.rows[1]:GetChecked(), false, "bulk refresh visible checkbox")
bulk.addon.checkAll.scripts.OnClick()
for _, entry in ipairs(bulk.addon.ListAddons()) do
    equal(bulk.env.NoWelcomeDB.allowed[entry.folder], true, "unfiltered check all")
end
bulk.addon.search:SetText("Foo")
bulk.addon.search.scripts.OnTextChanged()
bulk.addon.uncheckAll.scripts.OnClick()
equal(bulk.addon.search:GetText(), "Foo", "bulk retains query")
equal(bulk.addon.rows[1].folder, "Foo", "filtered row stays selected")
equal(bulk.addon.rows[1]:GetChecked(), false, "filtered uncheck refreshes")
equal(bulk.env.NoWelcomeDB.allowed.Bar, false, "filtered action affects hidden addon")
bulk.addon.checkAll.scripts.OnClick()
equal(bulk.addon.rows[1]:GetChecked(), true, "filtered check refreshes")
equal(bulk.env.NoWelcomeDB.allowed.Bar, true, "filtered check includes hidden addon")
equal(bulk.addon.rows[2].shown, false, "bulk preserves filtered visibility")
equal(bulk.env.NoWelcomeDB.allowed.Stale, false, "bulk preserves stale entries")
equal(bulk.env.NoWelcomeDB.allowed["!NoWelcome"], false, "bulk excludes self")
equal(bulk.env.NoWelcomeDB.allowed.Blizzard_Test, true, "bulk excludes Blizzard")
equal(bulk.env.NoWelcomeDB.other, 73, "bulk preserves unrelated fields")
bulk.addon.uncheckAll.scripts.OnClick()
local bulkReload = boot(bulk.env.NoWelcomeDB)
equal(bulkReload.addon.Policy.IsAllowed(bulkReload.addon.db, "Foo"), false, "bulk choices survive reload")
equal(bulkReload.addon.Policy.IsAllowed(bulkReload.addon.db, "Bar"), false, "hidden bulk choices survive reload")
local diag = boot({allowed = {Foo = false}})
equal(diag.env.NoWelcomeDB.debug, false, "debug defaults off")
equal(diag.env.SLASH_NOWELCOME1, "/nowelcome", "slash registration")
diag.stack("Interface/AddOns/Foo/Main.lua:1")
diag.env.ChatFrame1:AddMessage("private welcome")
equal(#diag.output, 0, "default-off suppression unchanged")
equal(diag.addon.Diagnostics.size, 0, "default off captures nothing")
diag.env.SlashCmdList.NOWELCOME("debug on")
equal(diag.env.NoWelcomeDB.debug, true, "debug on persists")
local outputBefore = #diag.output
diag.env.ChatFrame1:AddMessage("private welcome")
equal(#diag.output, outputBefore, "debug-on suppression unchanged")
equal(diag.addon.Diagnostics.addons.Foo.hidden, 1)
diag.stack("Interface/AddOns/Bar/Main.lua:1")
diag.env.ChatFrame1:AddMessage("private passed notice")
equal(diag.addon.Diagnostics.addons.Bar.passed, 1)
diag.stack("Interface/AddOns/Foo/Main.lua:1\nInterface/AddOns/Bar/Main.lua:2")
diag.env.ChatFrame1:AddMessage("private ambiguous notice")
equal(diag.addon.Diagnostics.reasons.ambiguous, 1)
diag.stack(".../Foo/Abbreviated.lua:1")
diag.env.ChatFrame1:AddMessage("private unknown notice")
equal(diag.addon.Diagnostics.reasons.unknown, 1)
diag.stack(nil, true)
diag.env.ChatFrame1:AddMessage("private stack error")
equal(diag.addon.Diagnostics.reasons.stackerror, 1)
local calls = diag.stackCalls()
diag.env.ChatFrame1:AddMessage("private player chat", 1, 1, 1, 1)
equal(diag.stackCalls(), calls, "typed messages never attributed")
equal(diag.addon.Diagnostics.reasons.typed, 1)
local captured = diag.addon.Diagnostics.addons.Foo.hidden
local reportStart = #diag.output
diag.env.SlashCmdList.NOWELCOME("report")
equal(diag.addon.Diagnostics.addons.Foo.hidden, captured, "self report bypasses capture")
equal(diag.addon.reporting, false, "report bypass reset")
for index = reportStart + 1, #diag.output do
    equal(diag.output[index][1]:find("private", 1, true), nil, "reports exclude message text")
    equal(diag.output[index][1]:find("Interface/", 1, true), nil, "reports exclude paths")
end
for index = reportStart + 1, #diag.output do print("DIAGNOSTIC FIXTURE: " .. diag.output[index][1]) end
diag.env.SlashCmdList.NOWELCOME("debug off")
equal(diag.env.NoWelcomeDB.debug, false, "debug off persists")
diag.stack("Interface/AddOns/Foo/Main.lua:1")
diag.env.ChatFrame1:AddMessage("private off notice")
equal(diag.addon.Diagnostics.addons.Foo.hidden, captured, "off stops capture, keeps report")
equal(#diag.timers, 1, "no diagnostic timers")
equal(diag.addon.GetStatus().hooks, 2, "no diagnostic hooks")
diag.event("PLAYER_ENTERING_WORLD")
diag.timer(15)
diag.timer(60)
equal(diag.addon.GetStatus().reason, "startup-complete", "first stop reason stable")
diag.env.SlashCmdList.NOWELCOME("status")
local debugReload = boot({allowed = {}, debug = true})
equal(debugReload.env.NoWelcomeDB.debug, true, "debug survives reload")
equal(debugReload.addon.Diagnostics.size, 0, "stats do not persist")
debugReload.env.GetTime = nil
equal(debugReload.addon.GetStatus().elapsed, nil, "missing clock supported")
for i = 1, 110 do debugReload.addon.Diagnostics.Record("Addon" .. i .. "|Hbad|h\n", false, "identified") end
equal(debugReload.addon.Diagnostics.size, 100, "addon counter cardinality capped")
equal(debugReload.addon.Diagnostics.omitted, 10, "overflow aggregate")
local boundedStart = #debugReload.output
debugReload.env.SlashCmdList.NOWELCOME("report")
equal(#debugReload.output - boundedStart <= 61, true, "report output bounded")
for index = boundedStart + 1, #debugReload.output do
    equal(debugReload.output[index][1]:find("|", 1, true), nil, "addon labels remove chat escapes")
    equal(debugReload.output[index][1]:find("\n", 1, true), nil, "addon labels remove controls")
end
local faulty = boot({allowed = {Foo = false}, debug = true})
faulty.addon.Diagnostics.Record = function() error("instrumentation failure") end
faulty.stack("Interface/AddOns/Foo/Main.lua:1")
faulty.env.ChatFrame1:AddMessage("hidden despite diagnostics failure")
equal(#faulty.output, 0, "capture failure cannot change suppression")
faulty.stack("Interface/AddOns/Bar/Main.lua:1")
faulty.env.ChatFrame1:AddMessage("passed despite diagnostics failure")
equal(#faulty.output, 1, "capture failure cannot change forwarding")
faulty.env.DEFAULT_CHAT_FRAME = { AddMessage = function() error("chat replacement failed") end }
equal(faulty.env.SlashCmdList.NOWELCOME("report"), false, "report output failure contained")
equal(faulty.addon.reporting, false, "report output failure resets bypass")
faulty.env.DEFAULT_CHAT_FRAME = nil
faulty.stack("Interface/AddOns/Foo/Main.lua:1")
faulty.env.ChatFrame1:AddMessage("still hidden after reporting failure")
equal(#faulty.output, 1, "filter remains active after report failure")
local function chattyFixture(windows)
    local api, callbacks = {}, {}
    local state = { API = api, callbacks = callbacks, failAdd = false, failWindows = false }
    api.GetWindowsAndTabs = function()
        if state.failWindows then error("API not ready") end
        return windows or {{"General", "Other"}}
    end
    api.AddFilter = function(callback, windowIndex, tabIndex)
        if state.failAdd then error("registration not ready") end
        callbacks[windowIndex .. "_" .. tabIndex] = callback
    end
    return state
end
local transientID = 0
local function addonRow(source, timestamp, kind, event)
    transientID = transientID + 1
    return {id = "l" .. transientID, text = "private addon text", timestamp = timestamp or 1000,
        typeInfo = {type = kind or "ADDON", event = event or "NONE", source = source}}
end
local function copyRow(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, field in pairs(value) do copy[key] = copyRow(field) end
    return copy
end
local chatty = chattyFixture()
local adapted = boot({allowed = {Foo = false, Extra1 = false}}, false, chatty)
local filter = chatty.callbacks["1_1"]
equal(type(filter), "function", "Chatty public filter registered")
equal(adapted.addon.Chattynator.GetStatus().filters, 2, "one filter per tab")
local raw = addonRow("Foo")
local native = adapted.env.ChatFrame1.AddMessage
local accepted
adapted.env.ChatFrame1.AddMessage = function(self, ...)
    native(self, ...)
    -- Reproduce secure posthook behavior: it executes despite an early native return.
    accepted = filter(raw)
end
adapted.stack("Interface/AddOns/Foo/Main.lua:1")
adapted.env.ChatFrame1:AddMessage("private addon text")
equal(#adapted.output, 0, "native path suppresses original")
equal(accepted, false, "Chatty posthook display independently filtered")
equal(raw.text, "private addon text", "adapter does not mutate backing data")
equal(chatty.callbacks["1_2"](raw), false, "same row filtered across tabs")
equal(adapted.addon.Chattynator.GetStatus().hidden, 1, "unique rows not frame calls")
equal(filter(addonRow("Foo", 999)), true, "prior session history preserved")
equal(filter(addonRow("Bar")), true, "allowed addon passes")
equal(filter(addonRow("Unknown")), true, "unknown source passes")
equal(filter(addonRow("/aceconsole")), true, "shared AceConsole source passes")
equal(filter(addonRow("/loadstring")), true, "loadstring source passes")
equal(filter(addonRow("!NoWelcome")), true, "self source passes")
equal(filter(addonRow("Blizzard_Test")), true, "Blizzard source passes")
equal(filter(addonRow("Foo", 1000, "SYSTEM")), true, "system rows pass")
equal(filter(addonRow("Foo", 1000, "CHAT")), true, "player rows pass")
equal(filter(addonRow("Foo", 1000, "ADDON", "CHAT_MSG_SAY")), true, "typed events pass")
equal(filter({id = "l900000", timestamp = "invalid", typeInfo = raw.typeInfo}), true, "malformed timestamp passes")
equal(filter(false), true, "malformed raw row passes")
equal(filter({id = "l900001", timestamp = 1000}), true, "missing metadata passes")
-- Match installed Chattynator Display/Main.lua: every public callback gets a fresh CopyTable(data).
local function rendererFilter(data) return filter(copyRow(data)) end
for index = 1, 8 do equal(rendererFilter(raw), false, "cloned render rows retain one decision") end
equal(adapted.addon.Chattynator.GetStatus().hidden, 1, "clones do not inflate unique hidden IDs")
local collision = copyRow(raw)
collision.timestamp = 1001
equal(rendererFilter(collision), true, "same ID changed timestamp fails open")
collision = copyRow(raw)
collision.typeInfo.source = "Extra1"
equal(rendererFilter(collision), true, "same ID different muted source fails open")
equal(rendererFilter(raw), false, "collision never overwrites original decision")
for _, badID in ipairs({"s100_1", "l", "L1", "l1suffix", "l-1", "l1\n", string.rep("l", 65), "l" .. string.rep("1", 64), false, 42, {}}) do
    local malformed = addonRow("Foo")
    malformed.id = badID
    equal(rendererFilter(malformed), true, "saved or malformed ID passes")
end
local missingID = addonRow("Foo")
missingID.id = nil
equal(rendererFilter(missingID), true, "missing ID passes")
for _, badTime in ipairs({0/0, math.huge, -math.huge}) do
    local malformed = addonRow("Foo")
    malformed.timestamp = badTime
    equal(rendererFilter(malformed), true, "nonfinite timestamp passes")
end
adapted.event("ADDON_LOADED", "Chattynator")
equal(adapted.addon.Chattynator.GetStatus().filters, 2, "registration deduplicated")
equal(#adapted.timers, 1, "adapter adds no timer")
equal(adapted.addon.GetStatus().hooks, 2, "adapter adds no native hook")
adapted.event("PLAYER_ENTERING_WORLD")
adapted.timer(15)
equal(filter(raw), false, "retained startup decision survives redraw after stop")
equal(rendererFilter(raw), false, "fresh cloned redraw stays hidden after stop")
local exported = {}
-- CopyChat.lua passes raw rows through the same renderer filter before including text.
for _, row in ipairs({raw, copyRow(raw)}) do
    if rendererFilter(row) then exported[#exported + 1] = row.text end
end
equal(#exported, 0, "copy window cannot resurrect retained hidden IDs")
equal(adapted.addon.Chattynator.GetStatus().hidden, 1, "post-stop clones remain deduplicated")
equal(filter(addonRow("Foo")), true, "new post-startup row passes")
raw.typeInfo.type = "SYSTEM"
equal(rendererFilter(raw), true, "typed guard precedes retained ID decision")
raw.typeInfo.type = "ADDON"
local late = boot({allowed = {Foo = false}})
equal(late.addon.Chattynator.GetStatus().registered, false, "absent optional addon untouched")
local retry = chattyFixture()
retry.failWindows = true
late.env.Chattynator = retry
late.event("ADDON_LOADED", "Chattynator")
equal(late.addon.Chattynator.GetStatus().filters, 0, "unready enumeration retryable")
retry.failWindows, retry.failAdd = false, true
late.event("ADDON_LOADED", "Other")
equal(late.addon.Chattynator.GetStatus().filters, 0, "failed AddFilter not marked registered")
retry.failAdd = false
late.event("PLAYER_ENTERING_WORLD")
equal(late.addon.Chattynator.GetStatus().filters, 2, "first world entry retries readiness")
local cappedApi = chattyFixture({{}})
local manyTabs = {}
for index = 1, 150 do manyTabs[index] = "Tab" .. index end
cappedApi.API.GetWindowsAndTabs = function() return {manyTabs} end
local capped = boot({allowed = {Foo = false}}, false, cappedApi)
equal(capped.addon.Chattynator.GetStatus().filters, 128, "filter pairs capped")
local cappedFilter = cappedApi.callbacks["1_1"]
local weak = setmetatable({}, {__mode = "v"})
do
    local transient = addonRow("Foo")
    weak[1] = transient
    equal(cappedFilter(transient), false)
end
collectgarbage("collect")
equal(weak[1], nil, "scalar ID decisions do not retain raw rows or payload tables")
for index = 1, 4095 do cappedFilter(addonRow("Foo")) end
equal(capped.addon.Chattynator.GetStatus().hidden, 4096, "unique decision count capped")
equal(cappedFilter(addonRow("Foo")), true, "decision overflow fails open")
equal(capped.addon.Chattynator.GetStatus().overflow, 1)
late.addon.Policy.IsAllowed = function() error("policy unavailable") end
equal(retry.callbacks["1_1"](addonRow("Foo")), true, "adapter callback errors fail open")
equal(P.IsReplaySource("Interface/AddOns/EnhanceQoLChatSocial/ChatIM/ChannelHistory.lua:2009"), true)
equal(P.IsReplaySource("Interface\\AddOns\\BasicChatMods\\gmotd.lua:19"), true)
equal(P.IsReplaySource("Interface/AddOns/Leatrix_Plus/Leatrix_Plus.lua:13735"), true)
equal(P.IsReplaySource("Interface/AddOns/BasicChatMods/Other.lua:19"), false, "other Basic paths not exempt")
equal(P.IsReplaySource("Interface/AddOns/EnhanceQoLChatSocial/Other.lua:1"), false, "other EQOL paths not exempt")
equal(P.IsReplaySource("Interface/AddOns/BasicChatMods/gmotd.luaExtra:19"), false, "replay filename exact")
equal(P.Source("Interface/AddOns/Foo/Core.lua:2\nInterface/AddOns/Prat-3.0/addon/addon.lua:750", {Foo = true, ["Prat-3.0"] = true}, "!NoWelcome"), nil, "Prat cross-addon ambiguity remains fail open")
local protectedNames = {"Leatrix_Plus", "EnhanceQoLChatSocial", "BasicChatMods"}
local replayChatty = chattyFixture()
local replay = boot({allowed = {Leatrix_Plus = false, EnhanceQoLChatSocial = false, BasicChatMods = false}, debug = true}, false, replayChatty, protectedNames)
for _, path in ipairs({"Leatrix_Plus/Leatrix_Plus.lua:13735", "EnhanceQoLChatSocial/ChatIM/ChannelHistory.lua:2009", "BasicChatMods/gmotd.lua:19"}) do
    replay.stack("Interface/AddOns/" .. path)
    replay.env.ChatFrame1:AddMessage("historical player chat or game MOTD")
end
equal(#replay.output, 3, "known replay/game sources preserved when muted")
equal(replay.addon.Diagnostics.reasons.replayprotected, 3, "protected replay reason counted")
for _, name in ipairs(protectedNames) do
    equal(replayChatty.callbacks["1_1"](addonRow(name)), true, "metadata-only protected chat source passes")
end
replay.stack("Interface/AddOns/BasicChatMods/Other.lua:1")
replay.env.ChatFrame1:AddMessage("unprotected own startup notice")
equal(#replay.output, 3, "Basic own notices outside replay file still follow native choice")
local history = {}
local backFill = function(value) history[#history + 1] = value end
replay.env.ChatFrame1.BackFillMessage = backFill
replay.env.ChatFrame1.historyBuffer = {PushBack = backFill, PushFront = backFill}
backFill("old Prat scrollback")
replay.env.ChatFrame1.historyBuffer.PushFront("old Basic buffer history")
equal(replay.env.ChatFrame1.BackFillMessage, backFill, "Prat backfill remains unhooked")
equal(#history, 2, "direct history buffer operations remain intact")
local forwarding = boot({allowed = {Foo = true}})
local innerForward = forwarding.env.ChatFrame1.AddMessage
local postprocessed = 0
forwarding.env.ChatFrame1.AddMessage = function(self, ...)
    local value = innerForward(self, ...)
    postprocessed = postprocessed + 1
    return value
end
forwarding.stack("Interface/AddOns/Foo/Core.lua:2")
forwarding.env.ChatFrame1:AddMessage("allowed forwarded notice")
equal(#forwarding.output, 1, "representative Prat forwarding preserves allowed output")
equal(postprocessed, 1, "representative Basic postprocessor still executes")
local offApi = chattyFixture()
local offEval = boot({allowed = {Foo = false}}, false, offApi)
equal(offApi.callbacks["1_1"](addonRow("Foo")), false, "debug off rejection unchanged")
equal(#offEval.addon.Diagnostics.filterRows, 0, "default off records no filter evaluations")
local evalApi = chattyFixture()
local eval = boot({allowed = {Foo = false}, debug = true}, false, evalApi)
local evaluate = evalApi.callbacks["1_1"]
local evalRow = addonRow("Foo")
equal(evaluate(evalRow), false, "debug on rejection unchanged")
equal(evaluate(copyRow(evalRow)), false, "debug on retained rejection unchanged")
equal(eval.addon.Diagnostics.filterRows[1].reason, "newhidden")
equal(eval.addon.Diagnostics.filterRows[1].result, "reject", "established rejected result recorded")
equal(eval.addon.Diagnostics.filterRows[2].reason, "retained")
local ace = addonRow("/aceconsole")
equal(evaluate(ace), true, "shared Ace source remains allowed")
local system = addonRow("Foo", 1000, "SYSTEM")
equal(evaluate(system), true, "SYSTEM remains allowed")
local unknown = addonRow("C:/private|Hbad\nsecret-payload")
equal(evaluate(unknown), true, "unknown source remains allowed")
equal(eval.addon.Diagnostics.filterRows[3].source, "/aceconsole", "special source category")
equal(eval.addon.Diagnostics.filterRows[3].reason, "source-special")
equal(eval.addon.Diagnostics.filterRows[3].result, "accept", "established accepted result recorded")
equal(eval.addon.Diagnostics.filterRows[4].kind, "SYSTEM", "SYSTEM type category")
equal(eval.addon.Diagnostics.filterRows[4].reason, "metadata")
equal(eval.addon.Diagnostics.filterRows[5].source, "unknown", "unknown source string not retained")
equal(eval.addon.Diagnostics.filterRows[1].source, "Foo", "exact installed source category")
equal(eval.addon.Diagnostics.filterRows[1].id, "transient", "only ID category retained")
equal(eval.addon.Diagnostics.filterRows[1].time, "current")
local beforeReport = #eval.addon.Diagnostics.filterRows
eval.env.DEFAULT_CHAT_FRAME = {AddMessage = function() evaluate(addonRow("/aceconsole")) end}
eval.env.SlashCmdList.NOWELCOME("report")
equal(#eval.addon.Diagnostics.filterRows, beforeReport, "own report produces no filter evaluation rows")
equal(eval.addon.Diagnostics.filterRows[3].count, 1, "own report does not increment existing evaluation count")
eval.env.DEFAULT_CHAT_FRAME = nil
local savedRecord = eval.addon.Diagnostics.RecordFilter
eval.addon.Diagnostics.RecordFilter = function() error("diagnostic write failed") end
equal(evaluate(addonRow("Foo")), false, "instrumentation error cannot change rejection")
equal(evaluate(addonRow("Bar")), true, "instrumentation error cannot change acceptance")
eval.addon.Diagnostics.RecordFilter = savedRecord
local originalPolicy = eval.addon.Policy.IsAllowed
eval.addon.Policy.IsAllowed = function() error("policy failed") end
equal(evaluate(addonRow("Foo")), true, "filter error still fails open")
equal(eval.addon.Diagnostics.filterRows[#eval.addon.Diagnostics.filterRows].reason, "error", "filter error reason captured")
eval.addon.Policy.IsAllowed = originalPolicy
local reasonOutput = #eval.output
eval.env.SlashCmdList.NOWELCOME("report")
for index = reasonOutput + 1, #eval.output do
    local line = eval.output[index][1]
    equal(line:find("secret-payload", 1, true), nil, "unknown source contents never printed")
    equal(line:find("C:/private", 1, true), nil, "unknown path never printed")
    if line:find("eval=", 1, true) then print("FILTER DIAGNOSTIC FIXTURE: " .. line) end
end
local savedNative = eval.env.ChatFrame1.AddMessage
eval.addon.Diagnostics.filterRows[3].count = 1000000000
evaluate(ace)
equal(eval.addon.Diagnostics.filterRows[3].count, 1000000000, "evaluation counters saturate at bound")
eval.env.ChatFrame1.AddMessage = function(self, ...) return savedNative(self, ...) end
equal(eval.addon.GetStatus().owned, 1, "current native ownership count")
equal(eval.addon.GetStatus().replaced, 1, "current native replacement count")
eval.event("PLAYER_ENTERING_WORLD")
eval.timer(15)
local stoppedRows = #eval.addon.Diagnostics.filterRows
evaluate(addonRow("Foo"))
equal(#eval.addon.Diagnostics.filterRows, stoppedRows, "no evaluation rows after startup")
equal(eval.addon.GetStatus().owned, 2, "first world reconciliation restores outer ownership before stop")
equal(eval.addon.GetStatus().replaced, 0, "stop preserves reconciled replacement snapshot")
eval.timer(60)
equal(eval.addon.GetStatus().owned, 2, "fallback preserves first owned snapshot")
equal(eval.addon.GetStatus().replaced, 0, "fallback preserves first replaced snapshot")
equal(eval.addon.Build, "0.1.0-alpha.11", "status build identifies test artifact")
local boundApi = chattyFixture()
local boundedEval = boot({debug = true}, false, boundApi)
local boundFilter = boundApi.callbacks["1_1"]
for _, entry in ipairs(boundedEval.addon.ListAddons()) do
    boundFilter(addonRow(entry.folder))
    boundFilter(addonRow(entry.folder, 1000, "SYSTEM"))
end
equal(#boundedEval.addon.Diagnostics.filterRows, 32, "filter evaluation row cardinality capped")
equal(boundedEval.addon.Diagnostics.filterOverflow > 0, true, "excess evaluation categories counted")
local outputStart = #boundedEval.output
boundedEval.env.SlashCmdList.NOWELCOME("report")
equal(#boundedEval.output - outputStart <= 61, true, "full filter report remains bounded")
for index = outputStart + 1, #boundedEval.output do
    local line = boundedEval.output[index][1]
    equal(line:find("private", 1, true), nil, "report contains no chat text")
    equal(line:find("secret-payload", 1, true), nil, "report contains no unknown source contents")
    equal(line:find("|", 1, true), nil, "report strips chat escape syntax")
end
local printers = {Host = true, ZSBT = true, Other = true}
local printerPath = "Interface/AddOns/Host/Libs/AceConsole-3.0/AceConsole-3.0.lua:33"
local producerPath = "Interface/AddOns/ZSBT/Core/Init.lua:2034"
equal(P.Source(printerPath .. "\n" .. producerPath, printers, "!NoWelcome"), "ZSBT", "pure printer host is not producer")
equal(P.Source(printerPath, printers, "!NoWelcome"), nil, "printer alone stays unknown")
equal(P.Source(printerPath .. "\n" .. producerPath .. "\nInterface/AddOns/Other/Main.lua:1", printers, "!NoWelcome"), nil, "two actual producers remain ambiguous")
equal(P.Source("Interface\\AddOns\\Host\\LIBS\\AceConsole-3.0\\AceConsole-3.0.lua:50\n" .. producerPath, printers, "!NoWelcome"), "ZSBT", "printer Libs case and separators normalize")
equal(P.Source("[string \"Interface/AddOns/Host/Libs/AceConsole-3.0/AceConsole-3.0.lua\"]:33\n" .. producerPath, printers, "!NoWelcome"), "ZSBT", "quoted Lua stack path")
equal(P.Source("Interface/AddOns/Host/Libs/AceConsole-3.0/AceConsole-3.0.luaExtra:33\n" .. producerPath, printers, "!NoWelcome"), nil, "near-match filename remains a real source")
equal(P.Source("Interface/AddOns/Host/Libs/Other/Other.lua:33\n" .. producerPath, printers, "!NoWelcome"), nil, "other library paths never skipped")
local dispatcherPath = "Interface/AddOns/Other/Libs/AceAddon-3.0/AceAddon-3.0.lua:497"
equal(P.Source(dispatcherPath .. "\n" .. printerPath .. "\n" .. producerPath, printers, "!NoWelcome"), "ZSBT", "SDK host dispatch does not become producer")
equal(P.Source(dispatcherPath, printers, "!NoWelcome"), nil, "SDK dispatcher alone stays unknown")
equal(P.Source(dispatcherPath .. "\n" .. producerPath .. "\nInterface/AddOns/Host/Main.lua:1", printers, "!NoWelcome"), nil, "SDK skip preserves actual producer ambiguity")
equal(P.Source("Interface/AddOns/Other/LIBS/AceAddon-3.0/AceAddon-3.0.lua:497\n" .. producerPath, printers, "!NoWelcome"), "ZSBT", "SDK Libs case handled")
equal(P.Source("Interface/AddOns/Other/Libs/AceAddon-3.0/AceAddon-3.0.luaExtra:497\n" .. producerPath, printers, "!NoWelcome"), nil, "SDK near-match filename remains counted")
local guard = boot({allowed = {Foo = false}, debug = true})
local initialGuard = guard.env.ChatFrame1.AddMessage
local posthookCalls = 0
local foreignChain = function(self, ...)
    local results = pack(initialGuard(self, ...))
    posthookCalls = posthookCalls + 1
    return unpack(results, 1, results.n)
end
guard.env.ChatFrame1.AddMessage = foreignChain
guard.stack("Interface/AddOns/Foo/Main.lua:1")
guard.env.ChatFrame1:AddMessage("muted before reconcile")
equal(posthookCalls, 1, "late secure posthook runs despite initial inner rejection")
equal(#guard.output, 0)
guard.event("ADDON_LOADED", "Chattynator")
equal(guard.addon.GetStatus().rebinds, 1, "late replacement reconciled on existing addon event")
local outerGuard = guard.env.ChatFrame1.AddMessage
guard.env.ChatFrame1:AddMessage("muted after reconcile")
equal(posthookCalls, 1, "new outer rejection prevents foreign posthook entirely")
equal(guard.addon.Diagnostics.addons.Foo.hidden, 2, "one native diagnostic decision per call")
guard.event("ADDON_LOADED", "AnotherAddon")
equal(guard.env.ChatFrame1.AddMessage, outerGuard, "unchanged outer owner is not wrapped again")
equal(guard.addon.GetStatus().rebinds, 1)
guard.stack("Interface/AddOns/Bar/Main.lua:1")
local stackBefore = guard.stackCalls()
local forwarded = pack(guard.env.ChatFrame1:AddMessage("allowed", nil, .2, nil, nil, nil, nil, "extra", nil))
equal(guard.stackCalls() - stackBefore, 1, "older generations skip debugstack")
equal(guard.addon.Diagnostics.addons.Bar.passed, 1, "older generations do not double count allowed calls")
equal(forwarded.n, 3, "outer chain return arity")
equal(forwarded[1], "forwarded")
equal(forwarded[2], nil)
equal(forwarded[3], 7)
equal(guard.output[1].n, 9, "outer chain nil argument arity")
equal(guard.output[1][8], "extra")
stackBefore = guard.stackCalls()
guard.env.ChatFrame1:AddMessage("typed player chat", 1, 1, 1, 1)
equal(guard.stackCalls(), stackBefore, "typed chain never attributed")
equal(guard.addon.Diagnostics.reasons.typed, 1, "typed only counted by current guard")
guard.stack("Interface/AddOns/Leatrix_Plus/Leatrix_Plus.lua:13735")
guard.env.ChatFrame1:AddMessage("protected history")
equal(guard.addon.Diagnostics.reasons.replayprotected, 1, "outer guard preserves replay safety")
guard.event("PLAYER_ENTERING_WORLD")
equal(#guard.timers, 2, "reconciliation adds no timer")
guard.timer(15)
equal(guard.env.ChatFrame1.AddMessage, foreignChain, "stop restores latest captured foreign chain")
guard.stack("Interface/AddOns/Foo/Main.lua:1")
guard.env.ChatFrame1:AddMessage("after stop")
equal(#guard.output, 4, "restored chain passes after stop")
local firstWorld = boot({allowed = {Foo = false}})
local firstInner = firstWorld.env.ChatFrame1.AddMessage
local firstForeign = function(self, ...) return firstInner(self, ...) end
firstWorld.env.ChatFrame1.AddMessage = firstForeign
firstWorld.event("PLAYER_ENTERING_WORLD")
equal(firstWorld.addon.GetStatus().rebinds, 1, "first world entry retries native ownership")
local newest = function() return "newest" end
firstWorld.env.ChatFrame1.AddMessage = newest
firstWorld.timer(15)
equal(firstWorld.env.ChatFrame1.AddMessage, newest, "stop never overwrites newer foreign owner")
local capGuard = boot({allowed = {Foo = false}, debug = true})
for index = 1, 32 do
    local previous = capGuard.env.ChatFrame1.AddMessage
    capGuard.env.ChatFrame1.AddMessage = function(self, ...) return previous(self, ...) end
    capGuard.event("ADDON_LOADED", "Foreign" .. index)
end
equal(capGuard.addon.GetStatus().rebinds, 31, "32 generations include initial guard")
equal(capGuard.addon.GetStatus().cappedFrames, 1, "generation cap reported once per frame")
capGuard.stack("Interface/AddOns/Foo/Main.lua:1")
stackBefore = capGuard.stackCalls()
capGuard.env.ChatFrame1:AddMessage("cap fails open")
equal(#capGuard.output, 1, "cap disables all existing frame guard generations")
equal(capGuard.stackCalls(), stackBefore, "capped old generations do not attribute")
capGuard.event("ADDON_LOADED", "AfterCap")
equal(capGuard.addon.GetStatus().cappedFrames, 1, "cap diagnostic remains bounded")
local combatGuard = boot({allowed = {Foo = false}})
local combatInner = combatGuard.env.ChatFrame1.AddMessage
local combatForeign = function(self, ...) return combatInner(self, ...) end
combatGuard.env.ChatFrame1.AddMessage = combatForeign
combatGuard.env.InCombatLockdown = function() return true end
combatGuard.event("ADDON_LOADED", "LateInCombat")
equal(combatGuard.env.ChatFrame1.AddMessage, combatForeign, "no wrapper edits in combat")
equal(combatGuard.addon.GetStatus().rebinds, 0, "combat blocks reconciliation")
combatGuard.event("PLAYER_REGEN_DISABLED")
equal(combatGuard.env.ChatFrame1.AddMessage, combatForeign, "combat stop preserves foreign current method")
local sourceOne, reasonOne, pairOne = P.Source("Interface/AddOns/Foo/Main.lua:1\nInterface/AddOns/Bar/Main.lua:2", installed, "!NoWelcome")
equal(sourceOne, nil, "ambiguous first return unchanged")
equal(reasonOne, "ambiguous", "ambiguous second return unchanged")
equal(pairOne[1], "Foo", "pair only contains validated producer folders")
equal(pairOne[2], "Bar")
local _, _, unknownPair = P.Source("Interface/AddOns/Unknown/Main.lua:1\nInterface/AddOns/Foo/Main.lua:2", installed, "!NoWelcome")
equal(unknownPair, nil, "uninstalled source returns no pair")
local _, _, invalidPair = P.Source(false, installed, "!NoWelcome")
equal(invalidPair, nil, "invalid stack returns no pair")
local _, _, absentPair = P.Source("no addon paths", installed, "!NoWelcome")
equal(absentPair, nil, "unknown stack returns no pair")
local pairs = boot({allowed = {Foo = false, Bar = false}, debug = true})
local function ambiguousCall(first, second)
    pairs.stack("Interface/AddOns/" .. first .. "/Main.lua:1\nInterface/AddOns/" .. second .. "/Other.lua:2")
    pairs.env.ChatFrame1:AddMessage("private ambiguous notice")
end
ambiguousCall("Foo", "Bar")
ambiguousCall("Bar", "Foo")
equal(#pairs.output, 2, "pair diagnostics do not alter ambiguous pass-through")
equal(#pairs.addon.Diagnostics.ambiguityPairs, 1, "reversed pair deduplicates")
equal(pairs.addon.Diagnostics.ambiguityPairs[1].label, "Bar+Foo", "pair labels canonicalized")
equal(pairs.addon.Diagnostics.ambiguityPairs[1].count, 2)
pairs.addon.Diagnostics.ambiguityPairs[1].count = 1000000000
ambiguousCall("Foo", "Bar")
equal(pairs.addon.Diagnostics.ambiguityPairs[1].count, 1000000000, "pair count saturates")
for index = 1, 9 do ambiguousCall("Foo", "Extra" .. index) end
equal(#pairs.addon.Diagnostics.ambiguityPairs, 8, "pair cardinality capped")
equal(pairs.addon.Diagnostics.ambiguityOverflow, 2, "excess distinct pairs counted")
pairs.addon.Diagnostics.ambiguityOverflow = 1000000000
ambiguousCall("Foo", "Extra9")
equal(pairs.addon.Diagnostics.ambiguityOverflow, 1000000000, "pair overflow saturates")
pairs.addon.Diagnostics.RecordAmbiguity = function() error("diagnostic failure") end
local beforePairError = #pairs.output
ambiguousCall("Foo", "Bar")
equal(#pairs.output, beforePairError + 1, "pair diagnostic failure cannot alter forwarding")
local pairOff = boot({allowed = {Foo = false, Bar = false}})
pairOff.stack("Interface/AddOns/Foo/Main.lua:1\nInterface/AddOns/Bar/Main.lua:2")
pairOff.env.ChatFrame1:AddMessage("debug off ambiguous")
equal(#pairOff.addon.Diagnostics.ambiguityPairs, 0, "debug off captures no pairs")
local pairGate = boot({debug = true})
pairGate.stack("Interface/AddOns/Foo/Main.lua:1\nInterface/AddOns/Bar/Main.lua:2")
pairGate.addon.reporting = true
pairGate.env.ChatFrame1:AddMessage("self report ambiguous")
pairGate.addon.reporting = false
equal(#pairGate.addon.Diagnostics.ambiguityPairs, 0, "self reports capture no pairs")
pairGate.event("PLAYER_ENTERING_WORLD")
pairGate.timer(15)
pairGate.env.ChatFrame1:AddMessage("post-window ambiguous")
equal(#pairGate.addon.Diagnostics.ambiguityPairs, 0, "stopped window captures no pairs")
local sanitizedFolder = "Long|HFolder\n" .. string.rep("x", 80)
local pairSanitize = boot({debug = true}, false, nil, {sanitizedFolder})
pairSanitize.addon.Diagnostics.RecordAmbiguity(sanitizedFolder, "Foo")
local safePair = pairSanitize.addon.Diagnostics.ambiguityPairs[1].label
equal(safePair:find("|", 1, true), nil, "pair label strips chat escapes")
equal(safePair:find("\n", 1, true), nil, "pair label strips controls")
equal(#safePair <= 129, true, "pair labels bounded to64 per folder")
local loadInstalled = {Attune = true, ["+Wowhead_Looter"] = true, Other = true}
local childPrint = "Interface/AddOns/Attune/Attune.lua:1394"
local parentLoader = "Interface/AddOns/+Wowhead_Looter/Wowhead_Looter.lua:7401"
for _, nativeLine in ipairs({"[C]: in function 'LoadAddOn'", '[C]: in function "LoadAddOn"',
    "[C]: in function 'C_AddOns.LoadAddOn'", '  [C]:  in function "C_AddOns.LoadAddOn"  '}) do
    local producer, reason, pair, matched = P.Source(childPrint .. "\r\n" .. nativeLine .. "\r\n" .. parentLoader, loadInstalled, "!NoWelcome")
    equal(producer, "Attune", "native load boundary separates nested addon producer")
    equal(reason, "identified")
    equal(pair, nil)
    equal(matched, true)
end
for _, nonBoundary in ipairs({"[C]: in function 'pcall'", "[C]: in function 'securecall'", "[C]: in function 'LoadAddOnExtra'",
    "[C]: in function 'MyLoadAddOn'", "[C]: in function LoadAddOn", "[C]: in function 'LoadAddOn\"",
    "prefix [C]: in function 'LoadAddOn'", "[C]: in function 'LoadAddOn' suffix",
    "Interface/AddOns/Other/LoadAddOn.lua:1: in function 'LoadAddOn'", "Other.lua:1: in function 'C_AddOns.LoadAddOn'"}) do
    local producer, reason, pair, matched = P.Source(childPrint .. "\n" .. nonBoundary .. "\n" .. parentLoader, loadInstalled, "!NoWelcome")
    equal(producer, nil, "unrecognized loader text preserves fail-open ambiguity")
    equal(reason, "ambiguous")
    equal(type(pair), "table", "existing diagnostic pair retained")
    equal(matched, false)
end
local nativeLoad = "[C]: in function 'LoadAddOn'"
local sdkOnly = "Interface/AddOns/Other/Libs/AceAddon-3.0/AceAddon-3.0.lua:497"
local producer, reason, pair, matched = P.Source(sdkOnly .. "\n" .. nativeLoad .. "\n" .. parentLoader, loadInstalled, "!NoWelcome")
equal(producer, nil, "SDK-only above boundary has no producer")
equal(reason, "unknown")
equal(pair, nil)
equal(matched, true)
producer, reason, pair, matched = P.Source(childPrint .. "\nInterface/AddOns/Other/Main.lua:1\n" .. nativeLoad .. "\n" .. parentLoader, loadInstalled, "!NoWelcome")
equal(producer, nil, "two actual producers above boundary remain ambiguous")
equal(reason, "ambiguous")
equal(pair[1], "Attune")
equal(pair[2], "Other")
equal(matched, true)
producer, reason, pair, matched = P.Source(nativeLoad .. "\n" .. childPrint, loadInstalled, "!NoWelcome")
equal(producer, nil, "producer only below boundary not attributed")
equal(reason, "unknown")
equal(matched, true)
producer, reason, pair, matched = P.Source("Interface/AddOns/Uninstalled/Main.lua:1\n" .. nativeLoad .. "\n" .. childPrint, loadInstalled, "!NoWelcome")
equal(producer, nil, "uninstalled producer above boundary still fails open")
equal(reason, "uninstalled")
equal(pair, nil)
equal(matched, true)
local nested = boot({allowed = {Attune = false}, debug = true}, false, nil, {"Attune", "+Wowhead_Looter"})
nested.stack(childPrint .. "\n" .. sdkOnly .. "\n" .. nativeLoad .. "\n" .. parentLoader)
nested.event("ADDON_LOADED", "Wowhead_CharacterExport")
nested.env.ChatFrame1:AddMessage("private nested Attune welcome")
equal(#nested.output, 0, "nested addon-load event trace attributes actual child producer")
equal(nested.addon.Diagnostics.nativeLoadBoundaries, 1, "matched native-call counter")
nested.addon.Diagnostics.nativeLoadBoundaries = 1000000000
nested.env.ChatFrame1:AddMessage("private nested notice")
equal(nested.addon.Diagnostics.nativeLoadBoundaries, 1000000000, "boundary count saturates")
nested.addon.Diagnostics.RecordBoundary = function() error("diagnostic failed") end
nested.env.ChatFrame1:AddMessage("private nested notice")
equal(#nested.output, 0, "boundary diagnostic failure does not alter mute result")
local boundaryOff = boot({allowed = {Attune = false}}, false, nil, {"Attune"})
boundaryOff.stack(childPrint .. "\n" .. nativeLoad .. "\n" .. parentLoader)
boundaryOff.env.ChatFrame1:AddMessage("debug off nested notice")
equal(boundaryOff.addon.Diagnostics.nativeLoadBoundaries, 0, "debug-off boundary capture absent")
local boundaryGate = boot({debug = true}, false, nil, {"Attune"})
boundaryGate.stack(childPrint .. "\n" .. nativeLoad .. "\n" .. parentLoader)
boundaryGate.addon.reporting = true
boundaryGate.env.ChatFrame1:AddMessage("report nested")
boundaryGate.addon.reporting = false
equal(boundaryGate.addon.Diagnostics.nativeLoadBoundaries, 0, "self report boundary capture absent")
boundaryGate.event("PLAYER_ENTERING_WORLD")
boundaryGate.timer(15)
boundaryGate.env.ChatFrame1:AddMessage("post window nested")
equal(boundaryGate.addon.Diagnostics.nativeLoadBoundaries, 0, "post-window boundary capture absent")
local ordered = boot({debug = true, allowed = {Attune = false}, untouched = 17}, false, nil, {"Attune", "+Wowhead_Looter"})
local orderedStack = table.concat({"Interface/AddOns/!NoWelcome/Host.lua:1", "Interface/AddOns/Blizzard_ChatFrameBase/Frame.lua:2",
    "Interface/AddOns/Uninstalled/Libs/AceConsole-3.0/AceConsole-3.0.lua:33", childPrint, "[C]: in function 'pcall'",
    "Interface/AddOns/Uninstalled/Libs/AceAddon-3.0/AceAddon-3.0.lua:497", parentLoader, nativeLoad,
    "Interface/AddOns/Foo/PrivateFilename.lua:99", "[C]: in function 'xpcall'", '[C]: in function "securecallfunction"',
    "[C]: in function 'securecall'", "[C]: in function 'PrivateNativeFunction'",
    "Interface/AddOns/PrivateCharacterName/PrivateFilename.lua:27", "private message text and arguments"}, "\n")
ordered.stack(orderedStack)
local callsBeforeOrder = ordered.stackCalls()
ordered.env.ChatFrame1:AddMessage("private ambiguous notice")
equal(ordered.stackCalls() - callsBeforeOrder, 1, "ordered diagnostics reuse existing stack")
equal(#ordered.output, 1, "ordered diagnostics do not change fail-open decision")
local trace = ordered.addon.Diagnostics.ambiguousOrder
equal(table.concat(trace.tokens, ","), "SELF,BLIZZARD,SDK_CONSOLE,P1,C_PCALL,SDK_ADDON,P2,C_LOAD_ADDON,OTHER:Foo,C_XPCALL,C_SECURECALL,C_SECURECALL,C_OTHER,OTHER,OTHER", "ordered tokens scan before and after loader boundary")
equal(trace.label, "P1:Attune+P2:Wowhead_Looter")
equal(trace.truncated, false)
ordered.stack(parentLoader .. "\n" .. childPrint)
ordered.env.ChatFrame1:AddMessage("second private ambiguous notice")
equal(ordered.addon.Diagnostics.ambiguousOrder, trace, "only first qualifying trace captured")
equal(ordered.env.NoWelcomeDB.untouched, 17, "diagnostics preserve unrelated saved fields")
equal(ordered.env.NoWelcomeDB.allowed.Attune, false, "diagnostics preserve checkbox choices")
local firstOrderedOutput = #ordered.output
ordered.env.SlashCmdList.NOWELCOME("report")
local sawOrder = false
for index = firstOrderedOutput + 1, #ordered.output do
    local line = ordered.output[index][1]
    if line:find("ambiguity-order-pair=", 1, true) then
        sawOrder = true
        equal(#line <= 1536, true, "ordered report output capped")
        equal(line:find("Private", 1, true), nil, "ordered report excludes private unknown names")
        equal(line:find(".lua", 1, true), nil, "ordered report excludes filenames")
        equal(line:find("private message", 1, true), nil, "ordered report excludes text")
        print("ORDER DIAGNOSTIC FIXTURE: " .. line)
    end
end
equal(sawOrder, true, "ordered trace included in report")
local reversedOrder = boot({debug = true}, false, nil, {"Attune", "+Wowhead_Looter"})
reversedOrder.stack(parentLoader .. "\n" .. childPrint)
reversedOrder.env.ChatFrame1:AddMessage("private reversed notice")
equal(reversedOrder.addon.Diagnostics.ambiguousOrder.label, "P1:Wowhead_Looter+P2:Attune", "P1/P2 follow actual first-producer ordering")
equal(table.concat(reversedOrder.addon.Diagnostics.ambiguousOrder.tokens, ","), "P1,P2")
local orderOff = boot()
orderOff.stack("Interface/AddOns/Foo/Main.lua:1\nInterface/AddOns/Bar/Main.lua:2")
orderOff.env.ChatFrame1:AddMessage("off")
equal(orderOff.addon.Diagnostics.ambiguousOrder, nil, "debug off captures no ordered trace")
local orderGate = boot({debug = true})
orderGate.stack("Interface/AddOns/Foo/Main.lua:1\nInterface/AddOns/Bar/Main.lua:2")
orderGate.addon.reporting = true
orderGate.env.ChatFrame1:AddMessage("report")
orderGate.addon.reporting = false
equal(orderGate.addon.Diagnostics.ambiguousOrder, nil, "report capture gate")
orderGate.event("PLAYER_ENTERING_WORLD")
orderGate.timer(15)
orderGate.env.ChatFrame1:AddMessage("after stop")
equal(orderGate.addon.Diagnostics.ambiguousOrder, nil, "stopped capture gate")
local orderCap = boot({debug = true})
orderCap.stack("Interface/AddOns/Foo/Main.lua:1\nInterface/AddOns/Bar/Main.lua:2\n" .. string.rep("[C]: in function 'pcall'\n", 30))
orderCap.env.ChatFrame1:AddMessage("cap")
equal(#orderCap.addon.Diagnostics.ambiguousOrder.tokens, 24, "ordered token count bounded")
equal(orderCap.addon.Diagnostics.ambiguousOrder.truncated, true)
local longKnown = string.rep("x", 64)
local lengthCap = boot({debug = true}, false, nil, {longKnown})
lengthCap.stack("Interface/AddOns/Foo/Main.lua:1\nInterface/AddOns/Bar/Main.lua:2\n" .. string.rep("Interface/AddOns/" .. longKnown .. "/Private.lua:1\n", 30))
lengthCap.env.ChatFrame1:AddMessage("length cap")
local lengthTrace = lengthCap.addon.Diagnostics.ambiguousOrder
equal(lengthTrace.truncated, true)
equal(#("NoWelcome: ambiguity-order-pair=" .. lengthTrace.label .. " tokens=" .. table.concat(lengthTrace.tokens, ",") .. " truncated=true") <= 1536, true, "long known folder labels obey output cap")
local brokenOrder = boot({debug = true})
brokenOrder.addon.Diagnostics.RecordAmbiguousOrder = function() error("diagnostic failed") end
brokenOrder.stack("Interface/AddOns/Foo/Main.lua:1\nInterface/AddOns/Bar/Main.lua:2")
brokenOrder.env.ChatFrame1:AddMessage("diagnostic failure")
equal(#brokenOrder.output, 1, "ordered diagnostic failure leaves fail-open forwarding unchanged")
local activationInstalled = {Attune = true, SDKHost = true, Other = true, ["+Wowhead_Looter"] = true}
local activationPrefix = "Interface/AddOns/SDKHost/Libs/AceAddon-3.0/AceAddon-3.0.lua:523: in function "
for _, namedContext in ipairs({"'EnableAddon'", '"EnableAddon"', "'InitializeAddon'", '"InitializeAddon"'}) do
    local source, reason, pair, nativeMatched, activation = P.Source(childPrint .. "\n" .. activationPrefix .. namedContext .. "\n" .. parentLoader, activationInstalled, "!NoWelcome")
    equal(source, "Attune", "named SDK activation ends ancestral attribution")
    equal(reason, "identified")
    equal(pair, nil)
    equal(nativeMatched, false, "native boundary flag contract unchanged")
    equal(activation, namedContext:sub(2, -2))
end
local namedEnable = activationPrefix .. "'EnableAddon'"
local source, reason, pair, nativeMatched, activation = P.Source(sdkOnly .. "\n" .. namedEnable .. "\n" .. parentLoader, activationInstalled, "!NoWelcome")
equal(source, nil, "SDK-only frames above activation stay unknown")
equal(reason, "unknown")
equal(activation, "EnableAddon")
source, reason, pair, nativeMatched, activation = P.Source(childPrint .. "\nInterface/AddOns/Other/Main.lua:1\n" .. namedEnable .. "\n" .. parentLoader, activationInstalled, "!NoWelcome")
equal(source, nil)
equal(reason, "ambiguous", "two actual producers above activation remain ambiguous")
equal(pair[1], "Attune")
equal(pair[2], "Other")
equal(activation, "EnableAddon")
source, reason, pair, nativeMatched, activation = P.Source(namedEnable .. "\n" .. childPrint, activationInstalled, "!NoWelcome")
equal(source, nil, "producer below SDK activation ignored")
equal(reason, "unknown")
for _, nearContext in ipairs({"'safecall'", "'OnEvent'", "'EnableAddonExtra'", "'AceAddon.EnableAddon'", "'initializeAddon'", "EnableAddon", "'EnableAddon\"", "'EnableAddon' suffix", "<anonymous:516>"}) do
    local actual, why, _, _, sdkMatch = P.Source(childPrint .. "\n" .. activationPrefix .. nearContext .. "\n" .. parentLoader, activationInstalled, "!NoWelcome")
    equal(actual, nil)
    equal(why, "ambiguous", "noncanonical SDK context does not terminate scan")
    equal(sdkMatch, nil)
end
for _, nearPath in ipairs({"Other/AceAddon-3.0/AceAddon-3.0.lua", "Libs/AceAddon-3.0/AceAddon-3.0.luaExtra", "Libs/Other/Other.lua"}) do
    local actual, why, _, _, sdkMatch = P.Source(childPrint .. "\nInterface/AddOns/SDKHost/" .. nearPath .. ":523: in function 'EnableAddon'\n" .. parentLoader, activationInstalled, "!NoWelcome")
    equal(actual, nil)
    equal(why, "ambiguous", "near-match SDK file not a boundary")
    equal(sdkMatch, nil)
end
source, reason, pair, nativeMatched, activation = P.Source(childPrint .. "\nInterface/AddOns/Uninstalled/Libs/AceAddon-3.0/AceAddon-3.0.lua:523: in function 'EnableAddon'\n" .. parentLoader, activationInstalled, "!NoWelcome")
equal(source, nil)
equal(reason, "ambiguous", "unknown SDK host cannot establish boundary")
equal(activation, nil)
source, reason, pair, nativeMatched, activation = P.Source(childPrint .. "\r\nInterface\\AddOns\\SDKHost\\LIBS\\AceAddon-3.0\\AceAddon-3.0.lua:494: in function \"InitializeAddon\"\r\n" .. parentLoader, activationInstalled, "!NoWelcome")
equal(source, "Attune", "activation path separators/Libs case normalize")
equal(activation, "InitializeAddon")
local activating = boot({debug = true, allowed = {Attune = false}}, false, nil, {"Attune", "SDKHost", "+Wowhead_Looter"})
activating.stack(childPrint .. "\n" .. namedEnable .. "\n" .. parentLoader)
activating.env.ChatFrame1:AddMessage("private callback-owned welcome")
equal(#activating.output, 0, "SDK callback-owned muted notice suppressed")
equal(activating.addon.Diagnostics.sdkEnableBoundaries, 1, "SDK match counted separately")
equal(activating.addon.Diagnostics.nativeLoadBoundaries, 0, "SDK match does not inflate native-load counter")
activating.addon.Diagnostics.RecordActivation = function() error("diagnostic failed") end
activating.env.ChatFrame1:AddMessage("private callback-owned welcome")
equal(#activating.output, 0, "SDK diagnostics cannot alter suppression")
local orderActivation = boot({debug = true}, false, nil, {"SDKHost"})
orderActivation.stack("Interface/AddOns/Foo/Main.lua:1\nInterface/AddOns/Bar/Main.lua:2\n" .. namedEnable)
orderActivation.env.ChatFrame1:AddMessage("ambiguous SDK callback")
equal(orderActivation.addon.Diagnostics.ambiguousOrder.tokens[3], "SDK_ENABLE", "diagnostic token reuses exact activation matcher")
print("PASS: " .. checks .. " assertions (Lua " .. _VERSION .. "); mock APIs only")
