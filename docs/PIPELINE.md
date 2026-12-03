# How Jamie runs this

You approve specs and playtest in Studio. Models read the files below so you do not have to relay the details.

## One-time setup

1. Install [Rokit 1.2.0](https://github.com/rojo-rbx/rokit/releases/tag/v1.2.0), then in this repo run `rokit install`.
2. Run `rojo plugin install` once. That plugin must match Rojo 7.7.1 from `rokit.toml`.
3. In Roblox, create an empty place for the overworld and one empty place per raid. This repo does not store place files.
4. From `games/open-world`, run `rojo serve` and connect the plugin. For the raid, run `rojo serve places/raid-arena/default.project.json` and connect that place.
5. On GitHub, after this repo's `ci` check has run once: Settings → Rules → Rulesets (or Branches → branch protection) for `main`. Require a pull request, and require the status check named `ci`. Leave yourself as the person who merges after playtest. Optional: require conversation resolution so review threads get closed before merge.

Actions must be enabled for the repo (Settings → Actions). They are on for a normal public repo.

## Where a feature starts

Write the spec in the game folder, not in chat:

`games/<slug>/docs/specs/<feature>.md`

Copy that game's `docs/specs/_TEMPLATE.md`. The current game is `games/open-world/`. Status stays `draft` until you change it to `approved`.

## What you paste to each model

Swap the slug and the spec name. Every prompt names the folder.

### ChatGPT (write the spec)

```
Work only in games/open-world/. Read AGENTS.md, games/open-world/AGENTS.md, and games/open-world/docs/specs/_TEMPLATE.md first.
Write the spec at games/open-world/docs/specs/<feature>.md for: <what the player can do>.
Fill every section, with acceptance criteria as checkboxes. Do not write gameplay code. Stop so Jamie can approve the spec.
```

### Claude Code (review the spec)

```
Work only in games/open-world/. Read AGENTS.md, games/open-world/AGENTS.md, and games/open-world/docs/specs/<feature>.md first.
Review the spec. Check the server/client split, remotes, rate limits, edge cases, and acceptance criteria. Edit the spec file only, or say it is ready for Jamie. Do not write gameplay code.
```

You read the spec and set `Status: approved` when it matches what you want to playtest. Code does not start before that.

### Codex (write the code and open the PR)

```
Work only in games/open-world/. Read AGENTS.md, games/open-world/AGENTS.md, and games/open-world/docs/specs/<feature>.md first.
Implement that approved spec only. Branch from main. Open a pull request whose description is the handoff in games/open-world/docs/handoffs/_TEMPLATE.md, with the spec path and each acceptance criterion as a checklist. Do not expand scope.
```

### Gemini (review the PR)

```
Work only in games/open-world/. Read AGENTS.md, games/open-world/AGENTS.md, docs/REVIEW.md, and games/open-world/docs/specs/<feature>.md first.
Review the open pull request against the spec. Post findings as a PR comment using the template in docs/REVIEW.md. Do not push code.
```

### Grok Bot team (maps and raid places)

```
Work only in games/open-world/. Read AGENTS.md, games/open-world/AGENTS.md, games/open-world/GAME.md, and the spec first.
Build or update the map the spec names (overworld or places/raid-<name>). Do not change combat rules, remotes, or other games. Hand back the place name and what you need Jamie to connect in Studio.
```

## When a PR is ready for you

Playtest only when all three are true:

1. The GitHub check `ci` is green (StyLua, Selene, Rojo build, tests, and the handoff sections).
2. The Gemini comment says review passed, and every acceptance criterion is pass.
3. Those same criteria are checked on the PR.

Then playtest the places the spec names, in Studio, with Rojo connected. Merge if it matches the spec. If it does not, say what failed in the PR; do not re-explain the feature in a fresh chat.

On a pull request, CI builds and tests only the games whose files changed. A change under `packages/`, `scripts/`, or the toolchain files builds every game, including `games/_TEMPLATE`. Pushes to `main` build every game.

## New game

Copy `games/_TEMPLATE` to `games/<slug>`, follow that folder's `AGENTS.md`, and add a row to the index in the root `AGENTS.md`.
