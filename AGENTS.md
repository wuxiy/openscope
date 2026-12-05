# AGENTS.md

> OpenScope —— OpenTelemetry-native observability distribution/framework（OTel Native + Collector Centric + One Official Backend + Multiple Topologies）。本项目使用 Attractor-Guided Engineering（AGE）工作流进行 AI 辅助开发。

## 每次任务必读

- [`docs/context/project-context.md`](docs/context/project-context.md) — 项目身份、技术基线、验证命令、红线、AI block conditions。这是 AI 入口，其余 context 文件按下方路由表按需读。

## 环境事实

- 包管理器/构建：**Maven**（Java，非 npm）；构建命令 `./mvnw -q -pl examples/springboot-simple -am verify`
- 静态自检：`./tools/verify-docs.sh`、`./tools/resolve-bom.sh --check`、`./tools/verify-links.sh`；运行时与集成验收命令见 project-context 的 Verification Commands

## 按需加载

| 何时读 | 文件 | 内容 |
|---|---|---|
| 改动代码、模型或产品行为之前 | [ai-autonomy-policy](docs/context/ai-autonomy-policy.md) | 自主级别、Protected Areas、reviewer 可用性 |
| 定位代码、跨模块改动、进入陌生区域 | [codebase-map](docs/context/codebase-map.md) | 仓库地图、常见变更路由、脆弱文件 |
| 事实冲突或归属不明 | [source-of-truth](docs/context/source-of-truth-and-precedence.md) | 哪个产物回答哪个问题 |
| 写文档或代码之前 | [conventions](docs/context/conventions.md) | 语言规则（强制）、注释政策、bug 覆盖 |
| 每个编码任务开始前 | [task-routing](docs/agents/task-routing.md) | 任务分类、路由步骤、Skill Usage Rule |
| 执行工作流或输入有歧义 | [workflow](docs/agents/workflow.md) | Default Workflow、File-in/File-out |
| 判断是否需要 plan、做 plan 审计 | [planning-and-audit](docs/agents/planning-and-audit.md) | Planning Triggers、No-Plan Path、cold replay、audit 规则 |
| 完成有意义的代码变更后 | [docs-maintenance](docs/agents/docs-structure-and-maintenance.md) | dev log 与 owner doc 同步、经验沉淀阶梯 |

目录职责与其余路由见 [`docs/index.md`](docs/index.md)；**当前活跃工作**从未完成 plans（`docs/plans/`）与 [`docs/backlog/README.md`](docs/backlog/README.md) 查找。

## 行为硬规则

- 重要结论落文件，不留在 chat。
- 放宽 autonomy 或清除 blocker 需 human confirmation。
