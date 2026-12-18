# Contributing to TRIPSO

## Design contract

`DESIGN.md` (repo root) is binding. Tokens on the old structure are
not implementation; compare screen by screen against the approved
preview before calling anything done.

## Product-designer flow (every feature)

1. Who is the user and what is the one job of this screen?
2. Preview/mock first for visual changes; Hussein approves direction.
3. Implement exactly as approved; walk the real app as a plain user
   (ar + en, light + dark, 320/360/390/402 widths, RTL arrows).
4. Goal test in user language (ar + en) for the journey touched.

## Design hill-climbing

Bounded rounds (max 3), criteria: clarity, identity, hierarchy, RTL
correctness, one-primary-action, consistency. One model, separate
critical lenses — reported honestly, never claimed as an external
panel. Screenshot the implemented app, not only the preview.

## Gates (stop at first failure, exact error)

1. `dart format` clean
2. `flutter analyze` zero new issues (CI pins Flutter 3.47.x and
   fails on any info)
3. Full tests vs master baseline; zero assertion failures
4. Build; state emulator vs device honestly (VM has no emulator)
5. CI green on latest commit before merge

## Rules

- No new package without Hussein's approval by name. Nothing paid.
- Secrets via `--dart-define`/CI secrets only, never in code.
- No `.github/workflows` edits from agents (GitHub App cannot write
  them; Hussein uploads via web UI). Propose changes in `docs/`.
- Refqa is outside blanket requests; TRIPSO changes only as approved.
