# OpenScope Docs Index

## Purpose

This `docs/` tree is the durable memory and routing surface for `OpenScope`.

- start here before making workflow, requirement, design, or implementation changes
- prefer the smallest file that answers the current question
- keep durable conclusions in files, not only in chat

## Routing Authority

- `docs/index.md` owns navigation and directory responsibilities
- `AGENTS.md` is the root entry: it holds the must-read gate and routes execution rules to `docs/agents/`
- `docs/design/` and `docs/architecture/` own the stable project attractor

## Read This First

| If you need to...                                    | Read this first                                     | Then read                                        |
| ---------------------------------------------------- | --------------------------------------------------- | ------------------------------------------------ |
| Understand mandatory AI context and current state    | `docs/context/project-context.md`                   | its Companion Context Files table                |
| Understand the lightweight default workflow          | `docs/agents/workflow.md`                           |                                                  |
| Choose the next AI-ready work item                   | `docs/backlog/README.md`                            | `docs/context/ai-autonomy-policy.md`             |
| Author or update a roadmap the mission engine consumes | `docs/backlog/00-roadmap-authoring-guide.md`      | the mission's `roadmapPath` file                 |
| Understand the project goal and product shape        | `docs/architecture/project-vision.md`               | root 《项目架构》                                 |
| Understand the current technical baseline            | `docs/architecture/system-baseline.md`              | `docs/architecture/module-boundaries.md`         |
| Understand owner-doc precedence                      | `docs/context/source-of-truth-and-precedence.md`    | the relevant owner doc                           |
| Start or review a non-trivial implementation         | `docs/agents/planning-and-audit.md`                 | `docs/plans/00-plan-authoring-and-execution-guide.md` |
| Check which docs must be updated after a change      | `docs/agents/docs-structure-and-maintenance.md`     | the most relevant owner doc                      |
| Decide dated vs stable filenames                     | `docs/references/document-naming-and-timeliness.md` |                                                  |
| Review recent implementation history                 | the latest dated log under `docs/logs/2026/`        |                                                  |
| Record or review exploratory/manual testing          | the relevant dated note under `docs/testing/2026/`  | `docs/testing/known-good-baselines.md`           |
| Read implementation-ready requirements               | `docs/requirements/`                                 | the active requirement file                      |
| Review tradeoffs or open design investigations       | the relevant note under `docs/analysis/`             |                                                  |

## Directory Roles

- `docs/agents/` - agent 执行规则层：task routing、workflow、planning & audit、docs maintenance（根入口 AGENTS.md）
- `docs/context/` - mandatory AI context, owner precedence, and project-wide conventions
- `docs/backlog/` - prioritized candidate work and AI-ready next actions
- `docs/input/` - raw external inputs and copied source material
- `docs/discussions/` - optional requirement clarification records
- `docs/requirements/` - synthesized implementation-ready requirement docs
- `docs/lessons/` - durable engineering lessons extracted from repeated issues and recoveries
- `docs/references/` - stable lookup guides
- `docs/plans/` - execution plans with closure criteria（格式权威 `00-plan-authoring-and-execution-guide.md`）
- `docs/audits/` - stored audit records
- `docs/skills/` - 仅保留说明存根（无技能提示词库，见该目录 README）
- `docs/logs/` - dated implementation memory
- `docs/testing/` - exploratory and manual testing notes
- `docs/bugs/` - complex regression history and root-cause notes
- `docs/analysis/` - investigations, comparisons, and design tradeoffs
- `docs/retrospectives/` - post-delivery gap analysis
- `docs/archive/` - inactive documents moved here by human decision

## Naming Rule

- stable owner docs keep stable names; time-sensitive records carry dates
- see `docs/references/document-naming-and-timeliness.md`
