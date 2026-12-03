# PR review

Gemini (or the model Jamie named in the spec) runs this after CI is green. The author of the PR does not review their own code. Post one PR comment. Do not push fixes unless Jamie asks.

Read, in order:

1. Root `AGENTS.md`
2. `games/<slug>/AGENTS.md`
3. The spec linked in the PR
4. The diff

## Checklist

- The PR names one game, or `repo` for shared-only work, and the diff stays there. `packages/shared` is allowed only when the spec says so.
- The spec file exists, `Status` is `approved` (or the PR updates the spec in the same change), and the code does not add behavior the spec calls out of scope.
- Walk every acceptance criterion. Mark pass or fail. A fail is blocking.
- Server authority: the client does not decide damage, inventory, positions, or cooldowns. New remotes are server-created, listed in `RemoteNames`, validated, and rate-limited per player.
- Raid logic is in that raid's place project, not in the overworld.
- Tests cover new pure Luau. Rojo project paths still point at real folders.
- The handoff sections are filled in and match the diff.

## Comment to post

```markdown
## Review

Game: games/<slug>
Spec: games/<slug>/docs/specs/<feature>.md

### Acceptance criteria
- pass — <criterion> — <file or behavior that shows it>
- fail — <criterion> — <what is missing>

### Blocking
- None.

### Notes
- None.

Review passed.
```

Use `Review passed` only when every criterion is pass and Blocking is none. If anything failed, omit that line and list the fails under Blocking.

Post the comment on the PR (`gh pr comment <number> --body-file review.md`, or the GitHub review box). Jamie playtests after this comment says review passed and the `ci` check is green.
