# Changelog

## 1.3.0 — 2026-12-17

- Startup attribution is cheaper: stacks with no addon path skip parsing, and replay detection plus source attribution now share one pass over the stack.
- The Settings panel shows how many startup messages were hidden this session, counting both chat-frame and Chattynator hides. Nothing is printed to chat.
- The Settings panel says plainly when nothing is muted yet, and the addon list is enumerated once per panel show instead of on every keystroke and click.
- Replay protection for Leatrix Plus, EnhanceQoL and BasicChatMods now comes from one shared list for both the native and Chattynator paths.
- Version identity reconciled: the in-game version matches the public release line (the newest CurseForge file was 1.2.1 while the addon still reported 0.1.0).
- Filtering still stops on timeout or combat, and unknown sources still pass through.

## 0.1.0 — 2026-12-03

- First regular release with account-wide startup-message choices in the native Settings panel.
- Added search, bulk choices, readable counts and optional Chattynator filtering while preserving protected chat/history paths.
- Removed temporary diagnostics, slash commands and status counters. Existing addon choices are preserved; the retired diagnostic toggle is cleared.
- Version 0.1.0 has been verified in-game on the target client.
- Local release checks cover syntax, functional mocks and packaging.

## Historical Test Builds

## 0.1.0-alpha.11 — 2026-12-03

- Recognized exact named AceAddon activation dispatch frames from installed SDK hosts, so callback-owned notices are not attributed to ancestral loader addons.
- Kept anonymous frames, generic pcall and near-match paths outside that boundary. Added separate temporary SDK match counters.
- Confirmed Attune's welcome absent from normal and Copy Chat after a live reload with both Wowhead components enabled; broader compatibility checks remain incomplete.

## 0.1.0-alpha.10 — 2026-12-03

- Added one temporary ordered-token diagnostic for the first ambiguous startup source pair, capped at 24 tokens and 1,536 output characters.
- Kept attribution, muting, UI and lifecycle behavior unchanged. This build gathers evidence for the remaining Attune welcome.

## 0.1.0-alpha.9 — 2026-12-03

- Separated a nested addon's message producer from its caller at strictly recognized native LoadAddOn stack frames.
- Added a temporary matched-boundary counter. No Wowhead folder/file exclusion or broader library skip was added. Live retesting is pending.

## 0.1.0-alpha.8 — 2026-12-03

- Added temporary counts for at most eight validated ambiguous addon-source pairs.
- Kept attribution, muting, SDK exclusions and startup behavior unchanged. This build gathers evidence for the remaining Attune notice.

## 0.1.0-alpha.7 — 2026-12-03

- Added bounded outer startup guards after late chat-addon method replacement, so muted calls can stop before foreign hook chains execute.
- Improved native attribution through the exact shared AceConsole printer and AceAddon dispatcher files while preserving ambiguous-source safety.
- Added rebind/cap diagnostics. Typed messages, replay protections, Chattynator metadata rules and startup timing remain unchanged. Live retesting is pending.

## 0.1.0-alpha.6 — 2026-12-03

- Added temporary bounded Chattynator filter-evaluation reason counts to identify remaining startup notices without retaining chat text, IDs or paths.
- Added build identification and native wrapper ownership snapshots to diagnostic reports.
- Muting rules, wrappers and startup timing are unchanged. This is an evidence-gathering build, pending live testing.

## 0.1.0-alpha.5 — 2026-12-03

- Fixed Chattynator filtering across copied message rows, later redraws and its copy window by tracking bounded transient message IDs.
- Kept saved history, malformed IDs and changed source/time collisions allowed.
- Fixed unique hidden counts so repeated copies of one message count once. Live retesting remains pending.

## 0.1.0-alpha.4 — 2026-12-03

- Added optional Chattynator display filters to cover its independent chat rendering path.
- Preserved known history/player-message replay sources and kept ambiguous sources allowed.
- Refined native Settings layout with counts, clearer grouping, folder hints and a responsive list.
- Added separate adapter diagnostics. Real-client retesting and other chat-addon live tests remain pending.

## 0.1.0-alpha.3 — 2026-12-03

- Added temporary opt-in local startup diagnostics through `/nowelcome` commands.
- Added bounded counts for hidden, passed and unidentified chat-frame calls without retaining chat text or stack paths.
- Diagnostics must be removed before public distribution. Live testing remains unverified.

## 0.1.0-alpha.2 — 2026-12-03

- Added Check All and Uncheck All buttons, including addons hidden by search.
- Kept the current search and refreshed checkbox states after bulk changes.

## 0.1.0-alpha.1 — 2026-12-03

- Added per-addon startup-message choices under Settings → AddOns → NoWelcome.
- Added search, scrolling and account-wide choices.
- Added bounded filtering that stops on timeout or combat.
- Added offline checks. Real-client testing remains unverified.
