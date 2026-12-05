# Task Routing

> Agent 执行任何编码前必须完成的分类与路由流程。根入口见 `AGENTS.md`。

## 1. 任务分类

Agent MUST 先将任务归入以下类型之一，再动手：

| 类型 | 说明 |
|---|---|
| requirement clarification | 需求澄清 |
| app-layer design change | 应用层设计变更 |
| architecture change | 架构变更 |
| implementation-only change | 纯实现变更 |
| bug investigation | 缺陷排查 |
| verification / audit | 验证或审计工作 |

## 2. 路由步骤

1. 按 `docs/index.md` 找到该任务类型的 owner docs 并阅读；
2. non-trivial 工作：在计划中记录所选路由，再开始实现。

除非 active requirement 和 owner doc 已经让路由显而易见，否则禁止从 feature 请求直接跳到代码。

当前活跃工作从 **未完成 plans（`docs/plans/`）+ `docs/backlog/README.md`** 查找；`project-context.md` 故意不维护此信息。

## 3. 方法沉淀规则

本仓库不维护可复用技能提示词库（见 `docs/skills/README.md`）。反复出现的失败模式按 `docs/agents/docs-structure-and-maintenance.md` 的经验沉淀阶梯直接转化为检查器/CI，而非新文字。业务知识永远先进 owner doc。
