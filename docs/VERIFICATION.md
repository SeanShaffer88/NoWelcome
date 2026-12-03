# Verification

Target: WoW Forever, Interface 16001, Lua 5.1. Source commit d9c22e32cb240afb82bb2ecefbb78ef935333f59 is labeled 1.60.1 (71139). Installed client build not inspected.

Reviewed source: https://github.com/Gethe/wow-ui-source/tree/d9c22e32cb240afb82bb2ecefbb78ef935333f59/Interface/AddOns

- Blizzard_Settings_Shared/Blizzard_Settings.lua: RegisterCanvasLayoutCategory and RegisterAddOnCategory.
- Blizzard_ChatFrameBase/Shared/ChatFrame.lua: AddMessage delegation.
- Blizzard_ChatFrameBase/Shared/ChatFrameUtil.lua: typed forwarding uses text, RGB, chatTypeID, messageAccessID, lineID.
- Blizzard_APIDocumentationGenerated/AddOnsDocumentation.lua: addon enumeration and GetAddOnInfo tuple.
- Native UI follows client Frame/FontString, InputBoxTemplate, InterfaceOptionsCheckButtonTemplate and UIPanelScrollFrameTemplate patterns. Chat replacement still needs live taint checks.

Trusted mocks exercise malformed saves, unrelated-field preservation, exact slash/backslash attribution, ambiguous/unknown sources, typed bypass, argument/return arity, timeouts, reload, combat, wrapper chains, category registration, search, scrolling and persistence. Mocks prove only exercised conditions.

Local results and hashes are in ignored evidence/ and dist/. Test-WowAddon checks TOC/load graph. Test-WowLua uses actual Lua5.1 and explicitly trusted mocks. Test-Package checks static inventory. The official Lua5.1.5 source archive SHA256 is 2640fc56a795f29d28ef15e13c34a47e223960b0240e8cb0a82d9b0738695333. Local build toolchain is development-only and is not shipped.

## Remaining In-Game Checks — Unperformed

- Confirm client Interface/build; load with script errors enabled.
- First run, login, UI reload, logout/login, character switch.
- Representative welcome messages and important notices.
- Player/guild/party/system/combat messages remain visible.
- Panel fit, keyboard interaction, scrolling, UI scales.
- Chat replacement coexistence, combat entry, taint logs.
- Timing and early load coverage with actual addon set.

No live compatibility, accessibility or performance certification is claimed.

Temporary diagnostics use default-off local counters only. Tests induce stack errors, ambiguous stacks and reporting failures, inspect sanitized output, enforce cardinality/output bounds and prove filtering and typed-message forwarding remain unchanged. `/nowelcome` registration follows pinned Forever `Blizzard_ChatFrameBase/Shared/SlashCommandsRegistry.lua`; clock readings use GetTime only when available. No diagnostic timer, hook or window extension is added. Removal of diagnostics, slash commands and saved debug flag blocks public release.
