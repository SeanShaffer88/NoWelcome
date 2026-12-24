<h1 align="center">NoWelcome</h1>
<p align="center"><strong>Choose which WoW: Forever addons may post identifiable startup notices.</strong></p>

<div align="center">

[English](README.md) · [Español](docs/i18n/README.es.md) · [Français](docs/i18n/README.fr.md) · [Deutsch](docs/i18n/README.de.md) · [Italiano](docs/i18n/README.it.md) · [Português (Brasil)](docs/i18n/README.pt-BR.md) · [Polski](docs/i18n/README.pl.md) · [日本語](docs/i18n/README.ja.md) · [简体中文](docs/i18n/README.zh-Hans.md)

[![Release](https://img.shields.io/github/v/release/SeanShaffer88/NoWelcome?label=release)](https://github.com/SeanShaffer88/NoWelcome/releases/tag/v1.3.0) · [![Checks](https://github.com/SeanShaffer88/NoWelcome/actions/workflows/checks.yml/badge.svg?branch=main)](https://github.com/SeanShaffer88/NoWelcome/actions/workflows/checks.yml) · [![Game](https://img.shields.io/badge/WoW-Forever%201.60.1-blue)](README.md) · [![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

[Download ZIP](https://github.com/SeanShaffer88/NoWelcome/releases/download/v1.3.0/NoWelcome-1.3.0.zip) · [Release notes](https://github.com/SeanShaffer88/NoWelcome/releases/tag/v1.3.0)

</div>

**Current release: 1.3.0.** Version 1.3.0 speeds startup-message checks and settings-list loading and shows a count of hidden startup messages this session. It filters only during a bounded startup window; ambiguous and typed player/game/system messages pass through. The historical v0.1.0 in-game verification is not a new v1.3.0 client test.

The localized quick guides are machine-assisted and await native-language review. They do not imply a localized addon interface. The English documentation remains the detailed reference.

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

Version 0.1.0 has been verified in-game on the target client. The verification covers startup filtering with Chattynator, Prat, BasicChatMods, BetterForeverChat and Lingo. The package also passes local Lua 5.1 syntax checks, functional mock checks and static packaging checks.

Temporary diagnostics, `/nowelcome` commands and status counters have been removed. The old diagnostic toggle is cleared when settings load; addon choices and unrelated saved data remain intact.

Reviewed UI source: Forever 1.60.1 (71139), commit d9c22e32cb240afb82bb2ecefbb78ef935333f59. See [verification evidence](docs/VERIFICATION.md).

Run trusted offline mocks from the repository root with `lua5.1 tests/run.lua !NoWelcome`; check Lua syntax with `luac5.1 -p`. The HTML mockup is illustrative, not a game screenshot.

</details>
