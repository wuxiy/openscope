# Docs Structure & Maintenance

> 目录职责归属、变更后的文档维护义务、verification 基线与经验沉淀阶梯。

## Documentation Ownership

目录职责的单一权威是 `docs/index.md` 的 Directory Roles，本文件不重复维护；新增目录或改变目录用途时改那里。

## Change Maintenance

完成有意义的代码变更后 MUST：

1. 更新当日 dev log：`docs/logs/{year}/{month}-{day}.md`（append-only，当天不存在则创建）；
2. 变更影响 app-layer 行为或技术结构时，同步更新 `docs/design/` 或 `docs/architecture/` 对应 owner doc。

纯文档变更不要求 log entry。

按变更类型的最小复查面：

| 变更类型 | 复查 |
|---|---|
| 架构/边界 | `system-baseline.md`、`module-boundaries.md`、`docs/index.md`（路由变化时） |
| 产品意图/范围 | 对应 `docs/input/`、`docs/discussions/`、`docs/requirements/`、`project-vision.md` |
| app-layer 特性/流程 | `docs/design/` 对应文件、`docs/requirements/`（用户可见范围变化时） |
| 非平凡实现切片 | active plan、`docs/logs/`、必要时 `docs/testing/` |
| 回归/根因发现 | `docs/bugs/`、必要时 `docs/retrospectives/` 与受影响 owner doc |

Verification 完全通过（full green）时：在 log entry 和 git commit message 中记录 verification 状态，为未来 debugging 提供可靠 known-good baseline。非显而易见的回归写入 `docs/bugs/`。

指令文件的引用路径完整性由 `./tools/verify-links.sh` 强制；组件版本与 BOM 的一致性由 `./tools/verify-docs.sh` 强制——修改指令文档或版本相关文件后先跑这两个检查。

## Verification Baseline

- 一律使用 `docs/context/project-context.md` 里的**真实命令**
- 命令为空或仍是占位符时，stop——填实之后才允许报告 verification 成功

## 经验沉淀阶梯

同一错误模式反复出现时，按顺序升级处置，不许停留在 prose 教训：

1. **机械化拦截优先**：直接评估 heuristic script、static check、lint rule、CI guard、codemod，按项目真实约定调整误报容忍度（示例：本仓库的 `verify-links.sh`、BOM 一致性检查、CI digest 可部署性检查均由此而来）
2. **仍无法机械化**：才沉淀为 `docs/audits/` 中的审计记录或检查清单，供人工复查

不新增通用方法提示词（见 `docs/skills/README.md`）。

## Archive Rule

引用的文件在预期路径找不到时，先查 `docs/archive/`（保留原相对路径命名）再判定不存在。未经 human approval 不得移动文件进 archive。
