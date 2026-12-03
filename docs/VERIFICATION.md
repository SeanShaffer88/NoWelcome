# Verification

## Regular Release 0.1.0

The regular 0.1.0 candidate removes temporary diagnostics and slash commands while preserving startup guards, source attribution, protected history paths and optional Chattynator filtering. Local release checks exercise actual Lua 5.1 syntax, functional mocks, retired-debug-field cleanup and package parity. No new game input, installation or fresh in-game check of this diagnostic-free package was performed. The historical live observations below apply to the earlier alpha.11 core and establish only their stated scope.

All diagnostic commands, counters, temporary report relays and status/trace APIs mentioned in the following historical sections have been removed from 0.1.0. Existing addon choices and unrelated saved data are preserved; only the retired debug preference is cleared. Broad taint/combat, performance, UI-scale/keyboard and full third-party-feature certification remain unperformed.

## Historical Development And Test Evidence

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

## Installed Chat Addon Source Review

The installed addon files were inspected as source only. No third-party addon files were edited and no disabled addon was enabled.

| Addon | Inspected Version | Source Evidence | Scope |
| --- | --- | --- | --- |
| Chattynator | 244 | API/Main.lua AddFilter/GetWindowsAndTabs; Core/Messages.lua secure posthook and raw timestamp/typeInfo | Optional public filter adapter; simulated secure-posthook and renderer rejection tested; live retest pending |
| BasicChatMods | 12.1.2 | BasicCore.lua buffer postprocessing; history.lua direct buffer restoration; gmotd.lua guild MOTD | Native exact gmotd.lua protection; selected isolated alpha.11 reload observed below; broader features untested |
| Prat-3.0 | 3.9.119 | addon/addon.lua forwarding; Scrollback.lua BackFillMessage/PushBack | Forwarding/backfill fixtures and selected isolated alpha.11 reload observed below; no special stack skip; broader features untested |
| EnhanceQoLChatSocial | 13.26.3 | ChatIM/ChannelHistory.lua old player-chat replay through untyped AddMessage | Native exact history-file protection; metadata-only Chatty source protected; live test pending |
| Leatrix_Plus | 1.60.40 | Leatrix_Plus.lua anonymous history callbacks | Conservative whole-source history protection; own notices may escape; live test pending |

Adapter tests cover registration retry/deduplication, API failures, typed/historical/unknown/special sources, copied-row redraw and copy-window behavior after startup, ID collisions and malformed/saved IDs, finite timestamps, scalar-only retention, decision and registration caps. No raw input objects are modified or retained. The optional adapter retains at most 4,096 transient ID entries containing source and timestamp only; its interfaces are Init(host), TryRegister() and GetStatus(). Host supplies startup activity, session epoch, exact muted-source lookup and report-bypass state. No import starts work; lifecycle events drive initialization and readiness retries.

The installed Chattynator 244 `Display/Main.lua` lines 312–330 passes `CopyTable(data)` to each public rejection-filter evaluation. `Display/CopyChat.lua` lines 98–103 invokes the same renderer filter before exporting a row. `Core/Messages.lua` lines 878–884 assigns saved IDs beginning with s or transient IDs of the form l followed by digits. This corrects the alpha.4 assumption that public callbacks receive a stable raw object. The alpha.5 ledger accepts only transient l-digit IDs up to 64 characters, verifies unchanged source/timestamp on reuse, and preserves matching decisions across copied-row callbacks. Tests reproduce fresh copied rows during rendering and through the copy-window filter path. Live alpha.5 validation remains pending.

UI verification uses mocks for counters, search, bulk controls, resizing and row pooling. Native font/texture/frame methods follow the pinned client UI patterns; exact visual fit, UI-scale behavior and keyboard use remain live checks. Mockup is illustrative.

Alpha.6 adds default-off temporary metadata-only evaluation diagnostics. Fields are the established accept/reject result, fixed reasons, ADDON/SYSTEM/DUMP/OTHER type, NONE/OTHER event, exact installed-addon folder/self/AceConsole/loadstring/unknown source, transient/saved/invalid ID, current/pre-session/invalid time and active flag. At most 32 aggregate rows are retained, counts saturate at one billion and excess categories increment an overflow counter. No payload, raw event, unknown source, ID value, full stack or path is retained. Capture runs only while debug and startup are active and ignores its own report. Tests induce diagnostic write failure and verify unchanged rejection/acceptance, category bounds/redaction, and first-stop native ownership snapshots surviving the later fallback timer. No outer guard, rewrapping, hook, timer or muting-rule change was added. Live metadata evidence remains pending.

Before public distribution remove evaluation capture/reason instrumentation and ownership snapshots along with the existing Diagnostics module, slash commands and saved debug flag. The stable-ID adapter filtering ledger remains normal compatibility behavior.

## Alpha.7 Outer Guard

Installed Chattynator `Core/Initialize.lua` lines 250–252 initializes its chat hooks during its own ADDON_LOADED callback, after NoWelcome can already have installed initial guards. A late secure posthook still executes after an inner guard returns. The regression fixture reproduces this sequence; the reconciled outer guard rejects the call before the foreign posthook chain executes.

Reconciliation uses only the existing own/other ADDON_LOADED and first PLAYER_ENTERING_WORLD paths while startup is active and out of combat. Each standard frame has one latest record and at most 32 generations. Superseded token closures only tail-forward immutable originals, without stack inspection or counters. At the cap, that frame's guards are disabled and output passes. Stop disables guards first, snapshots ownership, then restores only still-owned latest methods. Newer foreign owners are preserved. Tests cover event idempotence, first-world retry, old-generation counter/stack isolation, nil argument/return arity, cap fail-open, combat, replay and typed-message safety.

Native stack parsing excludes only exact Libs/AceConsole-3.0/AceConsole-3.0.lua printer and Libs/AceAddon-3.0/AceAddon-3.0.lua dispatch files, allowing case variations in the Libs directory and normalized path separators. The installed printer's Print/Printf implementation formats and delegates output; the installed SDK dispatches OnInitialize/OnEnable through safecall and has no live output sites. No other library or Prat path is excluded. Tests require a unique real producer after those frames are removed, preserving unknown and ambiguous fail-open behavior and exact-filename boundaries. Chattynator's metadata guards and stable-ID ledger are unchanged. Selected alpha.7 live paths are recorded below; broader client and other-addon checks remain unverified.

## Selected Alpha.7 Live Evidence

The controller used Computer Use on the running Forever client to open Settings → AddOns → NoWelcome, verify the native layout/search and scrollbar navigation, and confirm Attune is unchecked. The existing alpha.7 copy view/report showed OpenMap, ZSBT, BuffRadar, Wowhead Looter, Dungeon Journal and QuestieTrace notices absent; Attune's welcome remained. The native report recorded those suppressions and one ambiguity. Choices remained 110 installed/107 muted; three newly allowed choices were not altered. This evidence covers only the observed paths and is not full client or other-addon certification. No screenshots, transcripts, player/character names or unrelated game data are retained in these notes.

Alpha.8 adds optional third-return diagnostic pairs only when two validated installed nonself/nonBlizzard producers conflict. Policy.Source's first two returns and muting behavior are unchanged. Host gates capture on debug, active startup and non-reporting state under error containment. Pair counters canonicalize sanitized folder labels, retain at most eight pairs, saturate counts/overflow and never retain paths, text, arguments or IDs. Tests cover reverse-order deduplication, cap/saturation, privacy, capture gates and diagnostic failure isolation. No new SDK exclusion, hook or timer was added. Remove these pair diagnostics with the other temporary instrumentation before public distribution.

## Alpha.8 Evidence And Alpha.9 Boundary

The controller directly observed the live alpha.8 ambiguity pair Attune+Wowhead_Looter, count 1. The installed Wowhead loader calls pcall(C_AddOns.LoadAddOn, child.addon) for Wowhead_CharacterExport. Its nested ADDON_LOADED event drains shared AceAddon enable work and Attune.OnEnable prints while the Wowhead loader remains below it on the stack. This is a caller boundary, not another infrastructure-file layout. No screenshot, transcript, character identity or unrelated game data is retained here.

Alpha.9 recognizes only an entire anchored native C-frame line with matching single or double quotes and the exact function LoadAddOn or C_AddOns.LoadAddOn. Attribution scans top-down and ignores producers below the recognized boundary. Existing first-three-return source/reason/pair contracts remain intact above the boundary; a fourth boolean reports whether one was encountered. Invalid/uninstalled and genuinely ambiguous producers above it still fail open. Lua filenames/functions, generic pcall/securecall, near-names, extra prefixes/suffixes, unquoted names and mismatched quotes do not establish a boundary. Tests cover those cases, indentation/CRLF, SDK-only and below-only producer traces, nested-event attribution and diagnostic failure isolation. No Wowhead or new SDK exclusion, UI change, hook, timer or checkbox change was added. Live alpha.9 testing remains pending.

The matched-boundary counter is temporary, debug/startup/non-reporting-gated, saturated and retains no stack line, filename, message or arguments. Remove it with other temporary diagnostics before public distribution; retain the normal native loader-boundary attribution behavior.

## Selected Alpha.9 Evidence And Alpha.10 Diagnostics

The controller's direct live alpha.9 check still showed the Attune welcome and Attune+Wowhead_Looter ambiguity; the matched-boundary counter was 1. A local native pcall probe used the canonical quoted C-frame format, so the evidence did not establish a notation mismatch. No new exclusion or broader filtering is justified by those observations alone.

Alpha.10 adds one session-only ordered token trace from the existing first ambiguous stack, captured only with debug/startup active and outside its own reporting. The exact validated pair maps to P1/P2. Remaining categories are SELF, BLIZZARD, SDK_ADDON/SDK_CONSOLE for the existing exact infrastructure paths, sanitized known installed addon labels, strict canonical native C_LOAD_ADDON/C_PCALL/C_XPCALL/C_SECURECALL/C_OTHER, or OTHER. It scans across the entire available chain until the token/output cap, without stopping at the attribution boundary. At most 24 tokens are retained, with a truncation flag; the report line remains within 1,536 characters. No raw stack, filename, Lua function name, line number, unknown folder, message, arguments or IDs are retained or persisted.

Tests cover forward/reversed producer mapping, canonical C categories before/after a boundary, SDK tokens, first-capture immutability, 24-token/output caps, unknown-data redaction, debug/report/stopped gates, unchanged forwarding, diagnostic failure isolation and preserved saved choices. Policy.Source, muting, UI, hooks and timers are unchanged. Remove ordered-token capture with all other temporary diagnostics before public distribution. The selected alpha.10 ordering is recorded below; it did not resolve the remaining notice.

## Alpha.10 Ordering And Alpha.11 SDK Activation

The controller read the actual alpha.10 ordered trace: the Attune producer preceded shared SDK frames and a generic C_PCALL, while the Wowhead loader followed; no C_LOAD_ADDON separated that ambiguous pair. The native-load counter of 1 belonged to another call. Direct installed Attune source inspection confirmed that OnEnable prints its welcome. The installed AceAddon implementation dispatches addon.OnEnable through safecall in EnableAddon and OnInitialize in InitializeAddon. The named activation frame therefore separates callback-owned output from an ancestral loader, rather than making the loader's folder a special exclusion.

Alpha.11 requires the exact normalized Libs/AceAddon-3.0/AceAddon-3.0.lua path, an exact installed SDK host and a canonical numeric-line function context naming only EnableAddon or InitializeAddon in matching single/double quotes. It stops scanning ancestors there without resetting an earlier uninstalled/ambiguous result. SDK-only frames above it stay unknown; two actual producers above remain ambiguous. Anonymous/line-number-only frames, safecall/OnEvent, generic pcall, qualified/near names, near files, mismatched quotes and unknown hosts do not qualify. Existing native LoadAddOn recognition and first four return contracts remain intact; an optional fifth result identifies the SDK activation kind for separate debug counters. Ordered diagnostics reuse the same matcher for SDK_ENABLE/SDK_INITIALIZE tokens.

The user temporarily disabled Wowhead while isolating the issue; the controller then observed Attune absent, hidden count 1 and ambiguity/unknown counts 0. That established source-isolation evidence only. Disabling Wowhead is not treated as the fix. No saved NoWelcome choices were altered. UI and Chattynator metadata rules are unchanged. Remove SDK counters/tokens with other temporary diagnostics before public distribution; retain precise SDK callback ownership attribution.

## Selected Alpha.11 Live Result

The controller observed both Wowhead Looter and Character Exporter enabled, then reloaded the running Forever client. Attune's welcome was absent from normal chat and Copy Chat. The alpha.11 report showed 110 installed addons and 107 muted, startup stopped on completion, Attune hidden 1/passed 0, Wowhead_Looter hidden 1, BuffRadar hidden 3, ForeverDungeonJournal hidden 1, OpenMap hidden 1, QuestieTrace hidden 1 and ZSBT hidden 4. Ambiguous was 0, unknown 3, uninstalled/invalid/stack-error 0. SDK enable and initialize boundaries each matched once; the native load boundary matched once. Native hooks were 10, owned 9/replaced 1, rebinds 1 and generation-cap frames 0. Chattynator registered 3 filters and had 0 unique hidden fallback rows because the native outer guard rejected the observed notices earlier.

Both Wowhead components were left enabled at the user's request. No NoWelcome checkbox choices were changed. This verifies the observed reload, native chat/Copy Chat absence and diagnostic paths only; it is not full client, combat/taint, UI-scale or other-chat-addon certification. No screenshots, chat transcripts, player/character identifiers or unrelated game data are copied into this record.

## Isolated Chat-Renderer Checks With Alpha.11

The controller tested alternate renderers one at a time through the running Forever client. Chattynator was off for the valid alternate-renderer rows; Leatrix Plus and EnhanceQoL's existing enabled state and both Wowhead components were retained. No NoWelcome checkbox choices or addon runtime files were changed. Private bounded configuration/SavedVariables backups were made before testing, with a separate checkpoint for newly discovered BetterForeverChat/Lingo state. No SavedVariables were executed or restored.

The first Prat attempt had newly discovered BetterForeverChat and Lingo auto-enabled and showed a renderer-conflict warning. That mixed-renderer attempt is invalid for this matrix and excluded from the isolated results below.

| Renderer | Valid Isolated Observation | Startup Suppression | Game/Typed Output And Error Checks |
| --- | --- | --- | --- |
| Prat-3.0 3.9.119 | Isolated reload confirmed Prat loaded; Chattynator and the other alternate renderers off | Wowhead_Looter 1, Attune 1, BuffRadar 3, ForeverDungeonJournal 1, OpenMap 1, QuestieTrace 1, ZSBT 4 hidden; each corresponding passed count 0 | Post-startup typed marker and both RequestTimePlayed lines visible; current BugGrabber count 0; scriptErrors CVar 0; chat/combat logging false/false |
| BasicChatMods 12.1.2 | Isolated reload confirmed BasicChatMods loaded; Chattynator and the other alternate renderers off | Wowhead_Looter 1, Attune 1, BuffRadar 3, ForeverDungeonJournal 1, OpenMap 1, QuestieTrace 1, ZSBT 1 hidden; each corresponding passed count 0 | Post-startup typed marker and both RequestTimePlayed lines visible; current BugGrabber count 0; scriptErrors CVar 0; chat/combat logging false/false |
| BetterForeverChat 1.0.0 | Isolated reload confirmed BetterForeverChat loaded; other renderers off; current target welcomes absent | Wowhead_Looter 1, Attune 1, BuffRadar 3, ForeverDungeonJournal 1, OpenMap 1, QuestieTrace 1, ZSBT 4 hidden; each corresponding passed count 0; no ambiguity pair | Post-startup typed marker and both RequestTimePlayed lines visible; current BugGrabber count 0; scriptErrors CVar 0; chat/combat logging false/false |
| Lingo 0.22.57-beta | Final isolated reload confirmed loaded; selected startup suppression observed through typed own-report readback | Wowhead_Looter 1, Attune 1, BuffRadar 3, ForeverDungeonJournal 1, OpenMap 1, QuestieTrace 1, ZSBT 4 hidden; each corresponding passed-untyped count 0 | Final probe confirmed loaded/current BugGrabber count 0 and typed metadata visible. A separate earlier observation showed the late typed marker and both RequestTimePlayed lines; played output was not retested in this final reload |

Prat's valid report showed 112 installed addons, 107 muted, 10 native hooks, owned 9/replaced 1, rebinds 20 and generation-cap frames 0. Chattynator was unregistered with 0 filters. SDK enable/initialize and native load boundaries each matched once. BasicChatMods had the same boundary counts. The scriptErrors value records the popup setting, not an error count; the separate current BugGrabber count was 0 in both observations.

BasicChatMods restored older Attune and ZSBT history entries with nested timestamps. Those were historical buffer replay, not fresh startup leaks; retaining them is intentional. The checks above cover the observed reload, selected welcome suppression and probe visibility only. They do not certify every renderer feature, all chat events, taint/combat behavior, UI scales, performance or simultaneous-renderer combinations.

BetterForeverChat's previous-session section retained older BuffRadar, ForeverDungeonJournal and Lingo entries from earlier runs, including the excluded initial renderer clash. Those were preserved history, not current startup leaks. Its first-run wizard was dismissed with Escape without applying settings. SDK enable/initialize and native load boundaries each matched once in the valid row.

After the last cleanup reload, loaded-state queries confirmed Chattynator loaded and Lingo, Prat-3.0, BasicChatMods and BetterForeverChat not loaded. This completes the user's requested Chattynator-only renderer restoration after the additional isolated Lingo readback. Leatrix/EnhanceQoL and both Wowhead components retained their existing enabled state. No raw chat, screenshots, private backup contents or player/character identifiers are included here.

The last cleanup status identified alpha.11 with debug enabled, 112 installed addons, 107 muted and startup stopped on completion. It showed 10 native hooks, owned 9/replaced 1, rebinds 1 and generation-cap frames 0. Chattynator was registered with 3 filters, 0 unique hidden fallback rows and 0 decision-cap overflow. The current BugGrabber count was 0, scriptErrors CVar 0 and chat/combat logging false/false. An earlier restoration checkpoint also read native load, SDK enable and SDK initialize boundary counts of 1 each. The seven per-addon suppression counters were not reread in the last cleanup check; no final source-count claim is inferred from earlier runs.

The loaded-state evidence is an API result, not a claim of a second isolated reload: the reported true value was the API's second return position.

Testing included interruptions for physical Escape and another WoW test. The completed observations remain valid. Lingo's initially blank view later showed logging and time-played output; the delay/cause is unconfirmed. Ordinary untyped NoWelcome report and popup attempts did not provide readable counters. The final readback used a transient DEFAULT_CHAT_FRAME proxy table to relay only selected own-report groups as typed output under pcall, restoring the original table in the same command. This revealed the selected suppression counts without changing addon runtime files. SDK enable/initialize and native load counters were 1 each; ambiguity-pair and filter overflow were 0. This supports the scoped Lingo suppression result, not a general report-visibility fix, a Lingo defect attribution or full-feature certification.

During test coordination a friendly-player-nameplate setting change was detected. The controller read nameplateShowFriendlyPlayers as 1, restored it to 0 and confirmed readback 0; friendly nameplates remained visually off after the last cleanup reload. Enemy and all-nameplate values observed as 1 were left unchanged; the earlier all-nameplate baseline was unknown, and the legacy friends query returned nil. This is a bounded host-setting recovery record, not evidence of a NoWelcome runtime change or full nameplate-state restoration.
