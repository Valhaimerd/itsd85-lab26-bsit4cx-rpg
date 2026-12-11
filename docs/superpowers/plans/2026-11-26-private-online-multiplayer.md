# Private Online Multiplayer Plan

**Status** · Native WAN is on hold. The locally tested prototype is archived outside the active project. The [LAN-only multiplayer plan](2026-11-26-lan-only-multiplayer.md) supersedes the WAN deployment and beta steps below. Updated 26 November 2026.

**Goal** · Let two to four players on separate networks host and join a private Ancient Forest run from Windows or Android using an in-game room code.

**Approach** · Reuse the party, loading, match, and progression rules from the [LAN stability plan](2026-11-25-lan-stability-and-hud.md). Keep the player host authoritative. Test Internet transport on both target platforms before integrating it into the menu. Private rooms are the first WAN milestone, with public listings and matchmaking deferred.

## LAN baseline

- LAN stability is implemented. The `ancient-forest-lan-2` baseline has discovery, live ping, owner-only skill feedback, shared cast lighting, readiness checks, disconnect cleanup, and host-only unlocks. The LAN implementation record documents Windows verification and a signed Android export. Live Android LAN playtesting is pending.
- The game reuses the implemented shared LAN lobby and arena chat, including roster admission, room history, and departure messages. The [LAN party chat plan](2026-11-26-lan-party-chat.md) describes the intended behavior.

## Implementation and verification record

- The game uses the `ancient-forest-wan-1` build identifier and installs the official native WebRTC 1.2.2 extension for Windows x64 and Android ARM64. The peer adapter reconciles Godot 4.7's `maxPacketLifetime` option with the extension's spelling. Without the adapter, channels 1 and 3 negotiated reliable delivery. [Native extension release](https://github.com/godotengine/webrtc-native/releases/tag/1.2.2-stable)
- The [room service](../../../../wan-prototype-rollback-2026-11-26/online/README.md) passed 14 HTTP tests. The game passed Windows code admission, four-seat capacity and chat, LAN session and selection, and the menu flow. The relayed Windows match fixtures verified asset readiness, arena chat, Radiant Burst lighting, Retry, a Dim clear saved only by the host, and continuation after a guest departure. The fixtures exited successfully with Godot headless rendering or cleanup diagnostics.
- A four-player Windows run cleared with 25 ms of simulated delay per relay datagram leg, up to 6 ms of jitter per leg, and 1% configured loss. The local UDP proxy recorded about 358 KB/s peak relay output across all clients. Two-player runs also passed with 12.5 ms and 50 ms per leg, with up to 1.5% configured loss. HUD RTT samples varied across peers. These fixtures accelerate waves. The traffic measurements are local and do not establish monthly spend for live matches.
- A native transport probe passed Windows–Android direct RPC exchange with each device hosting. Local TURN relay exchange passed in both directions with Windows hosting. The signed [Android local test APK](<../../../../wan-prototype-rollback-2026-11-26/builds/Dark Bebu RPG - WAN Local Test.apk>) installed separately and hosted a game lobby that admitted a Windows guest. The phone's floating keyboard partly covered the existing chat panel during the lobby check. Android-host TURN and a full physical-device clear are pending.
- Configure the service's public HTTPS endpoint and a reachable TURN service for WAN deployment. Public home Wi-Fi to mobile-data matches and provider selection, region measurement, and billing remain release checks.

## Player flow

| Action | Proposed behavior |
| --- | --- |
| Host | Open **Host** from Multiplayer, then choose **Host Local** with a Wi-Fi icon or **Host Online** with a globe. Each creates a party using the host's existing display name. Above the same four seats, show **Copy IP** for local parties or the eight-character room code and **Copy Code** for online parties. Briefly show **Copied** after either action. Keep **Disband Party** and **Choose Map** at the bottom. |
| Join | Keep **Join Party** and one filter that cycles **All → LAN → WAN → All**. **All** opens by default and shows discovered LAN cards and an **Enter Code** shortcut. **LAN** shows those cards and the **Enter IP** fallback. An available card joins directly. **WAN** shows **Room Code**, **Paste**, **Back**, and **Join**. Submit the code to enter the same lobby. Preserve the entered code on errors and show the reason beneath the field. |
| Play | Support two to four seats. The host chooses an unlocked Scenario and starts selection. Load the real assets on each device and wait for all players before combat. Keep the same controls, revive rules, and player-specific HUD and perception as LAN. |
| Chat | Use the same party chat in the lobby and arena. Show party departures once in the shared history. Chat and history follow the active room across Retry and return to the lobby. |
| Progress | A fresh host can select Dim. A hosted Dim clear unlocks Dark and a Dark clear unlocks Pitch Black in the host's local profile. Guests see the shared result and keep their own progression. |
| Exit | **Disband Party** closes the online room. Guest **Leave Party** removes that guest. If the host loses the connection, end the match and explain why. Once a match enters character selection, keep admission locked through its result. A guest can reuse a valid code after the host returns to the lobby. |

## 1. Prove Windows and Android connectivity

- [ ] Test a small host-and-guest connection on Windows and an exported Android ARM64 build over separate networks, including home Wi-Fi on one side and mobile data on the other. Swap roles. Capture the selected connection route and test a relayed connection explicitly. The target player experience requires no router setup or separate VPN app.
- [ ] First transport candidate is Godot's native WebRTC extension and `WebRTCMultiplayerPeer`, with a small signaling service and a managed TURN relay. Signaling exchanges connection details and TURN carries gameplay packets where a direct connection fails. A hosted room code service alone cannot connect the game across networks. Confirm extension and export compatibility on the actual project engine before selecting a provider. [Godot WebRTC peer](https://docs.godotengine.org/en/stable/classes/class_webrtcmultiplayerpeer.html), [native extension](https://github.com/godotengine/webrtc-native), [Godot signaling overview](https://docs.godotengine.org/en/stable/tutorials/networking/webrtc.html)
- [ ] Verify host peer ID `1` and the session's current RPC channels in both directions. Preserve reliable lifecycle events and input edges on channel 2, unreliable ordered movement inputs on channel 1, and unreliable ordered snapshots and owner skill state on channel 3. Verify ordered state, disconnect notices, and live RTT under a relayed connection before committing to an integrated transport. Verify chat on the reliable path chosen by the LAN chat implementation.
- [ ] Begin the beta with one relay region near the test players, chosen using measured PC and phone RTT. Measure peak relay traffic in a complete four-player match and estimate operating cost from the provider's current terms before choosing a production service. Add another region when device tests show a need.

## 2. Create and close private rooms

- [ ] Reuse one party session and one host admission path. Add an online connection setup that supplies the chosen `MultiplayerPeer` to the existing flow. Adapt ENet-specific connection checks and shutdown behavior where required. Keep existing LAN join and discovery entry points available offline.
- [ ] Route chat through the existing host-validated party session. Reuse sender identity from the roster, literal text rendering, message limits, and room-scoped in-memory history. The room service handles invitations and connection setup. Verify that admitted members receive messages in order and that message history clears on leaving or disbanding.
- [ ] Use a server-generated eight-character code with an unambiguous alphabet and case-insensitive paste. Use anonymous, short-lived session credentials so the player can keep the existing display name. Only the host credential can close the room or change its joinable state. Send connection details and short-lived TURN credentials to authorized room members over a secure connection. Keep permanent service secrets out of exported builds and avoid recording codes or tokens in logs.
- [ ] Let the host confirm seats through the existing version and admission checks. Bound pending joins, expire abandoned reservations, and count the host toward the four-seat limit. The room code expires on disband or when the service considers the host gone. Use the same active code for Retry and for the next lobby round while that party stays active.
- [ ] Show distinct outcomes for an invalid or expired code, full room, incompatible build, match in progress, and online service unavailable. Rate-limit code attempts and validate room membership before forwarding connection details. A late response from a previous Host or Join attempt must leave the current screen and session intact.

## 3. Connect the lobby and verify play

- [ ] Apply the approved Host and Join flow using the current lobby UI. Verify the Host mode choices, the filter cycle and shortcuts, direct card and code joins, and copy feedback. Keep Paste, Back, and Join reachable with Android's keyboard open. Reuse the connection dot, in-game **ms** display, and `latency_msec()` interface. Measure RTT to the gameplay host after connection, including relay travel time, through an online-capable latency source. The current LAN sampler reads ENet peer statistics. Keep pre-join latency neutral when there is no comparable measurement.
- [ ] Verify independent asset loading, a slower guest, owner-only skill feedback, shared cast effects, stage results, Retry, and host-only Scenario unlocks. Verify two seats before evaluating four. Reuse the LAN departure coverage with mobile data loss, app backgrounding, explicit guest leave, and host disband during both loading and play.
- [ ] Verify chat from both Windows and Android over the relay. Cover opening the composer during held input, sending while downed, message order during gameplay, one departure line, history through Retry and return to lobby, and an empty history in a new room. Verify that one room's chat never reaches another room.
- [ ] Record connection success, time to join, RTT, jitter, packet loss, and relay traffic for direct and relayed sessions. Include a complete PC-to-Android clear on separate networks and one four-player match. Check that service outages still allow offline solo and LAN, and that retrying a failed online join works from the same screen.

## Decisions to carry into implementation

- Keep the first release code-only. Public rooms, friend invites, account profiles, cloud saves, host migration, and mid-match reconnect can be evaluated after the private beta.
- Use the host's current save as the source for Scenario unlocks. Keep relay and room services out of the gameplay and save rules.
- Treat the relay provider, region, and cost as prototype decisions. Recheck integration points against the merged LAN work before changing scripts shared with it.

## Approved beta defaults

- **Invite access.** A valid code is the invitation. The host can disband and create a new party to invalidate a shared code. If testing expands beyond invited groups, revisit removing players and rotating the active code together.
- **Poor connections.** Keep joining available at red ping. Test sustained latency around 50, 100, and 200 ms and a separate jitter and loss case. Check guest movement, dash cancels, held skills, and revives. Record when timing starts to feel unreliable before choosing prediction or other gameplay changes.
- **Phone interruption.** Keep a connected party member through a brief app switch. On confirmed guest disconnect, let the match continue and allow the guest to rejoin by code when the lobby reopens. Test app switching, screen lock, and Wi-Fi-to-mobile-data changes in both host and guest roles. Treat host disconnect as a room closure.
- **Service failure.** If room registration or signaling is unavailable, keep local modes accessible and show a retryable online error. An already-connected match can continue when the gameplay transport remains healthy. If the relay connection fails, show the disconnect reason and follow the existing match exit rules. Verify both failures separately.
- **Build and beta operations.** Require compatible gameplay builds before party admission and show a clear update message when PC and Android differ. Start with an invited group and one measured relay region. Before expanding, set a concurrent-room limit, a monthly spending cap or usage alert, and lightweight diagnostics for join failures, latency, and relay traffic.
