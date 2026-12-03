# Open World

Working title. This repo did not name a game, so the slug is `open-world`. Rename the folder only in a PR that also updates the index in the root `AGENTS.md`.

## Pitch

An open-world anime game. Players spend their time in one overworld. Raid fights run in separate Roblox places so a raid can restart without taking down the overworld.

## Maps

| Map | Rojo project | Status |
| --- | --- | --- |
| Overworld | `default.project.json` | Skeleton. Syncs server, shared modules, and the client bootstrap. No world geometry in git. |
| Raid arena | `places/raid-arena/default.project.json` | Separate place. No encounter yet. `RaidPlace.id` is `raid-arena`. |

Geometry and lighting live in Studio. This repo syncs Luau. The Grok Bot team owns maps. A spec names what the map must support.

## Status

Pre-production. Tooling and place sync only. No abilities, items, enemies, or story.

## Read next

`AGENTS.md` in this folder, then `docs/specs/README.md`.
