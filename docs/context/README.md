# Context Index

## Purpose

`docs/context/` holds the short, mandatory context AI agents should read before making non-trivial changes.

This directory is intentionally small. It exists because important project rules hidden under `docs/references/` are easy for AI agents to miss.

## Read These First

`project-context.md` is the entry point and is read for every task. Its Companion Context Files table routes the rest on demand:

- `ai-autonomy-policy.md` — before any task that changes code, model, or product behavior
- `codebase-map.md` — when locating code, making cross-module changes, or entering an unfamiliar area
- `source-of-truth-and-precedence.md` — when facts conflict or it is unclear which doc is authoritative
- `conventions.md` — before writing docs or code

## What Belongs Here

- current project context that should orient every AI session
- autonomy rules for when AI may proceed, plan, ask, research, or stop
- compact codebase routing that prevents repeated rediscovery
- source-of-truth and owner-doc precedence rules
- project-wide conventions that are not merely optional lookup material

## What Does Not Belong Here

- long design documents
- one-off analysis
- daily logs
- execution plans
- detailed reference tables

Put those in their owning directories and link to them from context only when needed.
