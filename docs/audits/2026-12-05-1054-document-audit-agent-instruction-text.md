# 智能体指令文本审计（盘点、分类与处置）

> Audit Kind: document-audit（agent-facing unstructured text）
> 日期：2026-12-05 · 审计人：AI（用户直接指令）· 状态：accepted（处置分两批执行：先强制化+精简，再盲法消融）

## 1. 目的与方法

审计本仓库所有面向智能体的非结构化文本（AGENTS.md、技能、Cursor 规则〔无〕、架构/规格 Markdown），逐项陈述归类为三类，并给出处置：

- **R（复述）**：复述代码/类型/机器权威文件的内容 → 删除或交给检查器
- **E（可强制）**：可转为检查器/CI/测试的规则 → 转为 `tools/*.sh` + GitHub Actions，删除对应文字
- **J（判断性）**：无法进一步简化 → 仅在简洁时保留；是否保留由盲法消融裁决（见 `docs/analysis/2026-12-05-1100-instruction-ablation-protocol.md`）

## 2. 实证发现（审计期发现的事实缺陷）

| # | 发现 | 证据 | 处置 |
|---|---|---|---|
| F1 | 仓库**零 CI**：无 `.github/`，所有"verification commands are real"的断言无机器背书 | `find .github` 为空 | 新增 `ci.yml` |
| F2 | `project-context.md` 的 Compose 校验命令指向不存在的 `.env`，干净检出必失败 | `docker compose --env-file .../.env` 报 `couldn't find env file`；README 用 `.env.example` 可通过 | 修正为 `.env.example` |
| F3 | `.opencode/skills/mission-driver/SKILL.md`（21KB）引用 `tools/mission-driver/` 下 10+ 个路径，**全部不存在**（引擎在外部模板仓库，经 `MISSION_DRIVER_HOME` shim 调用） | `ls tools/mission-driver` → No such file | 删除技能文件 |
| F4 | `docs/architecture/README.md` 引用不存在的 `mission-driver-baseline.md` | 文件清单 | 删该行 |
| F5 | `docs/references/age-files-guide.md` 自称解释"88 文件"并引用不存在的 `./install-age.sh` | 文件头 + 根目录无此文件 | 删除（模板安装期元文档，安装后失效） |
| F6 | `docs/skills/` 15 个提示词**全部未按其 README 要求做项目定制**（无一含 Protected areas 定制层） | `grep -L "Protected areas" docs/skills/*.md` 全命中 | 纳入消融 A 组待裁 |
| F7 | 组件版本号在 5 处人工重复（bom.yaml〔机器权威〕、README、project-context、system-baseline、resolve-bom.sh `plan()`），无一致性检查 | grep 结果 | 新增一致性检查器 |
| F8 | `resolve-bom.sh` 的 `plan()` 内嵌 tag 与 `bom.yaml` tag 无 parity 检查，改 BOM 不改脚本会静默漂移 | 读码 | 新增 parity 检查 |
| F9 | 同一批流程规则（draft review/closure audit/no-plan 阈值/file-in-file-out/backlog selection）在 ≥8 个文件重复出现 | 见 §3 重复矩阵 | 去重，每规则单一出处 |

## 3. 盘点与逐文件分类

### 3.1 指令层（路由与流程，共 ≈250KB）

| 文件 | 字节 | 陈述分类（R/E/J 计数为约数） | 处置 |
|---|---:|---|---|
| `AGENTS.md` | 2 329 | J 路由表 8 条（指向的文件存在性 → E）、J 环境事实 3、J 硬规则 2 | 保留（已精简）；路由目标纳入链接检查 |
| `docs/context/project-context.md` | 7 887 | R 版本串≈7（→E 一致性检查）、E 命令存在性 9、J 身份/freshness gating/红线/AI block ≈25 | 修 F2；保留 J 部分 |
| `docs/context/ai-autonomy-policy.md` | 6 446 | J 全部（自主级别、Protected Areas、reviewer、授权记录）；其中 Backlog Selection Rule 与 backlog/README 重复（R） | 保留；删重复段 |
| `docs/context/codebase-map.md` | 5 473 | R 路径/表格大部分（→E 链接检查）、J 变更路由语义、J 脆弱文件警示 ≈15 | 保留；路径纳入链接检查 |
| `docs/context/conventions.md` | 2 393 | J 语言规则/注释政策/bug 规则 ≈12；R：Review Rule 段（与 planning-and-audit 重复）、File-In/Out 段（与 workflow.md 重复） | 保留；删 2 个重复段 |
| `docs/context/source-of-truth-and-precedence.md` | 4 835 | J 归属规则 ≈18；R：DB/API/外部集成/环境真相 4 节（本仓库无这些表面，模板残留） | 保留；删 N/A 4 节 |
| `docs/context/README.md` | 1 347 | R：整文件复述 project-context 的 Companion 表 | 删除 |
| `docs/agents/workflow.md` | 1 524 | J 默认流程 11 步；R：Optional Layers 段（复述 index.md 目录职责） | 保留；删重复段 |
| `docs/agents/task-routing.md` | 1 571 | J 任务分类/路由步骤/Skill Usage ≈14 | 保留 |
| `docs/agents/planning-and-audit.md` | 2 419 | J 触发条件/no-plan 阈值/审计规则（本项目覆盖 00-guide 阈值的裁决） | 保留 |
| `docs/agents/docs-structure-and-maintenance.md` | 1 662 | J 维护义务/沉淀阶梯/archive 规则；R：职责归属段（指向 index.md 即可） | 保留；吸收 maintenance-checklist 精华 |
| `docs/index.md` | 14 748 | J 路由表（删 3 行死引用）；R：Recommended Default Path（复述 workflow）、Skill Routing 表（复述 task-routing） | 保留路由表+目录职责；删 2 段 |
| `docs/skills/README.md` + 15 提示词 | ≈55 000 | J 通用方法论（未定制，见 F6） | 全部留待消融 A 组裁决 |
| `.opencode/skills/mission-driver/SKILL.md` + 2 references | 47 940 | R/E：10+ 悬空路径（F3）、命令速查复述外部引擎文档 | **删除**（引擎文档在外部模板仓库） |
| `docs/references/playwright-e2e-guide.md` | 12 532 | 全部为前端 E2E 模板内容；本仓库无前端、无 Playwright、无 tests/e2e | **删除** |
| `docs/references/age-files-guide.md` | 10 574 | R 模板安装事实（F5，已失效） | **删除** |
| `docs/references/implementation-guide.md` | 1 426 | J 通用编码格言；与 conventions.md 重复（注释政策、bug 覆盖） | **删除** |
| `docs/references/maintenance-checklist.md` | 2 024 | J 变更后文档维护映射；§ 交叉引用 grep 技巧（→E 链接检查） | **删除**（精华并入 docs-maintenance） |
| `docs/references/document-naming-and-timeliness.md` | 5 411 | J 命名约定（dated vs stable） | 保留（命名权威） |
| `docs/references/README.md` | 534 | R 目录路由存根 | **删除** |
| `docs/process/application-development-workflow.md` | 10 884 | J 通用 13 阶段 app 开发流程（PM/原型/应用层语境）；与 docs/agents 层大面积重复；本仓库是发行版非应用 | **删除** |
| `docs/process/README.md` | 165 | R | **删除**（目录随之移除） |
| `docs/plans/00-plan-authoring-and-execution-guide.md` | 14 131 | J plan 格式合同（`missions/base.json.planGuide` 引擎消费） | 保留（载荷文件） |
| `docs/backlog/00-roadmap-authoring-guide.md` | 7 544 | J roadmap 格式合同（外部引擎 parser 消费） | 保留（载荷文件） |
| `docs/backlog/README.md` | 3 693 | J 工作项/就绪不变量/选择规则；R：AI Autonomy Values 段（复述 autonomy policy） | 保留；删重复段 |
| 8×`00-*-guide.md`（logs/bugs/audits/…） | 17 762 | J 各目录写作指南（按需加载） | 保留（留待消融观察） |
| `docs/design/*`（6 骨架）、`docs/requirements/*`（4 基线） | ≈8 700 | R 空骨架（模板 Category D）；product-scope/mvp 已填（J） | 骨架留待消融观察；已填文件保留 |
| `docs/examples/*` | ≈10 000 | J 格式样例（按需复制） | 保留 |

### 3.2 规格层（领域设计真相，≈78KB）

| 文件 | 字节 | 分类 | 处置 |
|---|---:|---|---|
| `OpenScope-技术架构.md` | 23 159 | J 设计意图/裁决（选型理由、拓扑、BOM 策略）；R §10/§22 部分复述已实现配置 | 保留（设计权威；版本一致性检查覆盖版本类陈述） |
| `OpenScope-项目架构.md` | 17 333 | J 产品定位/演进路线（结构结论已按规矩只指向技术架构 §22） | 保留 |
| `README.md` | 15 879 | J 面向人类的使用文档（含版本表 → E 一致性检查） | 保留 |
| `docs/architecture/v0.1-standalone-contract.md` | 11 689 | J V0.1 验收 owner contract | 保留 |
| `docs/architecture/{system-baseline, module-boundaries, project-vision}.md` | 9 533 | J 域摘要（自declared 权威在根文档） | 保留 |
| `docs/architecture/{api-response-conventions, integration-and-transaction-patterns}.md` | 3 018 | 模板自declared "不适用即删"可选骨架；本仓库无 REST API 产品面、无外部系统集成 | **删除** |
| `docs/architecture/README.md` | 1 811 | R 引用 `mission-driver-baseline.md`（F4 悬空） | 保留；删悬空行 |

### 3.3 重复矩阵（同一规则的出处数）

| 规则 | 出现处 | 裁定单一出处 |
|---|---|---|
| draft review + closure audit 必须 | conventions、workflow、task-routing、planning-and-audit、00-plan-guide、application-dev-workflow、maintenance-checklist、skills/README | `docs/agents/planning-and-audit.md` |
| no-plan 阈值 | planning-and-audit、00-plan-guide（已声明被覆盖）、application-dev-workflow | `docs/agents/planning-and-audit.md` |
| file-in/file-out | AGENTS.md 硬规则、conventions、workflow、application-dev-workflow | `docs/agents/workflow.md`（AGENTS.md 保留一句硬规则） |
| backlog 选择规则 | ai-autonomy-policy、backlog/README | `docs/backlog/README.md` |
| 技能选择规则 | task-routing、skills/README、index.md Skill Routing | `docs/agents/task-routing.md` |
| 目录职责 | index.md Directory Roles、workflow Optional Layers、各 README | `docs/index.md` |

## 4. 强制化清单（E 类 → 代码）

| 检查 | 落点 | 覆盖的原文字 |
|---|---|---|
| 指令文件内引用路径必须存在 | 新增 `tools/verify-links.sh`（manifest：AGENTS.md、docs/index.md、docs/context/*、docs/agents/*、docs/skills/README.md、docs/backlog/*、docs/plans/README.md、docs/architecture/README.md） | "引用的文件在预期路径找不到"类规则；防 F3/F4 复发 |
| 文档版本串不得与 bom.yaml 矛盾 | `tools/verify-docs.sh` 新增 BOM 一致性段（README、project-context、system-baseline） | "BOM 唯一版本权威""双文档不漂移"的可机检部分 |
| resolve-bom.sh `plan()` tag 与 bom.yaml parity | 同上 | F8 |
| compose 镜像必须经 `${OPEN_SCOPE_BOM_*}` 注入 | 同上 | "禁止 BOM 外版本/浮动 tag" |
| 静态检查 + 构建 + compose 解析进 CI | 新增 `.github/workflows/ci.yml`（verify-docs、resolve-bom --check、verify-links、bash -n、compose config〔`.env.example`〕、`./mvnw verify`） | "verification commands are real/not placeholders"、"full green 记录" 的机器背书 |

## 5. 处置执行顺序

1. 先落地 §4 强制化（在删除文字之前，保证转换有承接）。
2. 执行 §3 标记的删除/精简（约 −86KB 死文本 + 5 处去重修剪）。
3. 盲法消融（A/B/C）裁决剩余 J 类文本，规则预登记于 `docs/analysis/2026-12-05-1100-instruction-ablation-protocol.md`。
4. 消融后删除未达标文本，重复失败模式转测试/检查器，dev log 记录全程。
