# Source Of Truth And Precedence

## Purpose

This file defines which artifact answers which question.

Use it to avoid mixing stable truth, execution notes, and historical context.

## Precedence By Question

### What should be built now?

Primary source:

- `docs/requirements/`

Support sources:

- `docs/input/`
- `docs/discussions/`

Rule:

- `docs/input/` preserves raw source material
- `docs/requirements/` is the implementation-ready interpretation
- if they differ, update the requirement file explicitly instead of silently relying on chat memory

### What is the current supported app behavior?

Primary source:

- `docs/design/`

Rule:

- `docs/design/` owns app-layer feature, flow, role, and page behavior
- feature requirement files may drive changes, but stable app behavior should converge into owner docs under `docs/design/`

### What is the current supported technical structure?

Primary source:

- `docs/architecture/`

Rule:

- `docs/architecture/` owns technical boundaries, module responsibilities, and cross-cutting implementation rules

### How should this slice be executed and closed?

Primary source:

- `docs/plans/`

Rule:

- plans are execution contracts, not long-term owner docs

### What actually happened during execution?

Primary source:

- `docs/logs/`

Support sources:

- `docs/testing/`
- `docs/bugs/`
- `docs/audits/`
- `docs/retrospectives/`

### What should future AI sessions learn from repeated failures?

Primary source:

- mechanized checks in `tools/` and `.github/workflows/`
- `docs/lessons/`

Rule:

- a recurring failure mode is converted into a check (`tools/verify-docs.sh`, `tools/verify-links.sh`, CI) before any prose is written
- use `docs/lessons/` for reusable engineering lessons and cautionary patterns that cannot be mechanized

## Conflict Resolution

- If raw input and synthesized requirements disagree, update `docs/requirements/` or reopen clarification before coding.
- If requirements and owner docs disagree, decide whether the requirement changes the supported baseline; then update `docs/design/` or `docs/architecture/` explicitly.
- If live code and owner docs disagree, treat it as either implementation drift or stale docs; do not silently choose one.
- If resolving a conflict changes user-visible behavior, data/model shape, API behavior, auth/permission behavior, or external integration behavior, stop and ask for confirmation.
- If verification fails, the plan is not closed even if implementation appears complete.

## Legacy Or Stale-Docs Mode

Use this mode when `docs/context/project-context.md` marks documentation freshness as `stale`, `unknown`, or `partially stale` for the active slice.

- Live code and executable contracts are evidence of current behavior, not automatically desired behavior.
- Owner docs are intended attractors only after they are revalidated against live code, requirements, and human/product intent.
- Before changing behavior, classify each conflict as `implementation drift`, `doc drift`, or `intentional legacy behavior` in a requirement, discussion, analysis, or plan file.
- AI autonomy defaults to `research-only` or `plan-first` until a baseline audit or human confirmation records what should be preserved versus changed. For `partially stale`, this restriction applies only to slices whose requirement, owner doc, codebase-map route, or touched code area has not been verified fresh.
- Do not "fix" code to match stale docs or rewrite docs to match code without recording the drift classification.

## Simple Rule Of Thumb

- stable behavior and structure belong in owner docs
- execution belongs in plans and logs
- history and diagnosis belong in bugs, audits, testing notes, retrospectives, and lessons
