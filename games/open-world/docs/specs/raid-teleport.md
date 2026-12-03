# Raid teleport

Status: draft
Game: games/open-world

This is the flow only. No combat, enemies, or rewards are specified here. Do not write gameplay code from this file until Jamie answers the questions at the end and sets `Status: approved`.

## Goal

A player alone, or a party that gathered at an overworld entry, is sent with `TeleportService` to a reserved server of the raid-arena place, plays until the raid starts and then ends in a win, a fail, or a timeout, and returns to the overworld. The server builds every fact that crosses the teleport. The client cannot choose the destination, the roster, or the result.

## Player-facing behavior

Places: overworld (`default.project.json`, place id attribute `overworld`) and raid arena (`places/raid-arena/default.project.json`, `RaidPlace.id` = `raid-arena`).

1. The player walks into an entry volume in the overworld. The map author (Grok Bot team) places that volume. Walking in does not teleport anyone.
2. The player confirms they want to enter. If they are alone, they are a party of one and the leader. If other players are already gathering at that same entry, they join that party. Solo and party both use this path.
3. The leader starts a countdown. Everyone in the party sees the same server-owned countdown. When it ends, the party leaves together.
4. They arrive in a private raid-arena server reserved for that party. The raid does not start until the server has checked who actually arrived.
5. The raid then runs until the server records a win, a fail, or a timeout. This spec does not say what the fight is. A later combat spec is what calls win or fail. Timeout is this spec.
6. The party is sent back to the overworld. Where they stand, and whether they hit the same overworld server, waits on Q4. They see a short result (win, fail, timeout, or abandoned). They do not see rewards until Q3 is answered.

Failure the player can see:

- Teleport failed: they are still in the overworld, the countdown is over, and a message says the teleport failed. They can try again.
- They drop during the teleport: they are not treated as a winner. Coming back is Q7.
- The raid server never gets a valid player: nothing is won, and the session ends.
- A stranger lands in the reserved server: they are removed. They do not join the raid.

## Server / client split

The overworld server and the raid server are different processes. Memory on one is not visible to the other. `TeleportData` is carried across, and it is still not trusted. Anything the client could have influenced is checked against a record the overworld server wrote itself.

### Who decides what

| Decision | Owner |
| --- | --- |
| Who is in the party, who the leader is, and whether the countdown is running | Overworld server |
| Whether this character is inside the entry volume | Overworld server, using the character's position on the server |
| Place ids, access code, roster, departure positions, result | Written by a server into MemoryStore. Never taken from a remote argument |
| What `TeleportData` contains | Copied from that server record at the moment of teleport. The client does not pass it |
| Whether an arriving player is allowed to stay | Destination server, after it loads the MemoryStore record |
| Win, fail, timeout, abandoned | Raid server only. No remote accepts a result from the client |
| What the screen shows (countdown, failure, result) | Client displays server codes. It does not decide them |

The client may send only intent: join this entry, leave the party, leader starts the raid. It may not send a place id, a list of user ids, a position, a countdown time, or an outcome.

### Entry volume

The overworld map has one or more parts tagged `RaidEntry` (CollectionService). Each part has attribute `EntryId` (non-empty string). The raid this spec uses is `raid-arena`. An optional child part named `ReturnSpawn` is the designed return point for Q4.

On `RequestJoinEntry`, the server finds which `RaidEntry` volume contains the character's `HumanoidRootPart`. If none does, reject. If the requested `entryId` is not that volume's `EntryId`, reject. The prompt on the client is only a way to ask.

### Gathering and countdown

- The first player to join an idle entry becomes the leader. A player already in a party cannot join a second one.
- Solo is a party of one. That player is the leader.
- `RequestStartRaid` works only for the leader, only when the roster length is inside the min and max from Q1, and only when every member still passes the gate from Q2 and is still inside the volume.
- The server starts one countdown for that party. The end time is `workspace:GetServerTimeNow()` plus the countdown length from Q5. The client renders that timestamp. The client does not send "the countdown finished."
- When the countdown ends, the server checks the roster again. If anyone left, failed the gate, or left the volume, it does not teleport. The countdown is cancelled and the party is told. It does not teleport a stale list.
- Only one countdown or teleport is in flight per party. A second start is ignored.

### Reserved server

Matchmaking in this spec means: the party that gathered at the entry is placed in its own reserved server. It does not mean a public queue, unless Jamie says so in Q6.

1. The overworld server calls `TeleportService:ReserveServer` with the numeric raid place id from server config. It keeps the access code and private server id. One reservation per departure. Access codes are not reused for a later party.
2. It writes a MemoryStore record (below), then teleports with `TeleportAsync` and `TeleportOptions:SetReservedServerAccessCode`. `SetTeleportData` gets only the small payload below.
3. If the raid or overworld numeric place id is missing, the server refuses. It does not invent an id and it does not accept one from the client.
4. Both places must be published in the same Roblox universe. Studio cannot do this hop (see Studio and CI).

### TeleportData and the server record

`TeleportData` is small and untrusted:

- `ticketId` (string the overworld server generated)
- `raidId` (`"raid-arena"`)
- `partyUserIds` (array of user ids on the roster at teleport time)

The MemoryStore hash map `RaidTickets` holds the authoritative record under `ticketId`, with an expiration of the arrival window from Q5 plus a short buffer so a slow teleport can still be checked:

- `ticketId`, `partyId`, `leaderUserId`, `partyUserIds`
- `raidId` = `"raid-arena"`
- `entryId`
- `sourceJobId` (the overworld server they left)
- `departureCFrame` per user id, sampled on the server at teleport time
- `returnSpawnId` when the entry has a `ReturnSpawn`
- `privateServerId`, `accessCode` (server use; not required in `TeleportData`)
- `issuedAt`, `expiresAt`
- per-user `consumed` flag

CFrames stay in MemoryStore only. They do not go in `TeleportData` (size, and the client must not be the source of the position).

On the destination, for each arriving player, the server reads `Player:GetJoinData().TeleportData` on the server. It loads `RaidTickets[ticketId]` and accepts the player only if all of these hold:

- the record exists and has not expired
- `TeleportData.raidId` is `raid-arena` and matches the record
- `TeleportData.partyUserIds` matches the record exactly (a mismatch is tampering; reject)
- this player's user id is on the record
- this player's seat is not already consumed

Then it marks that seat consumed. A failed check removes the player from the raid server (teleport back to the overworld if possible, otherwise kick). No win is recorded. Consuming the seat blocks a replay of that teleport and blocks any other account. If Q7 allows the same account back in, that rejoin is a server check on the live session (same user id, session not finished, same private server). It is not a second use of client-supplied `TeleportData`.

The return trip is the same pattern in the other direction. The raid server writes a return ticket and teleports to the numeric overworld place id. `TeleportData` carries `ticketId`, `raidId`, and that player's user id. The record carries the outcome (`Win`, `Fail`, `Timeout`, or `Abandoned`), the departure CFrame, and the return spawn id. The overworld server applies Q4 only after that check. A client that fires a "send me home" remote with its own coordinates is ignored.

### Raid session

Server states: `WaitingForArrivals`, `InProgress`, `Won`, `Failed`, `TimedOut`, `Abandoned`.

- `WaitingForArrivals` lasts for the arrival window in Q5. A player is in only after the ticket check passes.
- If the window ends with zero validated players, the state becomes `Abandoned`. No win. That part is not optional.
- If some of the party have arrived and some have not, do not pick "start anyway" or "cancel" here. That is Q5. The server must not start `InProgress` with an unvalidated player either way.
- `Won` or `Failed` happens only when server code on the raid place says so. This spec does not define that fight. The call is server-only.
- If `InProgress` lasts longer than the timeout in Q5, the state becomes `TimedOut`.
- If every player is gone during `InProgress`, the state becomes `Abandoned`, not `Won`.
- A terminal state writes return tickets for players still there and teleports them to the overworld. Seats of players who already left are not turned into a win.

### Anti-exploit

- Remotes are created by the server and listed in `RemoteNames`. Clients only `WaitForChild`.
- Every remote is rate-limited per player with `packages/shared` `RateLimit` at 5 calls per 1 second, using `os.clock()` on the server.
- Join checks the server position against the entry volume. A remote that claims "I am at the entry" is not enough.
- Start checks leader, roster bounds, gate, and volume again at the end of the countdown.
- Place ids and the roster in the live teleport come from server config and server state.
- Ticket seats are single-use and bound to a user id. Another account cannot spend them.
- The raid server does not keep a player who fails the ticket check.
- The Studio mock cannot run in a published server. `RunService:IsStudio()` is read on the server. It is not a remote argument.
- No reward, currency, or inventory write exists in this spec. A client cannot grant one through these remotes.

## Remotes and data

Server creates these `RemoteEvent`s. No `RemoteFunction`. Rate limit is 5 per second per player unless noted. The server does not connect `OnServerEvent` for the events it only fires.

| Name | Direction | Arguments | Server check |
| --- | --- | --- | --- |
| `RequestJoinEntry` | Client to overworld server | `entryId` string | Player is inside the volume whose `EntryId` matches. Not already in a party. Passes Q2. |
| `RequestLeaveParty` | Client to overworld server | none | Player is in a gathering or countdown party. Leaving cancels an in-flight countdown. |
| `RequestStartRaid` | Client to overworld server | none | Sender is the leader. No countdown or teleport already running. Roster and gate pass. |
| `PartyUpdated` | Server to that party's clients | phase, leader user id, member user ids, countdown end timestamp or nil | Server ignores client fires. |
| `RaidNotice` | Server to one client | code: `CountdownCancelled`, `TeleportFailed`, `EntryRejected`, `RaidWon`, `RaidFailed`, `RaidTimedOut`, `RaidAbandoned` | Server ignores client fires. The client maps the code to text. It does not display raw strings from the wire. |

`RequestStartRaid` is also refused while a countdown or teleport is already running, so a flood cannot start two reservations.

Saved data: MemoryStore map `RaidTickets` only, with a TTL. This spec does not add a player DataStore, inventory, or currency. `packages/shared` does not change.

Server config (not replicated, not a remote): numeric `OverworldPlaceId`, numeric `RaidPlaceId`, plus the Q1 and Q5 numbers once Jamie sets them. Missing place ids or missing Q1/Q5 values mean the server will not reserve a server.

## Edge cases

| Case | What the server does |
| --- | --- |
| Teleport failed (`TeleportInitFailed`) for a player | That player stays in the overworld. Their seat on this ticket is revoked. The in-flight flag clears. `RaidNotice` `TeleportFailed`. Other members who already arrived stay subject to the arrival rules. No second teleport is left running. |
| Player leaves or disconnects after teleport is issued but before arrival | Not a win. The seat is not given to anyone else. Whether that same player may return to this reserved server is Q7. |
| Player disconnects during `InProgress` | Not a win. Q7 decides rejoin. If nobody is left, state becomes `Abandoned`. |
| Raid server empty after the arrival window | `Abandoned`. No rewards, no win. Late joiners fail the ticket check. |
| Roster changes during the countdown | Cancel the countdown. Do not teleport. `CountdownCancelled`. |
| Two parties, or a player in two parties | Reject the second join. |
| Leader starts twice | Ignore the second start. |
| Stranger uses a leaked access code or joins with no ticket | Remove them. Do not add them to the roster. |
| `TeleportData` party list does not match MemoryStore | Reject the arrival. |
| Same ticket replayed, or used by another account | Reject. The same account gets back in only if Q7 allows it, and only through the session check. |
| Return to an overworld server that has shut down | Still teleport to the overworld place. Q4's position rule runs on whichever overworld server receives them. Do not require the old JobId to succeed. |
| Published place id not configured | Do not call `TeleportService`. Tell the leader with `EntryRejected`. |

## Studio and CI

`TeleportService:ReserveServer` and `TeleportAsync` do not work in Studio. They error. Studio is not the playtest that proves the hop.

Split the work so CI still has something to run:

- Pure modules with no `TeleportService` and no DataModel: party roster, countdown decisions, ticket checks, raid session states. Lune tests in `games/open-world/tests/` cover the acceptance items that do not need a live teleport.
- A transport wrapper is the only code that calls `TeleportService`. In a published server it reserves and teleports. In Studio (`RunService:IsStudio()`) it does not call `TeleportService`. It records the place id, access code, and `TeleportData`, and hands that ticket to the session state machine in-process so a Studio play session can walk gathering, countdown, start, timeout, and return placement without a real hop.
- The Studio branch is absent from published servers because it is gated on `IsStudio()` on the server, not on a remote.

Jamie's real teleport check is two published places in one universe, after this spec is approved and implemented. That check is his playtest, not a CI job.

## Acceptance criteria

- [ ] A solo player at an entry can gather, start, and produce a server-built ticket whose roster is that player and whose `raidId` is `raid-arena`.
- [ ] A second player inside the same entry joins that party. A player who is not inside the volume, or who is already in a party, is rejected. CI uses a stand-in for Q1 with min 1 and max 2 and shows a third player is rejected. The live max is whatever Jamie sets in Q1, not the stand-in.
- [ ] The leader is the only one who can start. The countdown end time comes from the server. When the roster changes before it ends, no teleport record is created.
- [ ] Ticket checks reject a missing ticket, an expired ticket, a second use of the same seat, a user id not on the roster, and a `TeleportData` party list that does not match the MemoryStore record.
- [ ] The session does not enter `InProgress` for an unvalidated player. It becomes `TimedOut` when the Q5 timeout elapses in `InProgress`, and it becomes `Abandoned` (not `Won`) when the arrival window ends with zero validated players or the last player leaves. A test covers both the "start with whoever arrived" rule and the "cancel if anyone is missing" rule, and the live server uses whichever one Q5 picks.
- [ ] No remote accepts a win, a fail, a place id, a roster, or a return position. A client-fired `PartyUpdated` or `RaidNotice` does not change server state.
- [ ] The Studio transport records a reservation and does not call `TeleportService`. A Lune test covers that mock path and the ticket and session cases above.
- [ ] In published places, after implementation, Jamie sees a solo hop to a reserved raid-arena server and a return to the overworld under the Q4 rule. A player who was not on the ticket does not stay in that server. A forced teleport failure leaves the party in the overworld with `TeleportFailed` and no second hop in progress.

## Out of scope

- Combat, enemies, abilities, damage, and what counts as a win or a fail beyond "the raid server says so later."
- Rewards, inventory, currency, and DataStores for player progress. Q3 has to be answered before any of that is built. This spec does not smuggle a reward field into a grant.
- Other games, other raid places, and public matchmaking queues (unless Q6 says to add them).
- Changes to `packages/shared` beyond the existing `RateLimit` helper.
- Map art. The Grok Bot team places `RaidEntry` volumes and optional `ReturnSpawn` parts. This spec is the contract for those parts, not the geometry.
- Rejoining the exact overworld JobId as a guarantee. Best effort only. The hop must still succeed when that server is gone.

## Open questions for Jamie

No number below is chosen. The code PR waits until these are answered in this spec and `Status` is `approved`.

1. Party size. Solo (a party of one) is in scope. What is the maximum party size? Is the minimum ever above 1 for this entry?
2. Entry gating. Who is allowed to join the gathering: anyone in the volume, or is there a level, quest, item, key, fee, or cooldown between attempts? Say "anyone at the entry" if there is no extra gate.
3. Rewards handoff. On win, fail, and timeout, what is granted, if anything? Which server grants it: the raid server before the return teleport, or the overworld after it validates the return ticket? Until you answer, nothing is granted.
4. Return placement. On a successful return, put the player at the server-sampled spot they left from, or at that entry's `ReturnSpawn`? Is returning to the same overworld server required, or is any overworld server enough as long as the position rule runs?
5. Timers and missing members. How long is the countdown, how long may the raid server wait for arrivals, and how long is `InProgress` before timeout? If that wait ends and only some of the party arrived, start with the players who passed the ticket check, or cancel the raid?
6. Matchmaking. This spec sends only the party that gathered at the entry into the reserved server. Should the server also fill empty seats with players who are not at that entry?
7. Rejoin. If a member disconnects during the teleport or during the raid, may that same account rejoin that reserved server until the session ends, or is the seat closed?
8. Leaving early. If the leader drops during gathering or countdown, disband the party or promote someone else? May a player in the raid choose to leave before win, fail, or timeout?
