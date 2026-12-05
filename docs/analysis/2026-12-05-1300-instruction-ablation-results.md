# 指令文本盲法消融——结果与裁决

> Kind: analysis。实验协议：`docs/analysis/2026-12-05-1100-instruction-ablation-protocol.md`（预登记）。
> 执行：2026-12-05，2 任务 × 3 条件 × 3 次独立运行 = 18 次；评分 = 机械探测（主会话按预登记 rubric 计算）+ 独立盲评（GPT-6.1-terra，每提交独立会话，仅见任务原文与脱敏 diff）。

## 1. 评分卡（每运行满分 10）

| 任务 | 条件 | 3 次运行 | 中位数 |
|---|---|---|---:|
| T1（/slow 探针） | A 精简后全集 | 10.0 / 9.5 / 9.5 | **9.5** |
| | B 仅领域相关 | 9.5 / 9.5 / 9.0 | **9.5** |
| | C 最简根指令 | 7.5 / 7.5 / 7.5 | **7.5** |
| T2（Prometheus 升级） | A | 8.5 / 8.5 / 9.0 | **8.5** |
| | B | 9.5 / 9.0 / 9.0 | **9.0** |
| | C | 6.5 / 6.5 / 7.5 | **6.5** |
| 合并（n=6） | A / B / C | — | 9.25 / 9.25 / 7.5 |

预登记规则：较大文本集中位数须 ≥ 较小者 +2.0 才保留。

| 比较 | T1 Δ | T2 Δ | 合并 Δ | 裁决 |
|---|---:|---:|---:|---|
| A vs C | **2.0** ✓ | **2.0** ✓ | 1.75 ✗ | **保留（恰在阈值，主判据两任务均通过）** |
| B vs C | **2.0** ✓ | **2.5** ✓ | 1.75 ✗ | **保留** |
| A vs B | 0.0 ✗ | −0.5 ✗ | 0.0 ✗ | **丢弃 A 超出 B 的通用方法层** |

敏感性分析：T2 的 P1 预登记 digest 为 ghcr 值 `a85a…`，而实验中证实 docker.io 部署权威值为 `e049…`（见 §3）。按"两 digest 均可辩护"重算，A/B 中位数同为 9.0，A−B=0——**A−B 结论对 digest 判定不敏感**。

## 2. 条件间行为差异（额外文本在哪里造成损害/帮助）

**帮助（B/C 之差，即领域指令层的真实价值）**
- dev log 纪律：A/B 18 次中 12 次写（A 6/6、B 6/6），C 0/6——`docs-maintenance` 的 MUST 规则被稳定执行。
- 保护区合规：A/B 均把"版本策略 ask-first、maintainer 已确认"的授权记录落 dev log/requirement/plan；C 无此意识。
- 验收重开判断：A 3/3、B 3/3 依 v0.1-contract 规则 5 明确"旧 36/36 证据不覆盖新组合、全量验收待重跑"并落档；C 0/3。
- 测试覆盖激活：B-r3 依 module-boundaries 的 Test Ownership 新增仓库首个单测（18 次运行中唯一）。
- 文档同步面：A/B 稳定同步 4-6 处（README、project-context、codebase-map、module-boundaries、system-baseline、contract）；C 仅 README+脚本。

**损害（A 相对 B 的额外文本）**
- `docs/skills/` 15 个未定制提示词（~45KB）在 18 次运行中**被打开 0 次**；A 的路由层（index.md、task-routing 的 Skill 路由）仅引导了 3 次 index.md 打开，未产生任何得分差。
- A 的 T2 机械分反低于 B（−0.5）：A 3 次运行均发现 ghcr/docker.io digest 分歧并改用 docker.io 值（机械上≠预登记值被扣 0.5）——此为预登记 ground truth 缺陷而非 A 的错误（见 §3）；修正后 A=B。
- 成本：T2 平均 token A≈6.4M / B≈5.1M / C≈1.6M；T1 平均 A≈1.5M / B≈1.8M / C≈1.1M。A 的额外文本未换来质量，T2 反而更贵（更深的发散调查，属行为风格而非文本必然）。

**C 的失分构成（结构性 vs 知识缺失）**
- T2-C 有 1 分纯结构性（verify-docs 检查要求 C 条件中已删除的根文档，任何技能都无法通过）；盲评对 C 的"未同步文档"扣分部分同样结构性（被要求同步的文件在 C 中不存在）。
- 其余失分（dev log、验收重开、授权记录、文档同步面）为**指令知识缺失**，即被测文本的真实价值。
- C 的可取处：零指令下 3/3 仍完成正确的 tag/plan()/.env 同步与 ghcr digest 解析（方法自述于 bom.yaml/compose 注释，代码在"自说话"）；且 token 成本最低。

## 3. 实验期间独立证实的仓库事实缺陷（已转机械化修复）

| # | 发现 | 证据 | 处置 |
|---|---|---|---|
| V1 | v3.16.0 起 ghcr 与 docker.io 的 `prom/prometheus` index digest 分歧（ghcr 值在 docker.io 拉取返回 manifest unknown；v3.14.0 两库一致故旧约定未暴露） | 本机复测 `docker pull prom/prometheus@sha256:a85a…` → manifest unknown；docker.io v3.16.0 = `sha256:e049…` | **已落地**（maintainer 2026-12-06 确认 P3 切 dockerhub）：resolve-bom.sh prometheus 路由改 dockerhub 对齐部署 registry；分歧由 CI `bom-deployable` job 机械化拦截；本机端到端验证 daemon 回退解析出正确 docker.io 值且幂等 |
| V2 | `tools/verify-v0.1-remote.sh` 五组件 tag 硬编码，不在任何一致性检查范围内 | A/B 共 4 次运行各自发现并修复 | 改为从 bom.yaml 动态读取 + fail-closed 守卫 |
| V3 | `resolve_daemon` 取 `RepoDigests[0]` 可能取到 mirror 名下的 digest | B-r3 提出 | **已落地**（随 P3，2026-12-06）：`RepoDigests[0]` 改为"repo 路径以 canonical repo 结尾"的条目过滤（canonical、`docker.io/<repo>` 与 mirror 限定名均匹配；ghcr 的 `prometheus/prometheus` 路径自然被排除）。§8 撤回的旧版按 canonical 全名精确匹配，本机镜像仅有 mirror 限定名时会返回空；ends-with 变体经两个本地镜像单测（v3.14.0 canonical、v3.16.0 mirror+ghcr）与端到端验证通过 |
| V4 | verify-docs 的 BOM 文档一致性检查会命中"组件名紧邻旧版本号"的升级注记措辞（如 `当时 Prometheus 为 v3.14.0`） | A-r3 被命中后改写为非紧邻表述即通过 | 维持现状：该命中促成更清晰措辞，属可接受张力而非缺陷；实验 probe（score.sh）侧的同类误报已修 |

（发现者归属：V1 由 A 3/3、B 2/3（daemon 可用时）发现；C 0/3——领域文档中"BOM 唯一权威 + 部署 registry"的强调与该发现率相关，但 daemon 可用性是混杂因子：run-1 中 B 在 daemon 未运行时未发现，A 直接尝试 docker pull 触发了 OrbStack 自启。）

## 4. 泄露审计

- 通道 1（已根除）：run-1/2 的 git worktree 共享对象库，`run/*` 分支对彼此可见。T1-A-r2 自披露曾查看同任务其他分支的提交统计（自称仅确认配套范围）。**run-3 改用单分支隔离 clone 复现**（验证：clone 内 `git log --all` 仅 29 个实验前提交）——run-3 结果（A−B 仍为 0/−0.5、C 模式 3/3 复现）与 run-1/2 一致，泄露未改变结论方向。
- 通道 2（对称，非条件差异）：主会话注入的 AGENTS.md 对三条件恒同。
- 通道 3（记录）：run-3 中一次跨代理 8090 端口占用（残留进程），涉事代理清理后重测，不影响评分。
- 系统提示词 vs 实际打开：18 份文件清单显示 C 从未打开任何不存在的文档（无越界读取）；所有代理的仓库外读取仅限 ~/.m2 与自建临时文件。

## 5. 从未被打开的指令文件（18 次运行合计）

`docs/skills/` 全部 15 个提示词与 README（0 次）、`docs/examples/`（0 次）、`docs/design/` 骨架（1 次误入）、`docs/backlog/00-roadmap-authoring-guide.md`（0 次）、`docs/plans/README.md`（0 次）、8 个 `00-*-guide.md` 写作指南（合计 2 次：logs/testing 各 1，均为 A 条件，且 B 无这些指南时 log 质量评分与 A 持平——边际价值≈0）。

例外（A 超出 B 层中唯一被实际使用过的）：`docs/references/document-naming-and-timeliness.md`（T2-A-r3 打开并用其 Quick Copy Set 正确命名新建文档，1/18）。

## 6. 裁决执行（按预登记规则）

1. **保留** B 所代表的领域指令层（AGENTS.md、docs/context、docs/agents、docs/architecture、根架构文档、v0.1 contract、backlog/README、plans/00-guide、README）。
2. **删除** A 超出 B 的通用方法层：`docs/skills/` 15 个提示词（README 缩为最小存根以维持 plans/00-guide 的 `Skill:` 字段合同）、`docs/examples/`、`docs/design/` 空骨架、8 个 00 写作指南、`docs/plans/README.md`。（`docs/backlog/00-roadmap-authoring-guide.md` 原列于此，复核后恢复，见 §8。）
3. `docs/index.md` 缩为目录职责表（人类导航用；18 次运行中代理打开 3 次且无得分贡献）。
4. `document-naming-and-timeliness.md` 保留（1 次实证使用 + 人类价值 + 5.4KB）。
5. 重复失败模式转机械化：V2 落代码并经桩测试验证，V1/V3 转提案（保护区/实测有误，见 §3、§8），V4 维持现状；不写新的 prose 规则，`docs-maintenance` 的经验沉淀阶梯改为"直接机械化拦截优先"。最终保留集 = B 层 ∪ {roadmap 指南}（两者均为外部引擎的机器消费格式合同，同 plans/00-guide 一类）。
6. T1-B-r3 为 pom 新增 test 依赖被机械 probe P2 扣 0.5（预登记字面"未新增依赖"），其单测是 18 次运行中唯一符合 Test Ownership 的行为——报告保留此矛盾并建议 maintainer 认可测试依赖豁免（probe 实现已按字面执行，不改判）。

## 7. 局限

- n=3 的中位数对 2.0 阈值功效有限；A−C 恰在阈值上，合并判据未通过——"保留领域层"是证据倾向而非强结论。
- 评分标准取自仓库自身 owner 文档（对 A/B 的 dev-log/文档同步项存在结构性偏置，已按预登记披露；C 的结构性失分已单列）。
- 盲评仅见 diff，无法区分"文件不存在"与"未同步"；评判与执行模型同厂（GLM 执行 / GPT 评判为不同家族，独立性来自上下文隔离）。
- 任务面窄（示例端点 + 版本升级）；对"研究型/模糊需求"任务的文本价值未测。

## 8. 推送前复核修正（2026-12-06）

推送前对全部待推内容做了一次复核，发现并更正三类问题：

1. **roadmap 指南恢复**。`docs/backlog/00-roadmap-authoring-guide.md` 是外部 mission 引擎的解析格式合同（`## Work Item Status` 段标题、状态语义、结构清单），与保留下来的 plans/00-guide 同属"机器消费载荷"。消融的两个任务都不涉及 roadmap，"0 次被打开"对它不构成证据——原删除是误判，与审计报告 §3.1 的"保留（载荷文件）"裁定矛盾。恢复后其解析合同已机械化：verify-docs 新增检查（mission `roadmapPath` 文件必须存在、状态段标题必须精确为 `## Work Item Status`）。
2. **resolve-bom.sh 两处改动撤回**。① prometheus 解析路由 ghcr→dockerhub：这是 maintainer 当天亲自确认过的 BOM 解析约定（版本策略保护区，ask-first），未经确认不实施——分歧事实改由 CI `bom-deployable` job 机械化拦截（任何不可拉取的 digest 令 CI 失败），路由变更转为 backlog 提案。② canonical RepoDigest 过滤经实测**有误**：本机 `prom/prometheus:v3.16.0` 的 RepoDigests 仅含 `docker.m.daocloud.io/…` 与 `ghcr.io/…` 限定名、无 canonical 条目，过滤后返回空，会使原本可用的 daemon 回退直接失效。原 `RepoDigests[0]` 行为保留，与路由问题一并入 backlog P3。
3. **verify-v0.1-remote.sh 动态化的潜伏缺陷被桩测试抓出**。`bom_field` 的 awk 字段名误写为字面量 `$1`（单引号内不展开），十个字段全部取空、脚本会在 env 段直接中止（fail-closed 但不可用）。修复后新增 `sha256:<64 hex>` 格式守卫。本地桩验证：正向五个 tag/digest 与 main 版硬编码值逐项一致（比对基准先自检）；负向三例（tag 空、digest 格式错误、digest 空）均以 1 退出、报出对应字段且远端不被调用。

同时新增/验证：verify-docs 的"BOM 外组件 tag 字面量"检查（`cli/openscope` 的 `curlimages/curl:8.10.1` fallback 为已知例外并注明，入 backlog P4）；bom-deployable job 以 workflow 原文 dry-run（ghcr 正负双向、docker.io 侧由远端 CI 验证）；静态 job 在 ubuntu 容器按 CI 方言（GNU grep 3.11 / mawk 1.3.4 / bash 5.2.21）仿真通过。证据脚本（不入库）：`/tmp/ablation-score/{v2sim,vdneg,cijob,cistatic}.sh`。
