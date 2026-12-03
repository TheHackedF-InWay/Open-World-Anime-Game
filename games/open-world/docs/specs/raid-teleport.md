# Raid teleport

Status: approved
Game: games/open-world

Jamie approved these decisions. This spec is the exception to the line in `games/open-world/AGENTS.md` that says not to add teleports or DataStores yet. Combat is still a later spec. The fight is not defined here. The raid server is what records win or fail.

Tunable constants live in one server config module. Change the values there. Do not scatter them. Shipped defaults:

| Constant | Default | Meaning |
| --- | --- | --- |
| `PartyMin` | 1 | Smallest party that can start. Solo is a party of one. |
| `PartyMax` | 8 | Largest party, including players pulled from the queue. |
| `CountdownSeconds` | 15 | Countdown after the leader starts, before lock-in. |
| `ArrivalWindowSeconds` | 30 | How long the raid server waits after the first validated arrival. Then it starts with whoever is there. |
| `EmptyServerSeconds` | 45 | If nobody valid arrives, end the session. Slightly longer than the arrival window so a slow first teleport still counts. |
| `RaidTimeoutSeconds` | 600 | `InProgress` length before timeout (10 minutes). |
| `TicketTtlSeconds` | 90 | MemoryStore life of a ticket. Covers the hop plus the arrival window. |
| `QueuePollSeconds` | 1 | How often an overworld server looks for match assignments for players in that server. |
| `RaidKeyItemId` | `"RaidKey"` | Item that gates entry. Count is persisted. |
| `RewardSetFull` | `RaidToken` x 3 | Granted on win. |
| `RewardSetPartial` | `RaidToken` x 1 | Granted on fail or timeout. |
| `EarlyLeaveRewards` | none | Default. Leaving early or disconnecting grants nothing. |

`RewardSetFull` and `RewardSetPartial` are the live tables. Tests may use a stand-in table. The live server uses these.

## Goal

A player with a raid key, alone or in a party of up to 8, enters the raid-arena reserved server from an overworld entry. Empty seats fill from a cross-server queue. The raid starts with whoever actually arrived, runs until win, fail, or timeout, grants rewards on the raid server, and sends players back to the overworld. The server builds every fact that crosses the teleport. The client cannot choose the destination, the roster, the key, or the result.

## Player-facing behavior

Places: overworld (`default.project.json`, place id attribute `overworld`) and raid arena (`places/raid-arena/default.project.json`, `RaidPlace.id` = `raid-arena`).

1. The player walks into an entry volume in the overworld. The Grok Bot team places that volume. Walking in does not teleport anyone.
2. They confirm they want to enter. The server checks that they hold at least one `RaidKey`. The key is not taken yet. If they are alone, they are a party of one and the leader. If others are already gathering at that same entry, they join that party. A party cannot grow past 8 at the stone. Further players use the queue.
3. A player who is not in that volume can join the queue for `raid-arena`. They also must hold a key. Queuing does not take the key. They wait until some entry party locks in with an empty seat.
4. The leader starts a 15 second countdown. The party sees one server-owned countdown. If the leader leaves before teleport, the next player in join order becomes leader and the countdown keeps going.
5. When the countdown ends, the server checks the party again, fills empty seats from the queue up to 8, takes one key from each player who is actually teleported, and sends them to a reserved server of raid-arena.
6. The raid starts after the arrival window, with whoever passed the ticket check. Missing members are not waited on past that window.
7. The raid runs until the server records a win, a fail, or the 10 minute timeout. This spec does not say what the fight is.
8. The raid server saves rewards, then sends the player home. It tries the overworld server they left. If that fails, it sends them to any overworld server. They stand where they were when they teleported out. They see win, fail, or timeout. Disconnect and early leave pay nothing.

What the player sees when it goes wrong:

- No key: they are told `EntryRejected` and stay put. Nothing is consumed.
- Teleport failed: they stay in the overworld, the key is refunded, and they see `TeleportFailed`. They can try again.
- Disconnect after a successful teleport: the seat is closed. They do not rejoin that raid. No rewards.
- Leave early from inside the raid: they go back to the overworld and get nothing.
- The raid server gets no valid player: nothing is won, and the session ends.
- A stranger lands in the reserved server: they are removed.

## Server / client split

The overworld server and the raid server are different processes. Memory on one is not visible to the other. `TeleportData` is carried across and is still not trusted. The destination checks it against a MemoryStore record a server wrote. Keys and rewards go through DataStore `UpdateAsync` on the raid or overworld server, never through a client argument.

### Who decides what

| Decision | Owner |
| --- | --- |
| Roster, leader, countdown | Overworld server that owns the entry party |
| Inside the entry volume | That server, using the character position |
| Queue order and who was claimed | MemoryStore. Any overworld server may claim. A claim is exclusive. |
| Key held, key consumed, key refunded, rewards | Server `UpdateAsync` on the player profile. The client does not send counts. |
| Place ids, access code, origin JobId, departure CFrame | Written by a server. Never taken from a remote. |
| Who may stay in the raid | Raid server, after the MemoryStore ticket check |
| Win, fail, timeout, early leave | Raid server only |
| Screen text | Client maps server codes to text |

The client may send only intent: join this entry, leave the party, join the queue, leave the queue, leader starts, leave the raid early. It may not send a place id, a user id list, a position, a key count, a countdown time, or an outcome.

### Entry volume

Parts tagged `RaidEntry` (CollectionService). Attribute `EntryId` is a non-empty string. This raid is `raid-arena`. Optional child part `ReturnSpawn` is only a fallback if the saved departure CFrame is missing.

On `RequestJoinEntry`, the server finds which volume contains the `HumanoidRootPart`. If none does, reject. If `entryId` does not match that volume, reject.

### Key

Profile DataStore `OpenWorldProfile`, key = user id string. Field `items[RaidKeyItemId]` is a number.

- Join party and join queue both require `items[RaidKey] >= 1` at that moment. They do not decrement it.
- Confirmed teleport is the consume point. Immediately before `TeleportAsync` for that player, `UpdateAsync` decrements by 1. If the count is already 0, that player is not teleported.
- `TeleportInitFailed` for that player refunds 1 with `UpdateAsync`. No refund after they have arrived, left early, or disconnected.
- The same `UpdateAsync` is the only writer. Two servers cannot both consume the last key: the update that sees 0 does not decrement and does not teleport.

### Gathering, countdown, and promotion

- The first player to join an idle entry is the leader.
- A player in a party or in the queue cannot join the other. One commitment at a time.
- Solo is a party of one. That player is the leader. `PartyMin` is 1, so they can start.
- `RequestStartRaid` works only for the leader, only when the roster length is between `PartyMin` and `PartyMax`, and only when every member still has a key and is still inside the volume.
- Countdown end time is `workspace:GetServerTimeNow() + CountdownSeconds`. The client renders that timestamp. It does not send "countdown finished."
- If the leader leaves before teleport, the earliest remaining member in join order becomes leader. The countdown keeps running.
- Any other member may leave before teleport. They are removed. The countdown keeps running while at least one member remains.
- If the party hits 0, cancel. Do not claim the queue. Do not reserve a server.
- When the countdown ends, drop anyone who left the volume or lost their key. If nobody local remains, cancel. Otherwise lock in.

### Queue

MemoryStore sorted map `RaidQueue/raid-arena`. Score is `queuedAt` (FIFO). Value is user id, source JobId, source place id.

A second map `RaidClaim/{userId}` holds the claim: `ticketId`, access code, private server id, raid place id, `expiresAt`. A user id can be claimed once. `UpdateAsync` that sees an existing unexpired claim fails, so two parties cannot take the same player.

At lock-in the entry server:

1. Revalidates the local party.
2. Open seats = `PartyMax - local count`.
3. Reads the front of the sorted map and claims up to that many user ids. Skip a user id already in the local party. Stop at 8 total.
4. Removes claimed ids from the sorted map only after the claim write succeeds.
5. Claimed players on this same server are added to the teleport list after their key consume.
6. Claimed players on another server are not teleported by this server. Their server sees the claim.

Every overworld server, every `QueuePollSeconds`, checks claims for user ids currently in that server. When it finds one, it consumes the key and teleports that player with the same access code and the same `ticketId`. If the player left the experience before that, the claim expires with the ticket and the key is not consumed.

A failed teleport refunds the key and does not put them back on the queue. They may queue again themselves.

The queue never starts a raid by itself. An entry party of at least `PartyMin` is what reserves the server.

### Reserved server

1. `TeleportService:ReserveServer` with the numeric raid place id from server config. One reservation per lock-in. Access codes are not reused.
2. Write the MemoryStore ticket, consume keys for local players, then `TeleportAsync` with `SetReservedServerAccessCode` and `SetTeleportData`.
3. Other servers do the same teleport for players they claimed, using the access code on the claim.
4. If either numeric place id is missing, refuse. Do not take a place id from the client.
5. Both places are published in one universe.

### TeleportData and the ticket

`TeleportData` is small and untrusted:

- `ticketId`
- `raidId` (`"raid-arena"`)
- `partyUserIds` (the locked roster, local party plus claimed queue players)

MemoryStore hash map `RaidTickets`, key `ticketId`, TTL `TicketTtlSeconds`:

- `ticketId`, `partyId`, `leaderUserId`, `partyUserIds`
- `raidId` = `"raid-arena"`
- `entryId`
- `sourceJobId`, `sourcePlaceId` (the overworld instance the entry party left)
- `departureCFrame` per user id, sampled on the server at that player's teleport
- `returnSpawnId` when the entry has a `ReturnSpawn`
- `privateServerId`, `accessCode`
- `issuedAt`, `expiresAt`
- per-user `consumed` flag

CFrames stay in MemoryStore. They are not put in `TeleportData`.

On arrival the raid server reads `Player:GetJoinData().TeleportData` on the server and loads `RaidTickets[ticketId]`. It accepts the player only if:

- the record exists and has not expired
- `raidId` is `raid-arena` and matches
- `partyUserIds` matches the record exactly
- this user id is on the record
- this seat is not consumed

Then it marks the seat consumed. A failed check removes the player (teleport to the overworld if possible, otherwise kick). No reward.

There is no rejoin. A consumed seat stays closed. A disconnect does not clear it. Replaying `TeleportData` fails the consumed check.

### Raid session

States: `WaitingForArrivals`, `InProgress`, `Won`, `Failed`, `TimedOut`, `Abandoned`.

- The arrival clock starts when the first player passes the ticket check.
- When `ArrivalWindowSeconds` has passed, if one or more players are validated, state becomes `InProgress` with that set. Players who are not in yet are not in the raid. Their seats stay consumed. They do not get a late join.
- If `EmptyServerSeconds` passes with zero validated players, state becomes `Abandoned`. No rewards.
- `Won` or `Failed` happens only when server code on the raid place says so. That call is not a remote.
- If `InProgress` lasts `RaidTimeoutSeconds`, state becomes `TimedOut`.
- If every validated player is gone during `InProgress`, state becomes `Abandoned`. That is not a win and not a partial clear.
- `RequestLeaveRaid` on a player still in `InProgress` sets that player to early leave, returns them, and does not change the others. If they were the last player, the session becomes `Abandoned`.

### Rewards

The raid server grants rewards before the return teleport. Same profile `UpdateAsync` as the key:

- `Won` adds `RewardSetFull`
- `Failed` or `TimedOut` adds `RewardSetPartial`
- `Abandoned`, disconnect, and early leave add nothing

Idempotency: `raidGrants[ticketId] = { outcome, applied = true }` is written in that same update. If `ticketId` is already there, add nothing again. A retry, a double teleport, or the overworld finishing a grant the raid server started cannot double items.

If the DataStore call fails, retry, then still return the player. The grant record is what a later login or the overworld return path completes. Both call the same update. The outcome stored on the return ticket is what they apply, and the first successful update wins.

Early leave writes `raidGrants[ticketId]` with empty rewards so a later bug cannot treat that ticket as an ungranted win. This empty grant is the default. It is the one rewards choice marked as a default rather than a content pass.

### Return

The return ticket uses the same MemoryStore pattern. `TeleportData` carries `ticketId`, `raidId`, and that user id. The record carries the outcome, that player's `departureCFrame`, `sourceJobId`, and `sourcePlaceId`.

Order:

1. `TeleportService:TeleportToPlaceInstance` to `sourcePlaceId` and `sourceJobId`, with the return `TeleportData`.
2. If that errors or `TeleportInitFailed` fires, `TeleportAsync` to the overworld place id with no instance id (any server), same return ticket.

The overworld server accepts the player only after the return ticket check. It then moves them to `departureCFrame`. If that CFrame is missing, it moves them to the entry's `ReturnSpawn` when that part exists. A client "send me home" remote with its own coordinates is ignored.

A player who disconnected gets neither the return teleport nor a reward. Their next join is a normal overworld join.

### Anti-exploit

- The server creates every remote and lists it in `RemoteNames`. Clients only `WaitForChild`.
- Each client-to-server remote is rate-limited per player with `packages/shared` `RateLimit` at 5 calls per 1 second, using `os.clock()` on the server.
- Join checks the server position against the volume. A remote that only claims "I am at the entry" is rejected.
- Start checks leader, size, key, and volume again at lock-in.
- Queue claims are exclusive in MemoryStore. The client does not send the roster that gets teleported.
- Key consume and reward grant are `UpdateAsync` on the server. Item counts in remotes are ignored.
- Seats are single-use and bound to a user id. No rejoin.
- The Studio mock cannot run in a published server. `RunService:IsStudio()` is read on the server. It is not a remote argument.
- `PartyUpdated` and `RaidNotice` are server-to-client. The server does not connect `OnServerEvent` for them.

## Remotes and data

Server creates these `RemoteEvent`s. No `RemoteFunction`. Rate limit is 5 per second per player. The server ignores client fires of the two events it only sends.

| Name | Direction | Arguments | Server check |
| --- | --- | --- | --- |
| `RequestJoinEntry` | Client to overworld server | `entryId` string | Inside the matching volume. Holds a key. Not in a party or the queue. Party is under `PartyMax`. |
| `RequestLeaveParty` | Client to overworld server | none | In a gathering or countdown. Leaving promotes the leader if they were the leader. |
| `RequestJoinQueue` | Client to overworld server | none | Holds a key. Not in a party or already queued. |
| `RequestLeaveQueue` | Client to overworld server | none | This user id is in the queue and not yet claimed. |
| `RequestStartRaid` | Client to overworld server | none | Sender is the current leader. Size and key and volume pass. No countdown or teleport already running. |
| `RequestLeaveRaid` | Client to raid server | none | Player is validated and the session is `InProgress`. Early leave, no rewards. |
| `PartyUpdated` | Server to the local party | phase, leader user id, member user ids, countdown end or nil | Display only. |
| `RaidNotice` | Server to one client | `CountdownCancelled`, `TeleportFailed`, `EntryRejected`, `RaidWon`, `RaidFailed`, `RaidTimedOut`, `RaidAbandoned`, `EarlyLeave` | Client maps the code to text. It does not display raw strings from the wire. |

`RequestStartRaid` cannot start a second reservation while one countdown or teleport is in flight.

Data:

- DataStore `OpenWorldProfile` keyed by user id: `items`, `raidGrants`.
- MemoryStore sorted map `RaidQueue/raid-arena`.
- MemoryStore map `RaidClaim/{userId}`.
- MemoryStore hash map `RaidTickets`.
- `packages/shared` does not change. Use the existing `RateLimit`.

Server config is not replicated and is not a remote: numeric `OverworldPlaceId`, numeric `RaidPlaceId`, and the constants table above. Missing place ids mean the server will not reserve.

## Edge cases

| Case | What the server does |
| --- | --- |
| No key at join, queue, or lock-in | Reject that player. Do not consume. `EntryRejected` when the action was theirs. |
| Teleport failed for one player | They stay in the overworld. Refund 1 key. Clear their in-flight teleport. `TeleportFailed`. Everyone who already arrived stays on the arrival rules. |
| Leader leaves before teleport | Promote the next member by join order. Keep the countdown. Cancel only if the party is empty. |
| Member leaves before teleport | Remove them. Keep the countdown if someone remains. Their empty seat can be filled from the queue at lock-in. |
| Queue player claimed by two parties | The second claim fails. |
| Queue player disconnected before their server teleports them | Claim expires with the ticket. Key is not consumed. |
| Disconnect after a successful arrival | Seat stays consumed. No rejoin. No reward. If they were the last player, `Abandoned`. |
| Partial arrival | When the arrival window ends, `InProgress` with the validated set only. |
| Zero arrivals | `Abandoned` after `EmptyServerSeconds`. No rewards. |
| Early leave | Return them. Grant nothing. Write the empty `raidGrants` row. |
| Stranger or replayed ticket | Remove them. |
| `TeleportData` party list disagrees with MemoryStore | Reject the arrival. |
| `TeleportToPlaceInstance` fails on the way home | `TeleportAsync` to any overworld server with the same return ticket. |
| Saved CFrame missing | Place them on `ReturnSpawn` if that part exists. |
| Place id not configured | Do not call `TeleportService`. Do not consume keys. |
| Reward `UpdateAsync` retried | Second time sees `raidGrants[ticketId]` and adds nothing. |

## Studio and CI

`ReserveServer`, `TeleportAsync`, and `TeleportToPlaceInstance` do not work in Studio. They error. Studio does not prove the hop.

- Pure modules with no `TeleportService` and no DataModel: roster, promotion, countdown lock-in, queue claim, ticket checks, session states, key consume and refund, reward idempotency. Lune tests in `games/open-world/tests/` drive an in-memory stand-in for the DataStore and MemoryStore.
- One transport wrapper is the only caller of `TeleportService`. In a published server it reserves and teleports. In Studio (`RunService:IsStudio()`) it does not call `TeleportService`. It records place id, access code, and `TeleportData`, and hands that ticket to the session state machine in-process.
- The Studio branch is gated on `IsStudio()` on the server, not on a remote.

Jamie's real teleport check is two published places in one universe. That check is his playtest, not a CI job.

## Acceptance criteria

- [ ] A solo player inside the entry, holding a `RaidKey`, can start and produce a server-built ticket whose roster is that player and whose `raidId` is `raid-arena`. The key count does not change until the confirmed teleport, then it drops by 1.
- [ ] A second player inside the same entry joins that party. A player outside the volume, a player with no key, and a ninth player at the stone are rejected. `PartyMin` is 1 and `PartyMax` is 8.
- [ ] Only the current leader can start. The countdown end time comes from the server and is 15 seconds in the shipped config. If the leader leaves, the next member by join order is leader and the countdown continues. If the roster hits 0, no ticket is written.
- [ ] At lock-in, empty seats up to 8 are claimed FIFO from `RaidQueue/raid-arena`. A user id cannot be claimed twice. A claimed player on another server is teleported by that server, not by the entry server.
- [ ] Ticket checks reject a missing ticket, an expired ticket, a consumed seat, a user id not on the roster, and a `TeleportData` party list that does not match MemoryStore. A disconnect does not clear the seat.
- [ ] `TeleportInitFailed` refunds that player's key. Arrival, early leave, and disconnect do not.
- [ ] After the arrival window the session is `InProgress` with only the validated players. Zero validated players becomes `Abandoned`. `InProgress` becomes `TimedOut` after `RaidTimeoutSeconds`. The last player leaving becomes `Abandoned`, not `Won`.
- [ ] Win grants `RewardSetFull` (3 `RaidToken`). Fail and timeout grant `RewardSetPartial` (1 `RaidToken`). Early leave and disconnect grant nothing and still write `raidGrants[ticketId]`. A second grant for the same ticket adds nothing. The raid server is what runs the update.
- [ ] Return tries `TeleportToPlaceInstance` with the stored origin place id and JobId, then falls back to any overworld server. The overworld places them at the saved departure CFrame.
- [ ] No remote accepts a win, a fail, a place id, a roster, a key count, or a return position. Client fires of `PartyUpdated` or `RaidNotice` do not change server state.
- [ ] The Studio transport records a reservation and does not call `TeleportService`. Lune covers the roster, queue claim, ticket, key, reward, and session cases above.
- [ ] In published places, Jamie sees a solo hop into a reserved raid-arena server and a return that tries the same overworld server first. A player who was not on the ticket does not stay. A forced teleport failure refunds the key and does not start a second hop.

## Out of scope

- Combat, enemies, abilities, and what calls win or fail. A later spec calls the server outcome. This spec only stores the result and pays the table for it.
- A full inventory, shops, or currencies beyond `RaidKey` and `RaidToken` on `OpenWorldProfile`.
- Other games and other raid ids. The queue and ticket are keyed by `raid-arena` so another raid can be added later without changing this flow.
- Public servers for the raid. The raid runs on the reserved server only.
- Rejoin after disconnect.
- Rewards for early leave. The default is none.
- Map art. The Grok Bot team places `RaidEntry` volumes and optional `ReturnSpawn` parts.
- Changes to `packages/shared`.
