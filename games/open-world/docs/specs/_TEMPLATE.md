# Feature name

Status: draft
Game: games/open-world

## Goal

What this changes, in one or two sentences.

## Player-facing behavior

What the player sees and does. Include the place: overworld, raid arena, or both.

## Server / client split

What the server decides. What the client is allowed to ask. The client does not decide outcomes.

## Remotes and data

Each remote name (PascalCase), who fires it, the arguments, how they are validated, and the per-player rate limit. Say if anything is stored. Write "None." if there is no new remote or saved data.

## Edge cases

Death, disconnect, spam, a second player, the wrong place, an empty target. Add the cases that would cheat or break this feature.

## Acceptance criteria

- [ ] A player can …
- [ ] The server rejects …
- [ ] CI covers …

Each line is something Jamie can see in Studio or CI can run.

## Out of scope

What this spec does not change. Other games, other maps, and follow-up features belong here so they are not built "while we're here."
