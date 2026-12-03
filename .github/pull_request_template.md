<!--
Fill every section. CI fails if a heading is missing, a section is empty,
the game line is still games/SLUG, or the spec path is not a real file.
Game line: games/<slug> or repo
Spec line: games/<slug>/docs/specs/<feature>.md or docs/<file>.md
Same fields: games/<slug>/docs/handoffs/_TEMPLATE.md
-->

## Game

games/SLUG

## Spec

games/SLUG/docs/specs/NAME.md

## Handoff

### What was done

### Files changed

### Decisions

### Open questions

None.

### How to verify

### Next step

## Acceptance criteria

Copy each acceptance criterion from the spec:

- [ ]

## Checklist

- [ ] Work stays in one game folder, or in packages/shared when the spec says so
- [ ] The spec linked above is the source of truth for this PR
- [ ] Handoff sections are filled in
- [ ] The server validates remotes and rate-limits them. The client does not decide outcomes
- [ ] CI is green (stylua, selene, rojo build, tests)
- [ ] The review in docs/REVIEW.md is posted, and blocking notes are fixed
- [ ] Ready for Jamie to playtest in Studio
