# open-world

Extends the root `AGENTS.md`. If they disagree inside `games/open-world/`, this file wins.

## Scope

Work only in `games/open-world/`. Touch `packages/shared` only when the spec says the change is shared, and then keep every game green.

## Places

| Place | Project | PlaceId attribute |
| --- | --- | --- |
| Overworld | `default.project.json` | `overworld` |
| Raid arena | `places/raid-arena/default.project.json` | `raid-arena` (from `RaidPlace.id`) |

The server creates `ReplicatedStorage.Remotes` and sets `PlaceId`. Clients must not create remotes or treat `PlaceId` as permission to do anything.

No combat, inventory, data stores, or teleports yet. Do not add them without an approved spec.

## Specs and handoffs

- Specs live in `docs/specs/`. Copy `_TEMPLATE.md`. Status stays `draft` until Jamie sets `approved`.
- Code PRs paste `docs/handoffs/_TEMPLATE.md` into the PR description.
- A behavior change updates the spec in the same PR. Chat is not the spec.

## Tests

`tests/run.luau` runs this game's specs under Lune. Add a case in the same PR as the code. Files Lune runs cannot require Roblox services.
