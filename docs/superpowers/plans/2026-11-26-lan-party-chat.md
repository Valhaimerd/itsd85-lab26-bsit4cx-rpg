# LAN Party Chat Implementation Plan

**Status** · Implemented and verified on Windows. Android device playtesting is pending. 26 November 2026.

**Goal** · Let LAN party members exchange short text messages and read player departures in the same history.

**Approach** · Keep the log in `LanSession` so it survives scene changes. Reuse one chat view in the Party Lobby and the arena. Render the compact arena view in the marked space between the movement pad and Dash.

## Implementation record

- LAN build `ancient-forest-lan-3` ships party chat. Start the updated Godot project on PC and use the matching [signed ARM64 Android debug APK](<C:/Dev/ITSD85-Game/builds/Dark Bebu RPG - LAN Party Chat Debug.apk>).
- Two Windows processes verified that a guest message appears literally on both arena feeds, history survives Retry and returning to the lobby, and a departing guest adds one system entry before the host finishes the stage. Combat input checks covered held keys, same-frame taps, and a reliable chat reset arriving after neutral motion.
- Desktop UI tests covered three compact lines, notice fade and retained history, Unicode, unread position, and simulated mobile safe areas. Android keyboard placement and the native Back action still need a physical device check. Some headless runs reported resource cleanup diagnostics at shutdown.

## 1. Party history and messages

**Files** · `scripts/multiplayer/lan_session.gd` and `tests/lan_session_test.gd`.

- [x] Have the host accept chat only from admitted members. Derive sender names from the existing roster. Broadcast accepted messages reliably in the order the host receives them. Render text literally, including pasted punctuation and Unicode. Recommend at most 200 characters per message, one message per second per sender, and the latest 50 entries in memory. Trim whitespace and reject empty messages.
- [x] Keep a player's received history across selection, loading, Retry, results, and return to the Party Lobby. Recommend that new arrivals start receiving chat from admission onward. Reset local history when leaving or disbanding the room. Enable sending in the Party Lobby and active arena, including while downed or spectating as a ghost.
- [x] Record departure once in the host's roster removal path. Show `Damiw left the lobby` before play and `Damiw left the game` during active play, using the actual player's name. Style it as a system entry alongside messages. Keep the existing room-closed explanation when the host disbands or disconnects, since guests then leave the room.
- [x] Use a two-peer fixture for message delivery, ordering, roster names, one entry per departure, and history across Retry. Check blank, oversized and rapid messages, text that looks like markup, and a new party with empty history.

## 2. Chat layout and input

**Files** · A shared chat view under `scripts/ui/`, `scripts/ui/menu_flow.gd`, `scripts/multiplayer/lan_match.gd`, and the combat HUD.

- [x] Put the arena feed low and left of center in the area shown in the sketch. Use a subtle dark backing and wrap text. Show up to three recent lines in the compact view. Preserve the departure notice timing there. Hold at full opacity for 11 seconds, then fade to zero by second 15. Recommend using the same timing for chat messages. Keep faded entries in the scrollable history.
- [x] Add a speech-bubble button just to the right of the feed, clear of Dash. Tap it to open the scrollable log and a single-line composer with Send. On desktop, Enter opens the composer and submits a written message. Escape closes chat. On Android, Back dismisses the keyboard and then closes chat before party navigation can handle it. Show the same log and composer from a Chat button in the Party Lobby. Clicking or tapping outside the message field clears focus and dismisses the on-screen keyboard. Chat stays open and keeps the draft.
- [x] Follow new messages while the reader is at the bottom. When they scroll up, keep their place and show a new-message indicator they can tap to jump to the latest entry. Keep the compact feed transparent to touches outside its Chat button.
- [x] Use the HUD safe area and its control bounds to keep the chat panel and button clear of movement, Revive, Dash, skill buttons, and ping. On narrow screens move the feed above the controls if needed. Lift the composer above the Android keyboard and keep Send reachable.
- [x] Clear locally held movement, aim, and touch inputs when the composer opens. Suppress gameplay inputs while it has focus. Resume from fresh input when it closes. Chat leaves the live match running. Keyboard and touch input during loading and readiness countdowns continue to follow the existing flow.
- [x] Replace the arena's standalone departure notice with the chat entry. Keep gameplay removal and retargeting in their current paths. Check that a departing guest gives one line to all remaining players and combat continues.

## Verification

- [x] Check the desktop layout and a narrow landscape safe area with 12-character names and long wrapped messages, Revive visible, multiple rapid departures, a scrolled history, and all compact rows faded. Verify that the same messages reappear when history opens.
- [ ] Run a PC and Android match on matching builds. Type and dismiss chat while holding a movement or skill input, then check that it neither sends a stray combat action nor pauses the party. Verify Android keyboard placement, Enter and Send, and that the history survives Retry and a return to the lobby. Recheck guest departure and host disband behavior.
