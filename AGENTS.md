# Agent rules

Read this file before editing. Codex loads it directly. Claude loads it from `CLAUDE.md`, Gemini from `GEMINI.md`, and Cursor from `.cursor/rules`. ChatGPT does not auto-load files: use the prompt in `docs/PIPELINE.md`, which tells it to read this.

Then open the one game you were asked to change and read its `AGENTS.md` and the spec. Game rules extend these. Inside that game, the game file wins if they disagree.

Do the work in files. Chat is not a spec, a handoff, or an approval.

## Game index

| Folder | What it is |
| --- | --- |
| `games/open-world` | First game. Working title "Open World". This repo did not name a title; the slug is `open-world`. |
| `games/_TEMPLATE` | Copy this to start a game. Not a game. CI still builds it so the copy stays valid. |

When you add a game, add a row here.

## Layout

- `games/<slug>/` — one game: `GAME.md`, `AGENTS.md`, `docs/specs/`, `docs/handoffs/`, `default.project.json`, `src/`, `places/raid-*/`, `tests/`
- `packages/shared` — pure Luau any game may mount. No place-specific rules. Files that tests require cannot use the `game` service.
- `docs/PIPELINE.md` — how Jamie runs a day
- `docs/REVIEW.md` — checklist for the reviewer model
- `rokit.toml` — pinned tools

Work in one game per task. Do not edit other games in the same PR. A shared-package change needs a spec and must keep every game green.

The overworld is `default.project.json`. Each raid is a separate Roblox place: `places/raid-<name>/default.project.json`. Do not commit `.rbxl` or `.rbxm`. Studio holds the place; Rojo syncs source.

## Server authority

The server decides what happens. The client only sends intent.

- Do not trust client damage, positions, inventory, cooldowns, currency, or "I hit them."
- Validate every remote argument: type, range, and that this player may do this.
- Rate-limit each remote per player with `RateLimit` from `packages/shared`. Default until a spec changes it: 5 calls per 1 second. Pass `os.clock()` from the server, never a client timestamp.
- The server creates every `RemoteEvent` and `RemoteFunction`. List the names in that game's `src/ReplicatedStorage/Shared/RemoteNames.luau`. Clients only `WaitForChild`.
- Prefer `RemoteEvent`. A `RemoteFunction` still validates on the server.
- No DataStores, teleports, or purchases unless the spec says so, and then only on the server.
- Raid combat stays in that raid's place. The overworld does not run raid combat.

## Naming

- Modules, types, and remote names: PascalCase (`RateLimit`, `RequestAbility`)
- Functions, locals, and parameters: camelCase (`placeId`, `allow`)
- The file name matches the module. Scripts end in `.server.luau` or `.client.luau`
- Game slugs and raid folders: lowercase and hyphenated (`open-world`, `places/raid-arena`)
- Tests: `tests/<Name>Spec.luau`, registered from `tests/run.luau`
- Write `--!strict`

## Lanes

| Lane | Owner | Does | Does not |
| --- | --- | --- | --- |
| Spec | ChatGPT | Writes `docs/specs/<feature>.md` from the template | Write gameplay code |
| Spec review | Claude / Claude Code | Checks the spec and edits the spec only | Implement the feature |
| Code | Codex | Implements the approved spec and opens the PR | Invent scope or edit other games |
| PR review | Gemini | Follows `docs/REVIEW.md` and posts a PR comment | Push fixes unless Jamie asks |
| Assets and maps | Grok Bot team | Overworld and raid places, layouts, and map assets | Change combat rules with no spec |
| Approve and playtest | Jamie | Sets the spec to `approved`, playtests in Studio, merges | Carry details between models by hand |

If an owner is unavailable, Jamie names the substitute in the spec. Two models do not edit the same branch.

## Workflow

1. Spec. Copy `games/<slug>/docs/specs/_TEMPLATE.md`. Status stays `draft`.
2. Claude reviews that file. Jamie sets `Status: approved` before any gameplay code.
3. Branch from `main`. One game, one spec.
4. Open a PR. The description is the handoff (`docs/handoffs/_TEMPLATE.md`): what changed, files, decisions, open questions, how to verify, next step, the spec path, and the acceptance criteria as checkboxes.
5. CI must be green. It runs StyLua, Selene, `rojo build` on that game's project files (every game, if `packages/` or the toolchain changed), and Lune tests. A missing handoff fails CI.
6. Gemini posts the review from `docs/REVIEW.md`. Fix blocking notes in this PR.
7. Jamie playtests the places the spec names, then merges.

## Definition of done

- The spec matches the code, including edge cases and out of scope.
- Every acceptance criterion is checked in the PR.
- CI is green.
- The review comment has no open blocking issue.
- The handoff is filled in.
- Jamie has playtested in Studio and merged.

## Toolchain

Rokit **1.2.0**. Tool versions are pinned in `rokit.toml`: Rojo 7.7.1, Selene 0.33.0, StyLua 2.6.0, Lune 0.11.2.

```bash
rokit install
cd games/open-world && rojo serve
rojo serve places/raid-arena/default.project.json
```

Install the matching Rojo plugin once: `rojo plugin install`.
