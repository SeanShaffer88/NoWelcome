# NoWelcome

Choose which addons may show startup chat messages in WoW Forever (Interface 16001).

Copy the !NoWelcome folder into your client's Interface/AddOns folder. Restart the client if it was running. Open **Settings → AddOns → NoWelcome**. Checked means allowed; uncheck an addon to mute identifiable startup messages. Choices save account-wide and apply on your next login or UI reload. All addons start allowed. NoWelcome prints no welcome message.

Use **Check All** or **Uncheck All** to change every installed third-party addon at once, including rows hidden by search. Your search stays in place.

Filtering ends 15 seconds after first world entry, after 60 seconds from initialization, or when combat starts, whichever comes first. Other notices from muted addons can also be hidden during that window. Earlier messages, custom frames, cached original methods, shared-library calls, abbreviated/truncated stack paths and messages outside startup may escape. Unknown or ambiguous sources and typed player/game/system messages pass through.

Alpha with offline verification. Real Forever login/reload, UI fit, combat/taint and chat replacement coexistence remain unverified. Installed client build was not inspected. Reviewed UI source: Forever 1.60.1 (71139), commit d9c22e32cb240afb82bb2ecefbb78ef935333f59.

Policy.lua owns saved choices/attribution; Host.lua owns temporary chat interception; Settings.lua builds native UI. No external runtime libraries, polling, telemetry or network calls. WoW writes NoWelcomeDB through normal account SavedVariables. Removing the addon leaves that saved file until you remove it yourself.

Run trusted mocks from repository root: lua5.1 tests/run.lua !NoWelcome. Compile Lua files with luac5.1 -p. docs/settings-mockup.html is an illustration, not a game screenshot. See docs/VERIFICATION.md.
