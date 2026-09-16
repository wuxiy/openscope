# OpenScope 实施计划与验收清单

> Plan Status: draft
> Last Reviewed: 2026-09-16
> Source: `docs/analysis/2026-09-16-0917-openobserve-backend-evaluation.md`
> Owner Contracts: `OpenScope-项目架构.md`、`OpenScope-技术架构.md`、`docs/architecture/system-baseline.md`
> Audit: independent draft review and independent closure audit required
> Implementation Gate: 当前只允许评审和完善计划；独立 draft review 与受保护区域批准完成前不得实施

## Current Baseline

- V0.1 standalone 已于 2026-08-29 验收通过，现行正式后端是 Prometheus、Loki、Tempo 和 Grafana，Collector 是数据平面核心。
- `distribution/bom.yaml` 是组件版本唯一机器权威，根目录两份架构文档是当前支持范围的权威。
- OpenObserve 尚未进入仓库实现、BOM、部署、CLI 或验证脚本；候选方案不能覆盖现行合同。
- 本计划会改动后端与部署边界，涉及版本策略、安全脱敏和离线交付受保护区域，实施前需要独立计划评审与负责人批准。

## Goals

- 用相同遥测、硬件、保留期和查询语料比较 OpenObserve 与当前 Grafana Stack。
- 验证 OTel 契约、Collector profiles、单节点后端、离线交付、恢复和回退路径。
- 生成可复核的 P01 至 P16 证据、阻断条件、加权评分和 ADR。
- 只在证据满足门槛后提议修改默认后端，不提前修改现行发行物。

## Non-Goals

- 本计划草案不授权修改 `distribution/bom.yaml`、现行 Compose、CLI 或根架构合同。
- 不实施 OpenObserve HA，不迁移全部历史遥测数据，不承诺长期双写。
- 不在业务代码中增加 OpenObserve 专用依赖。
- 不用官方宣传数据替代同条件 PoC，也不绕过 Enterprise 功能和许可边界。

## Task Route

- Type: `architecture evaluation | deployment/integration plan | verification work`
- Owner Docs: `OpenScope-项目架构.md`、`OpenScope-技术架构.md`、`docs/architecture/system-baseline.md`
- Skill Selection Basis: 文档编制使用 `write`，提交前审查与推送使用 `check`；实施阶段按 owner contract、真实上游文档和仓库验证命令执行，当前记为 `Skill: none`。

## Infrastructure And Config Prereqs

- 三个 PoC profile 的硬件、流量、字段基数、保留期和 SLA 必须在 M0 重新采集，不能沿用旧测试记录推断通过。
- 运行环境必须使用独立工作目录、端口、Compose project 和存储卷，不得停止、重建、清理或修改非 OpenScope 资源。
- `.env`、密码、令牌、私钥和真实认证头不进入 Git 或验收证据。
- 所有镜像与二进制固定 tag、digest 和来源；离线包在批准的隔离环境验证。
- Grafana Stack 对照组保留到 ADR 与试点结束，确保回退路径可执行。

## 1. 实施基线

### 1.1 实施结果

本计划完成时应得到四类结果：

- 一套后端无关的 OTel 资源约定和接入方式；
- 一套可以切换 OpenObserve 与 Grafana Stack 的 Collector 配置；
- 一套覆盖安装、功能、性能、恢复、安全和迁移的 PoC 证据；
- 一份 Accepted、Deferred 或 Rejected 状态的 ADR。

OpenObserve 只有在阻断条件全部通过、加权得分不少于 80、得分不低于 Grafana Stack 对照组，并且维护与离线交付效率提高至少 20% 时，才能成为 V1 默认后端。

### 1.2 默认团队和周期

计划按 2 名核心工程师、架构负责人兼职参与、安全/法务和运维按阶段参与编排。基线周期为 8 周：

| 角色 | 建议投入 | 主要职责 |
|---|---:|---|
| 项目负责人 | 10% | 范围、资源、风险接受、最终决策 |
| 架构负责人 | 20% | OTel 契约、架构边界、门槛、ADR |
| 平台工程师 | 100% | Collector、OpenObserve、离线包、升级和恢复 |
| 测试工程师 | 50% 至 100% | 负载、查询语料、故障注入、证据归档 |
| 运维代表 | 20% | 安装、巡检、告警、备份、恢复和回退演练 |
| 安全/法务代表 | 按需 | TLS、凭据、权限、SBOM、许可与分发审查 |
| 实际使用者 | 试点阶段参与 | 完成排障任务并评价使用成本 |

人员少于该基线时，可以顺延里程碑，不能省略 72 小时稳定性测试、恢复演练、安全与许可审查。

### 1.3 范围

本轮实施覆盖：

- OpenObserve 单节点模式；
- `lite`、`gateway`、`offline`、`migration-dual-write` 四个 profile；
- 个人项目 A、公司项目 A 和模拟离线交付三个验证环境；
- Logs、Metrics、Traces 三类信号；
- 仪表盘、告警、数据保留、备份恢复、升级和回退；
- Grafana Stack 同条件对照；
- 7 至 14 天受控试点。

本轮不实施 OpenObserve HA，不迁移全部历史遥测数据，不在业务代码中增加 OpenObserve 专用依赖，也不承诺长期双写。

## 2. 交付物和存放约定

### 2.1 建议目录

实际仓库可以调整目录名，但交付物之间的边界应保持一致：

```text
openscope/
├── conventions/
│   ├── resources.md
│   ├── logging.md
│   └── security.md
├── collector/
│   ├── gateway/
│   ├── offline/
│   └── migration-dual-write/
├── deploy/
│   └── openobserve-single-node/
├── dashboards/
│   └── openobserve/
├── alerts/
│   └── openobserve/
├── tests/
│   └── poc/
│       ├── workload/
│       ├── queries/
│       ├── faults/
│       └── expected/
├── evidence/
│   └── <build-id>/<profile>/<test-id>/
├── docs/
│   ├── runbooks/
│   └── adr/
└── release/
    ├── bom/
    ├── sbom/
    └── checksums/
```

### 2.2 每项验收需要的证据

`evidence/<build-id>/<profile>/<test-id>/` 至少包含：

- `result.md`：目标、步骤、开始与结束时间、执行人、结果、缺陷编号；
- `environment.txt`：CPU、内存、磁盘、操作系统、容器运行时和网络限制；
- `versions.txt`：OpenObserve、Collector、Java Agent 和对照组版本；
- 生效配置快照，敏感信息必须脱敏；
- 原始日志、查询结果或指标导出，不只保存截图；
- 与门槛逐条对照后的 Pass、Fail、Blocked 或 N/A 结论；
- N/A 的原因和批准人。

手工在 UI 中完成但无法导出或重放的配置，不计入通过。

## 3. 里程碑计划

| 里程碑 | 周期 | 主要工作 | 输出 | 退出条件 |
|---|---|---|---|---|
| M0：启动与冻结基线 | Week 0 | 明确负责人、冻结 Grafana Stack、盘点资产、确认硬件和 SLA | 项目章程、资产清单、风险清单、测试环境清单 | 范围、责任、版本和验收规则批准 |
| M1：稳定 OTel 契约 | Week 1 | 资源属性、日志关联、脱敏、采样和后端接口约定 | conventions、应用接入样例、配置校验规则 | 后端切换不改业务代码，三类信号字段通过检查 |
| M2：PoC 环境可用 | Week 2 | OpenObserve 单节点、Collector profiles、双写、测试负载 | 可重复部署脚本、固定 BOM、三个 profile | 干净环境可部署，首条三类信号可见 |
| M3：功能与可靠性证据完成 | Week 3 至 4 | 查询、仪表盘、告警、72 小时运行、故障注入、资源对照 | P01 至 P13 证据、缺陷清单、初步评分 | 无未解释数据损坏，缺陷已分级 |
| M4：交付能力完成 | Week 5 | 离线包、备份恢复、升级回退、安全和许可审查 | runbook、离线包、SBOM、P14 至 P16 证据 | 干净离线环境完成安装和恢复演练 |
| M5：架构决策 | Week 6 | 汇总阻断条件和加权评分，评审 Enterprise 依赖 | ADR、决策记录、试点或停止建议 | 负责人完成 Accepted、Deferred 或 Rejected 签字 |
| M6：受控试点 | Week 7 至 8 | 低风险项目切换，7 至 14 天观测，使用者排障任务 | 试点周报、事件记录、最终评分 | 无 P0/P1，SLA 与回退要求通过 |
| M7：V1 发布准备 | 试点通过后 | 固定默认 profile、发行物、支持边界和升级说明 | V1 候选包、验收报告、发布签字 | 发布清单全部完成 |

时间紧张时，M1 与 M2 可以并行；M3 的 72 小时运行、M4 的恢复演练和 M6 的试点不能并行压缩成一次演示。

## 4. 详细实施任务

### 4.1 M0：启动与冻结基线

Status: planned
Targets: `docs/analysis/`、`docs/requirements/`、`docs/plans/`、`docs/testing/`
Skill: none

- Item Types: `Decision | Proof`
- Prereqs: independent draft review accepts this plan

负责人：项目负责人、架构负责人。

任务：

- 指定每个里程碑的 Owner 和验收人；
- 记录当前 Grafana、Prometheus、Loki、Tempo、Collector 版本和配置摘要；
- 导出数据源、仪表盘、告警、通知渠道、保留期和用户权限；
- 选出 20 条查询语料，其中 Metrics、Logs、Traces 都要覆盖；
- 选出 10 个日常排障场景，记录当前 Grafana Stack 的完成耗时；
- 确认三个 profile 的硬件、数据规模、流量和保留期；
- 建立缺陷分级、变更记录和证据目录；
- 确认安全、法务和 Enterprise 许可的评审人。

交付物：

- `baseline-inventory.md`
- `query-corpus.yaml`
- `troubleshooting-scenarios.md`
- `environment-matrix.md`
- `risk-register.md`

退出条件：当前架构可复现，测试数据、硬件和门槛没有待定项，负责人接受 PoC 的停止条件；需求、owner doc 影响和 `docs/logs/` 已更新。

### 4.2 M1：稳定 OTel 契约

Status: planned
Targets: `conventions/`、Java 接入样例、Collector 配置草案、相关 owner docs
Skill: none

- Item Types: `Add | Decision | Proof`
- Prereqs: M0 completed，安全与脱敏 plan-first 证据获批

负责人：架构负责人、平台工程师。

任务：

- 固定 `service.name`、`service.version`、`deployment.environment.name`；
- 明确 `service.namespace` 或 `project.id` 的项目映射；
- 统一 `trace_id`、`span_id` 在结构化日志中的字段名；
- 明确站点、租户、主机和 Kubernetes 资源属性；
- 定义敏感字段名单、删除规则、掩码规则和例外审批；
- 定义开发、测试、生产的采样策略；
- 定义 OTLP/HTTP、OTLP/gRPC 的 endpoint、TLS 和认证注入方式；
- 为 Java Agent、SDK 和 Collector 增加自动校验样例；
- 加入一条后端切换测试，确认应用镜像和业务代码不变。

交付物：

- `conventions/resources.md`
- `conventions/logging.md`
- `conventions/security.md`
- Java 接入样例和配置检查

退出条件：测试应用发送的三类信号属性一致，日志能关联 Trace，敏感字段在后端不可检索，后端切换只修改部署配置；owner docs 与 `docs/logs/` 已更新。

### 4.3 M2：搭建 PoC 与双写环境

Status: planned
Targets: PoC 隔离目录、Collector profiles、OpenObserve 单节点部署草案、测试负载
Skill: none

- Item Types: `Add | Proof`
- Prereqs: M1 completed，BOM/版本和离线部署 ask-first 批准完成

负责人：平台工程师。

任务：

- 固定 OpenObserve、Collector、Java Agent 和 Grafana Stack 对照组版本；
- 禁止 `latest`，记录镜像摘要与下载来源；
- 构建 OpenObserve 单节点部署和健康检查；
- 完成 Gateway profile，启用 batch、memory limiter、重试和持久队列；
- 完成 Offline profile，去掉运行期外网依赖；
- 完成 Migration Dual Write profile，两侧 exporter 独立配置队列与超时；
- 为 Collector 自身配置队列、失败、丢弃、接收和导出延迟监控；
- 准备连续序号数据生成器和可调负载；
- 在个人项目 A、公司项目 A 和离线环境完成首轮部署。

交付物：

- 三个 Collector profiles
- OpenObserve 单节点部署配置
- 测试数据生成器
- 固定 BOM 与镜像摘要
- 一键部署和销毁说明

退出条件：干净环境中 30 分钟内可看到 Log、Metric、Trace；双写任一侧停止时，另一侧继续接收；全部配置可从仓库重建；owner docs 与 `docs/logs/` 已更新。

### 4.4 M3：完成 P01 至 P13

Status: planned
Targets: `tests/poc/`、`evidence/`、`docs/testing/`
Skill: none

- Item Types: `Proof | Fix`
- Prereqs: M2 completed

负责人：测试工程师，平台工程师配合。

功能验证：

- 运行 Java Agent、SDK、Collector OTLP/HTTP 和 OTLP/gRPC 接入；
- 对照连续序号，核对接收量、时间戳、字段和 Trace 父子关系；
- 双跑 20 条查询语料，记录结果差异与性能；
- 重建 JVM、HTTP RED、主机、日志和 Trace 五组视图；
- 注入错误率、延迟、服务停止和日志关键字，验证告警触发与恢复；
- 让测试人员完成 10 个排障场景并记录耗时。

稳定性与故障验证：

- 连续运行至少 72 小时，覆盖稳态和峰值；
- OpenObserve 停止 10 分钟，验证持久队列与恢复排空；
- 强制终止 OpenObserve 和 Collector，检查历史数据和恢复时间；
- 注入磁盘余量不足、网络抖动和凭据错误；
- 验证短保留期、compaction 和空间回收；
- 记录 CPU、RSS、磁盘、I/O、队列和查询延迟；
- 与同负载、同硬件、同保留期的 Grafana Stack 对照。

交付物：P01 至 P13 的原始证据、缺陷单、结果汇总和初步评分。

退出条件：没有未解释的数据损坏；所有失败项均有缺陷编号、责任人和复测计划；P0 问题立即停止后续实施；测试记录和 `docs/logs/` 已更新。

### 4.5 M4：完成交付、安全和恢复能力

Status: planned
Targets: 离线发行草案、`docs/runbooks/`、`release/`、`docs/testing/`
Skill: none

- Item Types: `Add | Decision | Proof`
- Prereqs: M3 completed，离线交付 ask-first 批准持续有效

负责人：平台工程师、运维代表、安全/法务代表。

任务：

- 在干净主机完成全离线安装，不允许临时访问外网；
- 生成 BOM、SBOM、镜像摘要和来源清单；
- 完成漏洞扫描和例外记录；
- 轮换后端、Collector 和通知渠道凭据；
- 验证 TLS、最小权限、项目隔离和审计需求；
- 列出所有依赖 Enterprise 的能力、价格责任人和离线授权方式；
- 备份元数据、遥测数据和配置；
- 在另一台干净主机恢复，测量 RPO 和 RTO；
- 在副本上执行前一稳定版到目标版升级，再执行回退；
- 演练 Collector 切回 Grafana Stack；
- 由未参与编写的运维人员按 runbook 独立执行一次。

交付物：

- 离线安装包
- 安装、升级、备份、恢复和回退 runbook
- BOM、SBOM、摘要、漏洞报告和许可结论
- P14 至 P16 证据

退出条件：默认 RPO 不超过 15 分钟、RTO 不超过 60 分钟；runbook 可以由另一名执行者完成；所有 Enterprise 依赖和许可责任已确认；owner docs 与 `docs/logs/` 已更新。

### 4.6 M5：评审并形成 ADR

Status: planned
Targets: `docs/audits/`、`docs/architecture/`、ADR、根架构文档候选改动
Skill: check

- Item Types: `Decision | Proof`
- Prereqs: M4 completed，无开放 P0/P1

负责人：架构负责人、项目负责人。

任务：

- 逐条检查阻断条件；
- 关闭或明确接受 P2、P3 缺陷，P0、P1 不得带入试点；
- 给 OpenObserve 与 Grafana Stack 分别打分；
- 计算安装、升级、恢复的步骤数和人工时间差；
- 明确是否需要 Enterprise 功能及其预算；
- 写入已知差异、回退路径和下一次复评触发器；
- 评审 ADR，做出 Accepted、Deferred 或 Rejected 决定。

退出条件：ADR 有负责人签字，评分表可以追溯到原始证据，决策不依赖未验证的厂商宣传数据；Accepted 时同步 owner docs，Deferred/Rejected 时记录原因；`docs/logs/` 已更新。

### 4.7 M6：受控试点

Status: planned
Targets: 低风险试点环境、迁移配置、`docs/testing/`、缺陷记录
Skill: none

- Item Types: `Proof | Fix`
- Prereqs: M5 decision explicitly permits pilot，无开放 P0/P1

负责人：项目负责人、运维代表。

前置条件：ADR 为 Accepted 或明确允许延长试点的 Deferred，没有开放 P0、P1 缺陷。

任务：

- 选择个人项目 A 或同级低风险项目；
- 保留 Grafana Stack 回退路径，双写 7 至 14 天；
- 记录接收量、队列、丢弃、资源、查询和告警；
- 由实际使用者完成至少 5 个日常排障任务；
- 演练一次回退，确认应用不改代码；
- 评估运维工时、误报漏报和使用者反馈；
- 试点结束后停止长期双写，按 ADR 选择正式后端。

退出条件：试点期没有 P0、P1，关键告警无漏报，回退成功，实际运维数据没有使总分跌破 80；测试记录、owner docs 与 `docs/logs/` 已更新。

### 4.8 M7：准备 V1 发布

Status: planned
Targets: `distribution/`、`cli/`、dashboard/alert 资产、发行文档和 owner docs
Skill: check

- Item Types: `Add | Proof`
- Prereqs: M6 completed，ADR remains Accepted

负责人：平台工程师、项目负责人。

任务：

- 固定 V1 默认 profile 和支持边界；
- 给所有镜像、二进制和配置生成版本与摘要；
- 在空环境执行最终安装验收；
- 导入仪表盘和告警，注入数据完成冒烟测试；
- 发布升级、回退、已知问题和许可证说明；
- 保存验收报告、ADR 和签字记录；
- 归档 Grafana Stack reference profile，保证能按 runbook 启动。

退出条件：发布清单全过，发行物与证据一一对应，用户文档没有超出 V1 支持范围；完整验证、独立 closure audit 和 `docs/logs/` 更新完成。

## 5. 工作包与 PoC 编号映射

| 工作包 | 主要内容 | 对应 PoC | 依赖 |
|---|---|---|---|
| WP01 基线与治理 | 版本、资产、人员、风险、查询和排障语料 | 全部 | 无 |
| WP02 OTel 契约 | 资源、日志关联、脱敏、采样、后端接口 | P02、P03、P06、P15 | WP01 |
| WP03 Collector profiles | Gateway、Offline、Dual Write、持久队列和自监控 | P03、P09、P10、P13 | WP02 |
| WP04 OpenObserve 单节点 | 安装、健康、存储、保留和配置导出 | P01、P02、P10、P12 | WP01 |
| WP05 测试与对照 | 负载生成、查询语料、Grafana Stack 对照 | P02、P04、P05、P13 | WP01 至 WP04 |
| WP06 可视化与告警 | 仪表盘、关联排障、告警和通知 | P06、P07、P08 | WP02、WP04 |
| WP07 韧性与灾备 | 中断、异常重启、备份恢复、升级回退 | P09、P10、P11、P14 | WP03、WP04 |
| WP08 安全与供应链 | TLS、凭据、权限、SBOM、许可和离线分发 | P01、P15、P16 | WP04 |
| WP09 迁移与试点 | 双写、切换、只读保留、回退和实际使用 | P03 至 P14 | WP05 至 WP08 |
| WP10 V1 发布 | BOM、发行包、runbook、支持边界和签字 | 全部 | WP09 |

## 6. 验收执行规则

### 6.1 结果状态

| 状态 | 含义 |
|---|---|
| Pass | 达到门槛，证据完整，可由他人复核 |
| Fail | 未达到门槛，必须关联缺陷 |
| Blocked | 外部条件未满足，写明负责人和解除日期 |
| N/A | 当前 profile 不适用，必须由架构负责人批准 |

口头确认、截图缺少原始数据、手工配置无法重建，都不能标记为 Pass。

### 6.2 缺陷分级

| 级别 | 定义 | 处理规则 |
|---|---|---|
| P0 | 数据损坏、不可恢复丢失、严重安全问题或影响业务服务 | 立即停止，修复后重跑受影响阶段 |
| P1 | 核心接入、查询、告警、恢复或权限要求失败，没有可接受规避方案 | 不得进入试点或发布 |
| P2 | 非核心能力缺失、性能偏差或可用规避方案的功能问题 | 明确 Owner、期限和风险接受人 |
| P3 | 文档、易用性或低影响问题 | 可进入后续版本，但要进入已知问题 |

## 7. 分阶段验收清单

### 7.1 治理和基线

| ID | 验收项 | 验收标准 | 证据 | 结果 |
|---|---|---|---|---|
| GOV-01 | 负责人明确 | 每个工作包有 Owner 和验收人 | 责任表 | [ ] |
| GOV-02 | 现网版本冻结 | Grafana Stack 与 Collector 版本、摘要和配置已归档 | baseline inventory | [ ] |
| GOV-03 | 资产盘点 | 数据源、仪表盘、告警、通知、保留和权限无遗漏 | 资产清单 | [ ] |
| GOV-04 | 查询语料 | 固定 20 条查询，三类信号都有覆盖 | query corpus | [ ] |
| GOV-05 | 排障语料 | 固定 10 个场景和对照组耗时 | scenario record | [ ] |
| GOV-06 | 环境矩阵 | 三个 profile 的硬件、流量、基数和保留期已确认 | environment matrix | [ ] |
| GOV-07 | 门槛锁定 | P01 至 P16、阻断条件和评分规则完成评审 | 评审记录 | [ ] |

### 7.2 OTel 契约

| ID | 验收项 | 验收标准 | 证据 | 结果 |
|---|---|---|---|---|
| OTL-01 | 服务标识 | `service.name`、版本、环境、命名空间填写正确 | 三类信号样本 | [ ] |
| OTL-02 | 项目与站点 | 项目、租户、站点和主机属性命名一致 | 属性对照表 | [ ] |
| OTL-03 | 日志关联 | 结构化日志可按 `trace_id`、`span_id` 找到 Trace | 查询结果 | [ ] |
| OTL-04 | 时间正确 | 时区、时间戳精度和乱序行为符合约定 | 样本与查询 | [ ] |
| OTL-05 | 脱敏 | 预设敏感字段在后端不可检索 | 注入与查询证据 | [ ] |
| OTL-06 | 采样 | 开发、测试、生产策略有配置和预期结果 | 配置与计数 | [ ] |
| OTL-07 | 后端无关 | 切换后端只改部署配置，不改代码或应用镜像 | 切换记录 | [ ] |
| OTL-08 | 传输协议 | OTLP/HTTP 与 OTLP/gRPC 均完成接入测试 | P03 证据 | [ ] |

### 7.3 Collector profiles

| ID | 验收项 | 验收标准 | 证据 | 结果 |
|---|---|---|---|---|
| COL-01 | Gateway | 三类信号经 Collector 进入 OpenObserve | 配置与计数 | [ ] |
| COL-02 | Offline | 运行期不访问外网，依赖全部本地提供 | 网络审计日志 | [ ] |
| COL-03 | Dual Write | 两个后端独立接收，一侧失败不阻塞另一侧 | 故障注入记录 | [ ] |
| COL-04 | Batch | 批处理配置与负载规模匹配，无异常丢弃 | 配置与指标 | [ ] |
| COL-05 | Memory limiter | 峰值负载下无 OOM，拒绝和丢弃可观测 | 资源曲线 | [ ] |
| COL-06 | Retry | 临时网络错误按策略重试，失败有指标和日志 | 故障注入记录 | [ ] |
| COL-07 | 持久队列 | Collector 重启后队列继续发送 | P09、P10 证据 | [ ] |
| COL-08 | 自监控 | 队列、容量、导出失败、丢弃和延迟有告警 | 仪表盘与告警 | [ ] |
| COL-09 | 凭据隔离 | 后端凭据不进入应用镜像和业务仓库 | 镜像与配置检查 | [ ] |

### 7.4 OpenObserve 单节点与离线安装

| ID | 验收项 | 验收标准 | 证据 | 结果 |
|---|---|---|---|---|
| OOB-01 | 版本固定 | 二进制或镜像使用具体版本和摘要 | BOM、checksum | [ ] |
| OOB-02 | 干净安装 | 新主机按文档完成部署 | P01 记录 | [ ] |
| OOB-03 | 安装时限 | 30 分钟内看到首条三类信号 | 时间记录 | [ ] |
| OOB-04 | 无外网 | 离线安装和运行期间没有外部请求 | 网络审计日志 | [ ] |
| OOB-05 | 健康检查 | 进程、接收、查询、存储和磁盘状态可观测 | 健康检查输出 | [ ] |
| OOB-06 | 配置重建 | 清空环境后可从仓库恢复用户外的全部配置 | 重建记录 | [ ] |
| OOB-07 | 存储路径 | 数据、WAL、备份和临时目录容量与权限正确 | 文件系统检查 | [ ] |
| OOB-08 | 保留策略 | 过期数据删除，空间按记录周期回收 | P12 证据 | [ ] |

### 7.5 Logs、Metrics、Traces 与使用体验

| ID | 验收项 | 验收标准 | 证据 | 结果 |
|---|---|---|---|---|
| FUN-01 | 接收计数 | 稳态运行无可检测丢失 | 连续序号对照 | [ ] |
| FUN-02 | 字段正确 | 资源、属性、状态、时间和父子关系正确 | 抽样记录 | [ ] |
| FUN-03 | Metrics 查询 | 既定 PromQL 语义与对照结果一致 | 查询差异表 | [ ] |
| FUN-04 | Logs 查询 | 既定日志查询可迁移，差异有结论 | LogQL/SQL 对照 | [ ] |
| FUN-05 | Trace 查询 | 既定排障条件可检索到目标 Trace | Trace 查询记录 | [ ] |
| FUN-06 | 24 小时性能 | 关键查询 p95 不超过 3 秒 | 原始计时数据 | [ ] |
| FUN-07 | 7 天性能 | 关键查询 p95 不超过 10 秒 | 原始计时数据 | [ ] |
| FUN-08 | 关联排障 | 10 个场景全部完成，不慢于对照组 | 任务计时表 | [ ] |
| FUN-09 | 五组视图 | JVM、HTTP RED、主机、日志、Trace 视图完整 | 导出文件与数据 | [ ] |
| FUN-10 | 配置可移植 | 仪表盘清空后可批量重建 | 导入记录 | [ ] |
| FUN-11 | 告警触发 | 四类故障均按预期触发和恢复 | 告警历史 | [ ] |
| FUN-12 | 通知治理 | 模板、冷却、去重和路由验证通过 | 通知记录 | [ ] |

### 7.6 韧性、备份和升级

| ID | 验收项 | 验收标准 | 证据 | 结果 |
|---|---|---|---|---|
| RES-01 | 后端中断 | OpenObserve 停止 10 分钟，应用不受影响 | P09 记录 | [ ] |
| RES-02 | 队列排空 | 恢复后 30 分钟内排空，容量内无可检测丢失 | 队列曲线与计数 | [ ] |
| RES-03 | OpenObserve 重启 | 5 分钟内恢复接收和查询，无数据损坏 | P10 记录 | [ ] |
| RES-04 | Collector 重启 | 持久队列恢复，无队列内数据损坏 | P10 记录 | [ ] |
| RES-05 | 网络抖动 | 重试和超时符合策略，不产生无限积压 | 故障注入记录 | [ ] |
| RES-06 | 磁盘压力 | 达到阈值前告警，满盘行为有明确结果 | 故障注入记录 | [ ] |
| RES-07 | 备份完整 | 元数据、遥测、配置和密钥材料范围明确 | 备份清单 | [ ] |
| RES-08 | 恢复成功 | 新主机恢复后仪表盘、告警、用户和数据完整 | P11 记录 | [ ] |
| RES-09 | RPO | 默认不超过 15 分钟 | 时间线与数据对照 | [ ] |
| RES-10 | RTO | 默认不超过 60 分钟 | 恢复计时 | [ ] |
| RES-11 | 升级 | 前一稳定版到目标版升级成功 | P14 记录 | [ ] |
| RES-12 | 回退 | 按 runbook 回到原版本或原后端 | 回退记录 | [ ] |
| RES-13 | 独立执行 | 非编写者按 runbook 完成一次恢复 | 签字记录 | [ ] |

### 7.7 资源与稳定性

| ID | 验收项 | 验收标准 | 证据 | 结果 |
|---|---|---|---|---|
| PRF-01 | 72 小时运行 | 稳态与峰值都覆盖，期间无 OOM | 监控导出 | [ ] |
| PRF-02 | 内存走势 | 没有持续单调增长，增长项有解释和复测 | RSS 曲线 | [ ] |
| PRF-03 | CPU 余量 | 峰值后仍保留 30% 余量 | CPU 曲线 | [ ] |
| PRF-04 | 内存余量 | 峰值后仍保留 30% 余量 | RSS 与限制 | [ ] |
| PRF-05 | 磁盘增长 | 与接收量、保留期和压缩结果相符 | 容量记录 | [ ] |
| PRF-06 | 对照资源 | 同条件总体资源不高于 Grafana Stack | 对照表 | [ ] |
| PRF-07 | 并发查询 | 目标并发下查询和接收互不阻断 | 压测结果 | [ ] |
| PRF-08 | 容量模型 | 给出单节点容量、安全余量和扩容触发器 | capacity.md | [ ] |

### 7.8 安全、许可与供应链

| ID | 验收项 | 验收标准 | 证据 | 结果 |
|---|---|---|---|---|
| SEC-01 | TLS | 应用、Collector、后端链路按环境要求加密 | 配置与握手检查 | [ ] |
| SEC-02 | 凭据轮换 | 无需重建业务镜像即可轮换 | 轮换记录 | [ ] |
| SEC-03 | 默认账户 | 初始密码已替换，没有共享默认凭据 | 账户检查 | [ ] |
| SEC-04 | 最小权限 | 每类角色的访问范围符合项目要求 | 权限测试 | [ ] |
| SEC-05 | 项目隔离 | A 项目用户无法访问 B 项目数据 | 负向测试 | [ ] |
| SEC-06 | 审计 | 交付要求中的登录、配置和查询操作可审计 | 审计样本 | [ ] |
| SEC-07 | Enterprise 边界 | RBAC、SSO、Audit、Service Graph 等依赖已逐项确认 | 功能矩阵 | [ ] |
| SEC-08 | 许可 | AGPL、Enterprise 条款和分发方式获批准 | 审查记录 | [ ] |
| SEC-09 | SBOM | 二进制、镜像和主要依赖有 SBOM | SBOM 文件 | [ ] |
| SEC-10 | 漏洞扫描 | 高危漏洞已修复或有书面接受 | 扫描报告 | [ ] |
| SEC-11 | 来源与摘要 | 所有离线制品有来源、版本和 SHA-256 | checksum 清单 | [ ] |
| SEC-12 | 敏感信息 | 发行包、日志和证据中没有明文密钥 | 扫描记录 | [ ] |

细粒度 RBAC、SSO、审计或 Service Graph 属于项目强制要求，而所选版本无法提供时，SEC-04 至 SEC-07 直接 Fail，不能用流程约束替代产品能力。

### 7.9 迁移、试点和回退

| ID | 验收项 | 验收标准 | 证据 | 结果 |
|---|---|---|---|---|
| MIG-01 | 双写隔离 | 任一后端故障不影响另一侧和业务应用 | 故障注入记录 | [ ] |
| MIG-02 | 资产映射 | 每个查询、仪表盘和告警有迁移或保留结论 | 映射清单 | [ ] |
| MIG-03 | 历史数据 | 旧数据只读保留期和责任人明确 | 数据处置计划 | [ ] |
| MIG-04 | 切换窗口 | 变更步骤、观察期和联系人完成评审 | 变更单 | [ ] |
| MIG-05 | 回退触发器 | 数据丢失、内存、查询、告警、恢复和权限阈值已量化 | 回退计划 | [ ] |
| MIG-06 | 回退演练 | Collector 切回 Grafana Stack，应用不改代码 | 演练记录 | [ ] |
| MIG-07 | 试点周期 | 连续运行 7 至 14 天 | 试点时间线 | [ ] |
| MIG-08 | 试点缺陷 | 没有开放 P0、P1 | 缺陷清单 | [ ] |
| MIG-09 | 实际排障 | 使用者完成至少 5 个真实任务 | 任务记录 | [ ] |
| MIG-10 | 停止双写 | 试点后按 ADR 停止长期双写 | 配置变更记录 | [ ] |

### 7.10 V1 发布

| ID | 验收项 | 验收标准 | 证据 | 结果 |
|---|---|---|---|---|
| RLS-01 | 阻断条件 | 全部通过 | 门槛清单 | [ ] |
| RLS-02 | 加权总分 | 不少于 80，且不低于对照组 | 评分表 | [ ] |
| RLS-03 | 维护效率 | 安装、升级、恢复人工时间和步骤至少改善 20% | 对照计算 | [ ] |
| RLS-04 | Enterprise 依赖 | 没有未批准购买或未确认离线授权的依赖 | 审批记录 | [ ] |
| RLS-05 | ADR | Accepted，并有负责人签字 | ADR | [ ] |
| RLS-06 | 离线发行物 | BOM、SBOM、摘要、镜像和文档齐全 | release 目录 | [ ] |
| RLS-07 | 最终冒烟 | 空环境安装，三类信号、仪表盘和告警通过 | 冒烟记录 | [ ] |
| RLS-08 | 已知问题 | P2、P3 有影响、规避和计划 | known-issues.md | [ ] |
| RLS-09 | 回退路径 | Grafana Stack reference profile 可启动 | 回退演练 | [ ] |
| RLS-10 | 支持边界 | 明确不支持 HA、长期双写和全量历史迁移 | 发布说明 | [ ] |

## 8. 阻断条件验收

以下清单必须全部勾选，才能进入默认后端决策：

- [ ] P02、P09、P10、P11 没有未解释的数据丢失或存储损坏。
- [ ] 三个 profile 均能接收和查询 Logs、Metrics、Traces。
- [ ] 切换后端没有修改业务代码和应用镜像。
- [ ] 离线安装、升级、备份、恢复和回退均已实际执行。
- [ ] 权限、安全、Enterprise 功能与许可成本有获批方案。
- [ ] AGPL、商业许可和分发方式完成项目级审查。
- [ ] 所有 P0、P1 缺陷关闭并完成回归。
- [ ] 原始证据可以由另一名工程师复核。

任一项未勾选，OpenObserve 不得成为 V1 默认后端。

## 9. 加权评分表

每项按 0 至 5 分打分，得分依据必须指向证据目录。折算分为 `评分 ÷ 5 × 权重`。

| 维度 | 权重 | OpenObserve 评分 | 折算分 | Grafana Stack 评分 | 折算分 | 证据 |
|---|---:|---:|---:|---:|---:|---|
| 稳定性与恢复 | 25 |  |  |  |  |  |
| 可维护与离线交付 | 20 |  |  |  |  |  |
| OTel 集成与迁移成本 | 15 |  |  |  |  |  |
| 查询、仪表盘与使用体验 | 15 |  |  |  |  |  |
| 权限、安全与合规 | 15 |  |  |  |  |  |
| 资源与许可成本 | 10 |  |  |  |  |  |
| **总分** | **100** |  |  |  |  |  |

决策规则：

| 结果 | 处理 |
|---|---|
| 阻断条件全过，总分不少于 80，不低于对照组，维护效率改善至少 20% | 进入 Accepted 评审 |
| 70 至 79，或试点证据不足 | Deferred，延长试点，不切默认值 |
| 低于 70，或任一阻断条件失败 | Rejected，Grafana Stack 保持默认 |

## 10. 试点期间每日检查

- [ ] OpenObserve 与 Collector 进程健康。
- [ ] 接收、导出、失败、重试和丢弃指标无异常。
- [ ] 持久队列没有持续增长。
- [ ] CPU、RSS、磁盘和 I/O 在容量模型范围内。
- [ ] 三类信号最新数据可查，时间戳正确。
- [ ] 关键告警完成至少一次状态评估。
- [ ] 备份任务成功，最近一次恢复点可识别。
- [ ] 没有新的高危漏洞、凭据或许可问题。
- [ ] 当日缺陷、变更和人工操作已记录。

出现数据损坏、无法恢复的数据丢失、业务受影响、严重安全问题或关键告警漏报时，立即停止试点并执行回退。

## 11. 验收报告模板

```text
OpenScope Build ID:
验收日期：
验收环境：
OpenObserve 版本：
Collector 版本：
Java Agent 版本：
Grafana Stack 对照版本：

阻断条件：Pass / Fail
OpenObserve 加权总分：
Grafana Stack 加权总分：
维护效率改善：
P0 未关闭数量：
P1 未关闭数量：
Enterprise 功能依赖：
许可结论：

决定：Accepted / Deferred / Rejected
决定理由：
已知差异：
回退路径：
下次复评触发器：
```

## 12. 签字

| 角色 | 姓名 | 结论 | 日期 | 备注 |
|---|---|---|---|---|
| 项目负责人 |  |  |  |  |
| 架构负责人 |  |  |  |  |
| 平台工程师 |  |  |  |  |
| 测试负责人 |  |  |  |  |
| 运维代表 |  |  |  |  |
| 安全/法务代表 |  |  |  |  |

最终签字只确认证据和风险已被理解。OpenObserve 的版本、许可、Enterprise 能力或部署拓扑发生变化时，应重新检查受影响的验收项；进入 HA 前必须新建 ADR，不能沿用单节点 PoC 结论。

## 13. Draft Review Record

- Self-check 2026-09-16：已按当前 V0.1 实现、根架构合同、Protected Areas、P01 至 P16 和回退要求检查范围；self-check 不是 independent review，计划保持 `draft`。
- Independent draft review：pending。实施不得在该项被人类 reviewer 或独立 reviewer 记录为 accepted 前开始。

## 14. Closure Gates

- [ ] in-scope behavior is complete
- [ ] relevant requirements and owner docs are aligned
- [ ] P01 至 P16 全部有明确结果和原始证据
- [ ] full repository verification has run and output is recorded
- [ ] scoped verification is not conflated with full verification
- [ ] no confirmed defect or contract drift was downgraded to follow-up
- [ ] independent draft review completed and recorded
- [ ] plan status、phase status、checklist、ADR 和 log 文本一致
- [ ] independent closure audit accepted closure
- [ ] closure evidence exists in repository files

## 15. Deferred But Adjudicated

### OpenObserve HA

- Classification: `out-of-scope improvement`
- Why Not Blocking Closure: 本轮只验证单节点与生产 Gateway，HA 的 Kubernetes、对象存储、PostgreSQL 和 NATS 属于另一结果面。
- Reopen Trigger: 单节点无法满足 RTO/RPO、资源或查询目标，或业务明确要求多节点高可用。
- Successor Required: yes

### 全量历史数据迁移

- Classification: `out-of-scope improvement`
- Why Not Blocking Closure: 默认方案让旧 Grafana Stack 只读保留到原保留期结束，避免为一次性数据搬迁扩大风险。
- Reopen Trigger: 法规或业务要求必须在新后端查询历史数据。
- Successor Required: yes

### 长期双写

- Classification: `watch-only residual`
- Why Not Blocking Closure: 双写只承担对照和回退验证，长期保留会增加成本、背压和运维面。
- Reopen Trigger: 出现明确的审计、迁移或容灾需求，且有独立容量与故障隔离设计。
- Successor Required: no

## 16. Closure

Status Note: open。当前只完成计划草案，尚未完成独立 draft review、实施、验证或 closure audit。

Closure Audit Evidence:

- Auditor / Agent: pending
- Evidence: pending

Follow-up:

- 独立 draft review 接受后，把 Plan Status 改为 `active`，再按 M0 至 M7 顺序执行。
