local root = arg[1] or "!NoWelcome"
local checks = 0
local function equal(a, b, label)
    checks = checks + 1
    assert(a == b, (label or "check") .. ": expected " .. tostring(b) .. ", got " .. tostring(a))
end
local function pack(...) return { n = select("#", ...), ... } end
local function boot(saved, combat)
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
        function w:SetScrollChild(v) self.child = v end
        function w:SetVerticalScroll(v) self.scroll = v end
        function w:CreateFontString() return widget() end
        for _, name in ipairs({"SetPoint", "SetSize", "SetWidth", "SetJustifyH", "SetAutoFocus"}) do
            w[name] = function() end
        end
        return w
    end
    local env = setmetatable({}, { __index = _G })
    env._G = env
    env.NoWelcomeDB = saved
    env.SlashCmdList = {}
    env.GetTime = function() return 100 end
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
    for _, file in ipairs({"Policy.lua", "Diagnostics.lua", "Settings.lua", "Host.lua"}) do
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
equal(ui.addon.scroll.child.height, 810, "scroll content exceeds viewport")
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
equal(#debugReload.output - boundedStart <= 25, true, "report output bounded")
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
print("PASS: " .. checks .. " assertions (Lua " .. _VERSION .. "); mock APIs only")
