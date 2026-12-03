# _TEMPLATE

Extends the root `AGENTS.md`. This folder is a starter, not a game. Do not build gameplay here.

## New game

1. Copy `games/_TEMPLATE` to `games/<slug>` (lowercase, hyphenated).
2. Replace the title, slug, Rojo `name` fields, and `RaidPlace.id`.
3. Rename `places/raid-example` to `places/raid-<name>` and point `tests/RaidPlaceSpec.luau` at that folder and id.
4. Rewrite `GAME.md` (pitch, maps, status) and this `AGENTS.md` so the places match the game.
5. Add a row to the game index in the root `AGENTS.md`.
6. Open a PR. CI builds and tests the new folder.

## What you get

The same shape as a real game: `GAME.md`, this file, `docs/specs/`, `docs/handoffs/`, `default.project.json`, `src/`, one example raid place, and `tests/`. Shared Luau stays in `packages/shared`. Server rules in the root `AGENTS.md` already apply.
