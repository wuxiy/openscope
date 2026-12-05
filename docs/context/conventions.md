# Project Conventions

## Language Rule（强制）

- 项目自产文档默认中文：docs/logs、docs/input、docs/requirements、docs/backlog、docs/design、docs/architecture、docs/testing 等由项目填写的部分一律中文。
- 模板自带的英文指南/表格/占位说明保留英文（与上游模板对齐，便于 `age-init --update` 对照）。
- 技术名词、命令、代码标识符、URL 保持英文原样；AI 生成内容默认中文输出。

## Purpose

This file captures project-wide rules that AI agents should apply by default.

Keep it short. If a rule becomes detailed lookup material, move the detail to `docs/references/` and link it here.

## File-In / File-Out

单一出处见 `docs/agents/workflow.md`；根 `AGENTS.md` 行为硬规则保留一句：重要结论落文件，不留在 chat。

## Design Split

- Requirement/app behavior design belongs in `docs/requirements/` and `docs/design/`.
- Technical architecture design belongs in `docs/architecture/`.
- Cross-reference instead of duplicating the same rule in multiple docs.

## Review Rule

单一出处见 `docs/agents/planning-and-audit.md`（draft review 与 closure audit 规则）。

## Bug Rule

- Every non-trivial bug fix should add or update automated test coverage.
- If automated coverage is impossible, record the reason and manual proof.

## Comment Policy

- Prefer no comments by default.
- Add comments only when a local constraint is easy to misread and code alone is not enough.

## Verification Rule

- Keep verification commands current in `docs/context/project-context.md`.
- Do not report verification success for commands that were not actually run.
- Do not keep placeholder verification commands after copying the template.
