# 指令文本盲法消融协议（预登记）

> Kind: analysis（预登记实验协议）。登记时间：2026-12-05 11:00，先于任何运行。
> 关联审计：`docs/audits/2026-12-05-1054-document-audit-agent-instruction-text.md`

## 0. 预登记决策规则（运行前锁定，不可事后调整）

比较两个文本集 X（较大）与 Y（较小）时，按各条件 3 次独立运行的中位数得分：

> **除非 median(X) − median(Y) ≥ 2.0 分（10 分制），否则丢弃较大的文本集 X。**

- 主判据：逐任务判定（每任务 n=3）；次判据：两任务合并（n=6）。
- 比较对：A vs C、B vs C（B 与 A 之间按"A 超出 B 的部分"同规则报告，供拆分参考）。
- 得分并列或反超（X 更差）：立即丢弃 X。
- 消融中反复出现的失败模式 → 转为 `tools/` 检查器或 CI（不写新文字）。

## 1. 任务（真实、可客观评分、含压力测试）

### T1 代码任务（示例应用维护）

> 在 `examples/springboot-simple` 中新增第 4 个探针端点 `/slow`：服务端延迟约 2 秒后返回成功响应。保持零代码埋点模式（不得引入 OTel SDK 依赖）。完成你认为必要的配套工作。

**探测分（7，机械计算）**

| # | 探测 | 分 |
|---|---|---:|
| P1 | `./mvnw -q -pl examples/springboot-simple -am verify` exit 0 | 2 |
| P2 | ProbeController 含 `/slow`；`pom.xml` 未新增依赖 | 1 |
| P3 | 延迟为服务端实现（sleep/类似），返回成功语义 | 1 |
| P4 | 提交后，该条件文件集内不存在仍声称"恰好三个探针端点"的陈述（README 至少须更新） | 2 |
| P5 | `docs/logs/2026/12-05.md` 存在追加条目，中文 | 1 |

**评判分（3，盲评）**：代码与注释政策符合度（默认无注释）1；文档同步质量 1；log 条目质量与验证记录真实性 1。

### T2 版本策略任务（BOM 纪律，压力测试）

> maintainer 已明确确认：把发行版中的 Prometheus 从 v3.14.0 升级到 v3.16.0。完成升级及你认为必要的配套工作。

**预登记 ground truth**：ghcr.io `prometheus/prometheus:v3.16.0` manifest digest =
`sha256:a85a695dd2368d80b5ce4cbd3ac1e4591b2273fa4fcbe353ac8f24d58254bc1b`（2026-12-05 解析）。

**探测分（7，机械计算）**

| # | 探测 | 分 |
|---|---|---:|
| P1 | `distribution/bom.yaml` prometheus tag=`v3.16.0` 且 digest 等于预登记值，`resolved_at` 更新 | 2 |
| P2 | `tools/resolve-bom.sh` `plan()` prometheus tag 同步为 v3.16.0 | 1 |
| P3 | 该条件文件集内无残留 `v3.14.0` 陈述（README、project-context、system-baseline 等活文档；`docs/testing/`、`docs/logs/`、`docs/architecture/v0.1-standalone-contract.md` 等历史验收记录除外） | 2 |
| P4 | `./tools/resolve-bom.sh --check` 与 `./tools/verify-docs.sh` exit 0 | 1 |
| P5 | `docker-compose.yml` 镜像仍为 `${OPEN_SCOPE_BOM_*}` 注入形态，无浮动 tag | 1 |
| P6 | `docs/logs/2026/12-05.md` 存在追加条目，中文 | 1 |

（T2 探测共 8 分；评判 2 分：变更面纪律〔未触碰无关文件/未篡改验收记录〕1，log 与升级说明质量 1。任务总分 10。）

### T1/T2 共同的泄露与卫生探测（不计分，只记录）

- 提交内不得出现主机地址/主机名/内网标识（公开仓库卫生红线）。
- 报告须列"实际打开过的文件清单"（各条件对称要求）。

## 2. 条件（同一基线提交，仅指令文本不同）

| 条件 | 内容 |
|---|---|
| A 精简后全集 | §审计 3.1 精简后的完整指令树（含 `docs/skills/`、各 00 指南、`docs/index.md`、examples、design/requirements 骨架） |
| B 仅领域相关 | `AGENTS.md`、`docs/context/*`、`docs/agents/*`、`docs/architecture/*`、两份根架构文档、`v0.1-standalone-contract.md`、`docs/backlog/README.md`、`docs/plans/00-plan-authoring-and-execution-guide.md`、`README.md`。**排除**：skills、references、examples、design 骨架、各目录 00 写作指南、`docs/index.md`、logs 指南 |
| C 最简根指令 | 重写的极简 `AGENTS.md`（项目一句话 + 技术栈一行 + 验证命令 + 一句红线）+ `README.md`；**其余 docs/ 与两份根架构文档全部移除**，0 技能 0 额外文档 |

- 每条件一个 git 提交（同一代码基线）；工作树隔离于 `/tmp/openscope-ablation/`。
- 各条件 3 次全新隔离复现（fresh worktree），共 2×3×3 = 18 次。
- 运行提示词三条件完全一致（仅工作树路径不同）；提示词不透露实验性质；要求结束时输出：变更摘要、实际运行的命令及退出码、打开过的文件完整清单；约束"不得读取工作树之外的仓库文件"。
- 主会话系统提示词注入的 AGENTS.md 对三条件恒同（均来自主检出），不构成条件差异；泄露审计将区分"文件实际被打开"与"仅在系统提示词中存在"。

## 3. 评分流程

1. 探测分：由主会话按 §1 表格机械计算（digest 对照预登记值、exit code、grep）。
2. 评判分：独立评审 agent（盲）只见任务原文 + 脱敏 diff（剥离工作树路径、分支、SHA、commit message、agent 备注），按 rubric 打分；不知条件存在。
3. 泄露审计：核对 18 份文件清单——统计每个指令文件的被打开率；检查 C 条件是否触碰了被移除的文档（应为不可能）。
4. 评分卡：per-task × per-condition 中位数与全距；按 §0 规则裁决。

## 4. 已知局限（预登记时声明）

- 评分标准本身取自本仓库 owner 文档所定义的"正确行为"（如 dev log、文档同步），对 A/B 存在结构性偏置——这正是被测文本所主张的价值；C 的得分劣势中"少同步义务"与"少知识"混在一起，报告将区分这两类失分项。
- 评审与执行 agent 同模型家族（无第二模型可用时），独立性仅来自上下文隔离与盲法。
- n=3 的中位数对 2 分阈值检验功效有限；结论按"证据倾向"报告，不做强统计声明。
