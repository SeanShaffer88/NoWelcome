# NoWelcome roadmap

## Current state

NoWelcome lets you choose which WoW: Forever add-ons may show startup chat messages. It preserves game, player, and system messages it can recognize. The [verification record](docs/VERIFICATION.md) lists the build and chat add-ons tested for 0.1.0.

## Next checks

- After a game update, verify a clean login and a UI reload using both the stock chat window and Chattynator. Record the exact build and chat add-on version.
- Confirm messages return after the startup window, or when combat begins, and that stored chat history is still present.
- Keep ambiguous messages visible. Add a regression case before changing how a new chat add-on is handled.
