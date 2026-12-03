# NoWelcome

Choose which addons may show startup chat messages in WoW Forever (Interface 16001).

Copy the !NoWelcome folder into your client's Interface/AddOns folder. Restart the client if it was running. Open **Settings → AddOns → NoWelcome**. Checked means allowed; uncheck an addon to mute identifiable startup messages. Choices save account-wide and apply on your next login or UI reload. All addons start allowed. NoWelcome prints no welcome message.

Use **Check All** or **Uncheck All** to change every installed third-party addon at once, including rows hidden by search. Your search stays in place.

The native panel includes addon/muted counts, a visible-result count and folder hints when an addon's display name differs. The list adapts to the Settings panel width.

Filtering ends 15 seconds after first world entry, after 60 seconds from initialization, or when combat starts, whichever comes first. Other notices from muted addons can also be hidden during that window. Earlier messages, custom frames, cached original methods, shared-library calls, abbreviated/truncated stack paths and messages outside startup may escape. Unknown or ambiguous sources and typed player/game/system messages pass through.

During startup, NoWelcome checks standard chat-frame methods on existing addon-load events and first world entry. If another addon replaced a method, NoWelcome installs a new outer guard so a muted call can stop before the foreign hook chain runs. Older NoWelcome guards only forward. Reconciliation never runs in combat and adds no timer, polling or event. Each frame is limited to 32 guard generations; reaching that limit disables its guards and allows output. On stop, all guards are disabled and only a method still owned by NoWelcome is restored to its latest captured foreign chain.

Native source attribution skips only the exact shared infrastructure files Libs/AceConsole-3.0/AceConsole-3.0.lua and Libs/AceAddon-3.0/AceAddon-3.0.lua, whose installed implementations print or dispatch on behalf of the real addon caller. Their hosting addon is not treated as the producer. A unique remaining producer is required; infrastructure-only or ambiguous stacks pass through. Other library files remain part of attribution.

For nested addon loading, attribution stops at an entire native C-frame line naming exactly LoadAddOn or C_AddOns.LoadAddOn in matching quotes. Only actual producers above that boundary are considered; the addon that initiated the load is not treated as the welcome-message producer. Unrecognized formats retain normal ambiguity safety. No Wowhead file or folder is excluded.

An optional Chattynator adapter uses its public display filters when Chattynator is loaded. It hides newly identified muted-addon startup rows without deleting backing history. Old rows and unknown, player/system or shared AceConsole/loadstring sources pass through. Matching transient message IDs stay hidden on redraw and in Chattynator's copy window, including fresh copies of a row after startup. No new suppression decisions are made after startup. Registration is limited to 128 window/tab pairs and retained decisions to 4,096 transient IDs; overflow passes through. Saved-history IDs, malformed IDs and IDs reused with changed source/time metadata pass through.

Known history/player-message sources are protected even when unchecked: native output from Leatrix_Plus, EnhanceQoLChatSocial's ChatIM/ChannelHistory.lua and BasicChatMods' gmotd.lua. Chattynator has no originating-file metadata, so its display filter conservatively preserves all output attributed to those three addons. Their own notices may escape filtering. Prat forwarding stacks with ambiguous origins also pass through. Selected isolated startup-filtering checks were observed with Prat, BasicChatMods, BetterForeverChat and Lingo. Lingo's counter readback required a temporary typed own-report relay; ordinary untyped report visibility remains a limitation. See docs/VERIFICATION.md for scope and limits.

Alpha with offline checks and selected live Forever reload, Settings layout/search/scrolling and startup-filtering observations. Combat/taint, performance, full UI-scale/keyboard behavior and broader addon-feature coverage remain unverified. The installed client's exact build was not inspected. Reviewed UI source: Forever 1.60.1 (71139), commit d9c22e32cb240afb82bb2ecefbb78ef935333f59.

Policy.lua owns saved choices/attribution; Host.lua owns temporary chat interception; Settings.lua builds native UI. No external runtime libraries, polling, telemetry or network calls. WoW writes NoWelcomeDB through normal account SavedVariables. Removing the addon leaves that saved file until you remove it yourself.

Run trusted mocks from repository root: lua5.1 tests/run.lua !NoWelcome. Compile Lua files with luac5.1 -p. docs/settings-mockup.html is an illustration, not a game screenshot. See docs/VERIFICATION.md.

## Temporary Live Diagnostics

This test build includes removable local diagnostics, off by default. Restart WoW after installing this version so its new module loads. Open NoWelcome, choose Uncheck All, enter `/nowelcome debug on`, then `/reload`. After login, enter `/nowelcome status` and `/nowelcome report`. Share those report lines to diagnose which startup calls were hidden or could not be identified. No private chat transcript is needed.

Use `/nowelcome debug off` to stop capture while keeping the current in-memory report. `/nowelcome help` lists commands. Only the debug toggle persists; counters reset on reload. Debug on captures only the remaining normal startup window and subsequent login/reload windows. It does not extend filtering or start a new window.

Reports show bounded per-addon hidden/passed untyped frame-call counts and typed, unknown, uninstalled, invalid, ambiguous and stack-error counts. Frame calls are not distinct messages. Counts contain no message text, full stack or path samples. Reports show at most 20 addon rows, retain at most 100 addon counters and summarize overflow.

Status also shows Chattynator filter registration, separate unique hidden-row counts and decision-cap overflow. The report's replayprotected count identifies deliberately preserved native history/player-message paths. Adapter counts are separate from native frame-call counts.

Temporary diagnostics also print up to 32 aggregate Chattynator **filter-evaluation** rows. Each row contains only the established accept/reject result, a fixed reason, type/event categories, an exact installed-addon folder or safe source category, transient/saved/invalid ID category, time category and active flag. Counts are evaluations, not messages or unique rows. Unknown source strings, actual IDs, message text and paths are not retained. Capture remains off unless debug is enabled and the normal startup window is active. Status identifies the build, native wrapper ownership at stop, successful guard rebinds and frames that reached the generation cap.

The report also includes at most eight sanitized unordered addon-source pairs for ambiguous native calls, plus a saturated overflow count. Only two validated installed producer folders are retained; no stack, filename or message text is saved. Alpha.8 adds these temporary counters without changing attribution, muting or SDK exclusions. They help identify the remaining Attune welcome after the selected alpha.7 live checks.

Alpha.9 adds a debug/startup-only native-load-boundary-call counter so live testing can confirm the strict native frame was recognized. It retains no C-frame text or stack. The observed alpha.8 ambiguity was Attune plus Wowhead_Looter; the new boundary handles nested loading without treating the loader addon as a producer. Selected alpha.9 observations are recorded below; the Attune notice remains unresolved.

Alpha.10 temporarily captures the first qualifying ambiguous call as at most 24 ordered safe frame tokens. P1/P2 map to its two validated addon labels; other tokens identify self, Blizzard, the two exact SDK files, known installed addons, canonical C-call categories or OTHER. It scans across the existing chain without retaining filenames, function names, lines, text or raw stack data. The report line is capped at 1,536 characters and includes a truncation flag. Muting and attribution are unchanged. The selected alpha.9 live test still showed the Attune ambiguity, so this build gathers its exact safe ordering before any further filtering change.

Alpha.11 recognizes only exact installed AceAddon SDK frames explicitly named EnableAddon or InitializeAddon in canonical quoted function context. A unique producer above that verified callback-dispatch boundary owns the notice; ancestral loader addons below it do not. Anonymous frames, generic pcall, near-match paths/functions and unknown SDK hosts do not establish a boundary. Separate SDK match counters distinguish this from native LoadAddOn matches. A selected live reload with both Wowhead Looter and Character Exporter enabled showed Attune absent from normal chat and Copy Chat, with one Attune call hidden and no ambiguity. Both components were left enabled as requested. This verifies those observed paths; broader client and other-addon coverage remains unverified.

**Public release blocker:** remove Diagnostics.lua, its TOC entry, slash commands, saved debug flag, adapter evaluation instrumentation, native ambiguity-pair/ordered-token/boundary capture and native ownership/guard-status instrumentation before public distribution. Keep normal source attribution, startup guards, generation safety cap and the Chattynator stable-ID filtering ledger. Diagnostics are temporary for this live test.
