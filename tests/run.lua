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
    for _, file in ipairs({"Policy.lua", "Chattynator.lua", "Settings.lua", "Host.lua"}) do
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
equal(h.addon.SessionHidden(), 1, "session hidden count tracks native hide")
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
equal(ui.addon.session.text, "This session: 0 startup messages hidden.", "session line renders")
equal(ui.addon.hint.text, "", "hint hidden once something is muted")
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
equal(bulk.addon.hint.text, "Nothing is muted yet. Uncheck an addon to mute it.", "first-run hint shows")
bulk.addon.uncheckAll.scripts.OnClick()
equal(bulk.addon.hint.text, "", "hint clears once something is muted")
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
local function chattyFixture(windows)
    local api, callbacks = {}, {}
    local state = { API = api, callbacks = callbacks, failAdd = false, failWindows = false, registrationCalls = 0 }
    api.GetWindowsAndTabs = function()
        if state.failWindows then error("API not ready") end
        return windows or {{"General", "Other"}}
    end
    api.AddFilter = function(callback, windowIndex, tabIndex)
        if state.failAdd then error("registration not ready") end
        state.registrationCalls = state.registrationCalls + 1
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
assert(adapted.addon.SessionHidden() >= 1, "session hidden count tracks adapter hides")
equal(raw.text, "private addon text", "adapter does not mutate backing data")
equal(chatty.callbacks["1_2"](raw), false, "same row filtered across tabs")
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
equal(#adapted.timers, 1, "adapter adds no timer")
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
equal(filter(addonRow("Foo")), true, "new post-startup row passes")
raw.typeInfo.type = "SYSTEM"
equal(rendererFilter(raw), true, "typed guard precedes retained ID decision")
raw.typeInfo.type = "ADDON"
local late = boot({allowed = {Foo = false}})
local retry = chattyFixture()
retry.failWindows = true
late.env.Chattynator = retry
late.event("ADDON_LOADED", "Chattynator")
retry.failWindows, retry.failAdd = false, true
late.event("ADDON_LOADED", "Other")
retry.failAdd = false
late.event("PLAYER_ENTERING_WORLD")
local cappedApi = chattyFixture({{}})
local manyTabs = {}
for index = 1, 150 do manyTabs[index] = "Tab" .. index end
cappedApi.API.GetWindowsAndTabs = function() return {manyTabs} end
local capped = boot({allowed = {Foo = false}}, false, cappedApi)
local cappedFilter = cappedApi.callbacks["1_1"]
local weak = setmetatable({}, {__mode = "v"})
do
    local transient = addonRow("Foo")
    weak[1] = transient
    equal(cappedFilter(transient), false)
end
collectgarbage("collect")
equal(weak[1], nil, "scalar ID decisions do not retain raw rows or payload tables")
for index = 1, 4094 do cappedFilter(addonRow("Foo")) end
equal(cappedFilter(addonRow("Foo")), false, "4096th unique decision still rejects")
equal(cappedFilter(addonRow("Foo")), true, "decision overflow fails open")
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
local outerGuard = guard.env.ChatFrame1.AddMessage
guard.env.ChatFrame1:AddMessage("muted after reconcile")
equal(posthookCalls, 1, "new outer rejection prevents foreign posthook entirely")
guard.event("ADDON_LOADED", "AnotherAddon")
equal(guard.env.ChatFrame1.AddMessage, outerGuard, "unchanged outer owner is not wrapped again")
guard.stack("Interface/AddOns/Bar/Main.lua:1")
local stackBefore = guard.stackCalls()
local forwarded = pack(guard.env.ChatFrame1:AddMessage("allowed", nil, .2, nil, nil, nil, nil, "extra", nil))
equal(guard.stackCalls() - stackBefore, 1, "older generations skip debugstack")
equal(forwarded.n, 3, "outer chain return arity")
equal(forwarded[1], "forwarded")
equal(forwarded[2], nil)
equal(forwarded[3], 7)
equal(guard.output[1].n, 9, "outer chain nil argument arity")
equal(guard.output[1][8], "extra")
stackBefore = guard.stackCalls()
guard.env.ChatFrame1:AddMessage("typed player chat", 1, 1, 1, 1)
equal(guard.stackCalls(), stackBefore, "typed chain never attributed")
guard.stack("Interface/AddOns/Leatrix_Plus/Leatrix_Plus.lua:13735")
guard.env.ChatFrame1:AddMessage("protected history")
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
equal(firstWorld.env.ChatFrame1.AddMessage == firstForeign, false, "first world entry installs outer guard over foreign owner")
local newest = function() return "newest" end
firstWorld.env.ChatFrame1.AddMessage = newest
firstWorld.timer(15)
equal(firstWorld.env.ChatFrame1.AddMessage, newest, "stop never overwrites newer foreign owner")
local capForeign
local capGuard = boot({allowed = {Foo = false}, debug = true})
for index = 1, 32 do
    local previous = capGuard.env.ChatFrame1.AddMessage
    capGuard.env.ChatFrame1.AddMessage = function(self, ...) return previous(self, ...) end
    capForeign = capGuard.env.ChatFrame1.AddMessage
    capGuard.event("ADDON_LOADED", "Foreign" .. index)
    if index == 31 then
        equal(capGuard.env.ChatFrame1.AddMessage == capForeign, false, "generation32 still installs its outer guard")
        capGuard.stack("Interface/AddOns/Foo/Main.lua:1")
        capGuard.env.ChatFrame1:AddMessage("last permitted generation")
        equal(#capGuard.output, 0, "generation32 still suppresses muted output")
    end
end
capGuard.stack("Interface/AddOns/Foo/Main.lua:1")
stackBefore = capGuard.stackCalls()
capGuard.env.ChatFrame1:AddMessage("cap fails open")
equal(#capGuard.output, 1, "cap disables all existing frame guard generations")
equal(capGuard.stackCalls(), stackBefore, "capped old generations do not attribute")
capGuard.event("ADDON_LOADED", "AfterCap")
local combatGuard = boot({allowed = {Foo = false}})
local combatInner = combatGuard.env.ChatFrame1.AddMessage
local combatForeign = function(self, ...) return combatInner(self, ...) end
combatGuard.env.ChatFrame1.AddMessage = combatForeign
combatGuard.env.InCombatLockdown = function() return true end
combatGuard.event("ADDON_LOADED", "LateInCombat")
equal(combatGuard.env.ChatFrame1.AddMessage, combatForeign, "no wrapper edits in combat")
combatGuard.event("PLAYER_REGEN_DISABLED")
equal(combatGuard.env.ChatFrame1.AddMessage, combatForeign, "combat stop preserves foreign current method")
local loadInstalled = {Attune = true, ["+Wowhead_Looter"] = true, Other = true}
local childPrint = "Interface/AddOns/Attune/Attune.lua:1394"
local parentLoader = "Interface/AddOns/+Wowhead_Looter/Wowhead_Looter.lua:7401"
for _, nativeLine in ipairs({"[C]: in function 'LoadAddOn'", '[C]: in function "LoadAddOn"',
    "[C]: in function 'C_AddOns.LoadAddOn'", '  [C]:  in function "C_AddOns.LoadAddOn"  '}) do
    local producer, reason = P.Source(childPrint .. "\r\n" .. nativeLine .. "\r\n" .. parentLoader, loadInstalled, "!NoWelcome")
    equal(producer, "Attune", "native load boundary separates nested addon producer")
    equal(reason, "identified")
end
for _, nonBoundary in ipairs({"[C]: in function 'pcall'", "[C]: in function 'securecall'", "[C]: in function 'LoadAddOnExtra'",
    "[C]: in function 'MyLoadAddOn'", "[C]: in function LoadAddOn", "[C]: in function 'LoadAddOn\"",
    "prefix [C]: in function 'LoadAddOn'", "[C]: in function 'LoadAddOn' suffix",
    "Interface/AddOns/Other/LoadAddOn.lua:1: in function 'LoadAddOn'", "Other.lua:1: in function 'C_AddOns.LoadAddOn'"}) do
    local producer, reason = P.Source(childPrint .. "\n" .. nonBoundary .. "\n" .. parentLoader, loadInstalled, "!NoWelcome")
    equal(producer, nil, "unrecognized loader text preserves fail-open ambiguity")
    equal(reason, "ambiguous")
end
local nativeLoad = "[C]: in function 'LoadAddOn'"
local sdkOnly = "Interface/AddOns/Other/Libs/AceAddon-3.0/AceAddon-3.0.lua:497"
local producer, reason = P.Source(sdkOnly .. "\n" .. nativeLoad .. "\n" .. parentLoader, loadInstalled, "!NoWelcome")
equal(producer, nil, "SDK-only above boundary has no producer")
equal(reason, "unknown")
producer, reason = P.Source(childPrint .. "\nInterface/AddOns/Other/Main.lua:1\n" .. nativeLoad .. "\n" .. parentLoader, loadInstalled, "!NoWelcome")
equal(producer, nil, "two actual producers above boundary remain ambiguous")
equal(reason, "ambiguous")
producer, reason = P.Source(nativeLoad .. "\n" .. childPrint, loadInstalled, "!NoWelcome")
equal(producer, nil, "producer only below boundary not attributed")
equal(reason, "unknown")
producer, reason = P.Source("Interface/AddOns/Uninstalled/Main.lua:1\n" .. nativeLoad .. "\n" .. childPrint, loadInstalled, "!NoWelcome")
equal(producer, nil, "uninstalled producer above boundary still fails open")
equal(reason, "uninstalled")
local activationInstalled = {Attune = true, SDKHost = true, Other = true, ["+Wowhead_Looter"] = true}
local activationPrefix = "Interface/AddOns/SDKHost/Libs/AceAddon-3.0/AceAddon-3.0.lua:523: in function "
for _, namedContext in ipairs({"'EnableAddon'", '"EnableAddon"', "'InitializeAddon'", '"InitializeAddon"'}) do
    local source, reason = P.Source(childPrint .. "\n" .. activationPrefix .. namedContext .. "\n" .. parentLoader, activationInstalled, "!NoWelcome")
    equal(source, "Attune", "named SDK activation ends ancestral attribution")
    equal(reason, "identified")
end
local namedEnable = activationPrefix .. "'EnableAddon'"
local source, reason = P.Source(sdkOnly .. "\n" .. namedEnable .. "\n" .. parentLoader, activationInstalled, "!NoWelcome")
equal(source, nil, "SDK-only frames above activation stay unknown")
equal(reason, "unknown")
source, reason = P.Source(childPrint .. "\nInterface/AddOns/Other/Main.lua:1\n" .. namedEnable .. "\n" .. parentLoader, activationInstalled, "!NoWelcome")
equal(source, nil)
equal(reason, "ambiguous", "two actual producers above activation remain ambiguous")
source, reason = P.Source(namedEnable .. "\n" .. childPrint, activationInstalled, "!NoWelcome")
equal(source, nil, "producer below SDK activation ignored")
equal(reason, "unknown")
for _, nearContext in ipairs({"'safecall'", "'OnEvent'", "'EnableAddonExtra'", "'AceAddon.EnableAddon'", "'initializeAddon'", "EnableAddon", "'EnableAddon\"", "'EnableAddon' suffix", "<anonymous:516>"}) do
    local actual, why = P.Source(childPrint .. "\n" .. activationPrefix .. nearContext .. "\n" .. parentLoader, activationInstalled, "!NoWelcome")
    equal(actual, nil)
    equal(why, "ambiguous", "noncanonical SDK context does not terminate scan")
end
for _, nearPath in ipairs({"Other/AceAddon-3.0/AceAddon-3.0.lua", "Libs/AceAddon-3.0/AceAddon-3.0.luaExtra", "Libs/Other/Other.lua"}) do
    local actual, why = P.Source(childPrint .. "\nInterface/AddOns/SDKHost/" .. nearPath .. ":523: in function 'EnableAddon'\n" .. parentLoader, activationInstalled, "!NoWelcome")
    equal(actual, nil)
    equal(why, "ambiguous", "near-match SDK file not a boundary")
end
source, reason = P.Source(childPrint .. "\nInterface/AddOns/Uninstalled/Libs/AceAddon-3.0/AceAddon-3.0.lua:523: in function 'EnableAddon'\n" .. parentLoader, activationInstalled, "!NoWelcome")
equal(source, nil)
equal(reason, "ambiguous", "unknown SDK host cannot establish boundary")
source, reason = P.Source(childPrint .. "\r\nInterface\\AddOns\\SDKHost\\LIBS\\AceAddon-3.0\\AceAddon-3.0.lua:494: in function \"InitializeAddon\"\r\n" .. parentLoader, activationInstalled, "!NoWelcome")
equal(source, "Attune", "activation path separators/Libs case normalize")

local function countKeys(value)
    local count = 0
    for _ in pairs(value) do count = count + 1 end
    return count
end
equal(countKeys(chatty.callbacks), 2, "one public filter per tab")
equal(chatty.registrationCalls, 2, "repeated lifecycle events do not duplicate registration")
equal(countKeys(retry.callbacks), 2, "readiness retries eventually register both tabs")
equal(countKeys(cappedApi.callbacks), 128, "public filter registration cap preserved")
equal(capGuard.env.ChatFrame1.AddMessage, capForeign, "generation32 cap leaves latest foreign owner untouched")
equal(firstWorld.env.ChatFrame1.AddMessage, newest, "newer foreign owner survives stop")

local dedupApi = chattyFixture()
local dedup = boot({allowed = {Foo = false}}, false, dedupApi)
local dedupFilter = dedupApi.callbacks["1_1"]
local sameID = addonRow("Foo")
equal(dedupFilter(sameID), false)
for index = 1, 5000 do assert(dedupFilter(copyRow(sameID)) == false) end
equal(dedupFilter(addonRow("Foo")), false, "repeated copies do not consume unique decision capacity")

local cleanup = boot({debug = true, allowed = {Foo = false, Bar = true}, schema = 7, unrelated = 73, nested = {debug = true}})
equal(cleanup.env.NoWelcomeDB.debug, nil, "retired debug flag removed")
equal(cleanup.env.NoWelcomeDB.allowed.Foo, false, "muted choice preserved on cleanup")
equal(cleanup.env.NoWelcomeDB.allowed.Bar, true, "allowed choice preserved on cleanup")
equal(cleanup.env.NoWelcomeDB.unrelated, 73, "unrelated saved fields preserved")
equal(cleanup.env.NoWelcomeDB.schema, 7, "saved schema preserved")
equal(cleanup.env.NoWelcomeDB.nested.debug, true, "unrelated nested debug data preserved")
equal(cleanup.env.SLASH_NOWELCOME1, nil, "temporary slash alias not registered")
equal(cleanup.env.SlashCmdList.NOWELCOME, nil, "temporary slash command not registered")
equal(cleanup.addon.Diagnostics, nil, "diagnostics namespace absent")
equal(cleanup.addon.GetStatus, nil, "temporary status export absent")
equal(cleanup.addon.reporting, nil, "temporary reporting state absent")
equal(cleanup.addon.Chattynator.GetStatus, nil, "adapter metric export absent")
equal(pack(P.Source("Interface/AddOns/Foo/Main.lua:1", installed, "!NoWelcome")).n, 2, "source API omits retired diagnostic outputs")

local nested = boot({allowed = {Attune = false}}, false, nil, {"Attune", "+Wowhead_Looter", "SDKHost"})
nested.stack(childPrint .. "\n" .. nativeLoad .. "\n" .. parentLoader)
nested.event("ADDON_LOADED", "Wowhead_CharacterExport")
nested.env.ChatFrame1:AddMessage("nested child startup")
equal(#nested.output, 0, "native nested-load producer muted")
nested.stack(childPrint .. "\n" .. namedEnable .. "\n" .. parentLoader)
nested.env.ChatFrame1:AddMessage("SDK callback startup")
equal(#nested.output, 0, "SDK activation callback producer muted")
nested.stack(childPrint .. "\n" .. activationPrefix .. '"InitializeAddon"' .. "\n" .. parentLoader)
nested.env.ChatFrame1:AddMessage("SDK initialization startup")
equal(#nested.output, 0, "SDK initialization callback producer muted")
print("PASS: " .. checks .. " assertions and 5000 clone rejections (Lua " .. _VERSION .. "); mock APIs only")
