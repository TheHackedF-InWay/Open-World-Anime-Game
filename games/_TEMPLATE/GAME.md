# Game template

Copy this folder to `games/<slug>` to start a game. Do not ship `_TEMPLATE`.

## Pitch

Replace this with one paragraph: who the player is, what they do in the overworld, and which fights happen in separate raid places.

## Maps

| Map | Rojo project | Status |
| --- | --- | --- |
| Overworld | `default.project.json` | Rename the Rojo `name` field. Skeleton sync only. |
| Example raid | `places/raid-example/default.project.json` | Rename the folder to `places/raid-<name>` and set `RaidPlace.id` to the same name. |

Add a row for every raid place. Geometry stays in Studio. The Grok Bot team owns maps once a spec says what the map must support.

## Status

Template. Not a game. After you copy it, set this to pre-production or whatever is true, and list what already exists.

## Read next

`AGENTS.md` in this folder, then the root `AGENTS.md`.
