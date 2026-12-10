# NoWelcome

Choose which WoW: Forever add-ons may post chat messages when you sign in.

**On this page:** [Start here](#start-here) · [Guide](#help-and-reference)

## Start here

Download the add-on ZIP. Close WoW before replacing the old add-on folder.

[Downloads](https://github.com/SeanShaffer88/NoWelcome/releases)

Choose which addons may show startup chat messages in WoW Forever (Interface 16001).

## Install Or Update

1. Close WoW before replacing addon files.
2. For an update, remove the old `!NoWelcome` addon folder, then copy the new `!NoWelcome` folder into `Interface/AddOns`. Replacing the whole addon folder removes the unused diagnostic file from test builds.
3. Keep your WoW `WTF` SavedVariables files to preserve existing choices.
4. Start WoW and open **Settings → AddOns → NoWelcome**.

Checked means allowed. Uncheck an addon to mute identifiable startup messages, or use **Check All** and **Uncheck All**. Bulk actions include search-hidden rows and retain your search. Choices save account-wide and apply on the next login or UI reload. New addons start allowed. NoWelcome prints no welcome message.

The native panel includes search, scrolling, addon/muted counts, visible-result counts and folder hints when display names differ.

## Help and reference

<details>
<summary>Usage and troubleshooting</summary>

## Behavior And Limits

Filtering ends 15 seconds after first world entry, 60 seconds after initialization, or on combat entry, whichever comes first. Other notices from muted addons may also be hidden during that window. Unknown or ambiguous sources and typed player/game/system messages pass through. Earlier messages, custom chat frames, cached original methods and messages outside startup may escape.

Standard chat frames use bounded outer guards to handle late method replacement. Chattynator uses its optional public display-filter API without deleting backing history. Matching retained startup message IDs remain hidden on later redraws; new messages after startup are allowed. Safety caps allow output after 32 guard generations per frame, 128 Chattynator window/tab filters or 4,096 retained Chattynator decisions.

Known history/player-message sources remain protected even when unchecked: native output from Leatrix_Plus, EnhanceQoLChatSocial's ChatIM/ChannelHistory.lua and BasicChatMods' gmotd.lua. Chattynator lacks originating-file metadata, so its filter conservatively preserves output from those three addons. Their own notices may escape. Historical chat entries are preserved.

NoWelcome uses no external runtime libraries, polling, telemetry or network calls. WoW stores account choices in NoWelcomeDB through its normal SavedVariables mechanism. Removing the addon does not remove that saved file.

</details>

<details>
<summary>Build, tests and automation</summary>

## Verification

The 0.1.0 package has local Lua 5.1 syntax, functional mock and static packaging checks. Earlier alpha.11 core tests observed selected startup filtering with Chattynator, Prat, BasicChatMods, BetterForeverChat and Lingo. Lingo's counter readback used a temporary typed own-report relay. Those observations do not certify every addon feature, combat/taint behavior, performance or all UI scales and keyboard paths. No fresh in-game check of the diagnostic-free 0.1.0 package was run.

Temporary diagnostics, `/nowelcome` commands and status counters have been removed. The old diagnostic toggle is cleared when settings load; addon choices and unrelated saved data remain intact.

Reviewed UI source: Forever 1.60.1 (71139), commit d9c22e32cb240afb82bb2ecefbb78ef935333f59. The installed client's exact build was not inspected. See [verification evidence](docs/VERIFICATION.md).

Run trusted offline mocks from the repository root with `lua5.1 tests/run.lua !NoWelcome`; check Lua syntax with `luac5.1 -p`. The HTML mockup is illustrative, not a game screenshot.

</details>
