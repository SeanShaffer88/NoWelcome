# Quiet Login

Target: WoW Forever, Interface 16001, Lua 5.1. The installed client build is not inspected.

The native Settings → AddOns panel lists installed addons with searchable, scrolling checkboxes. Checked allows startup output; unchecked mutes identifiable direct chat output. All choices default to allowed and save account-wide. Quiet Login prints no welcome text.

Policy, WoW access, and UI use separate files. Exact folder keys identify addons. Invalid choices fail open. Unknown or ambiguous stacks and typed game/player/system messages pass through unchanged.

Intercept existing chat frames after this addon's SavedVariables load. End suppression 15 seconds after first world entry or 60 seconds after initialization, whichever occurs first; combat stops it immediately. Restore only methods still owned by Quiet Login. No polling, chat history changes, addon disabling, dependencies, or network calls.

The early folder prefix improves typical load order but cannot guarantee coverage. Earlier messages, custom frames, cached original methods, shared libraries, and notices after startup can escape. Startup suppression can also hide other notices from muted addons.

Verification: real Lua 5.1 syntax and trusted mocks, TOC structure, UI mocks, package parity and independent audit. Real-client login/reload, UI fit, chat replacement coexistence, combat and taint remain unverified until exercised in WoW.
