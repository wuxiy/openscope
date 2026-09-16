# OpenScope 架构升级方案

> 文档类型：架构候选分析，不是当前生效合同
> 状态：提案，等待 PoC 验证、独立计划评审与 ADR 决策
> 基线日期：2026-09-16
> 当前权威：`OpenScope-项目架构.md`、`OpenScope-技术架构.md` 与 `distribution/bom.yaml`
> 适用范围：评估 OpenScope V1 及后续小型内网、公司内部、医院和政务交付场景的默认后端

当前生效架构仍是 OpenTelemetry Collector + Prometheus + Loki + Tempo + Grafana。本文件记录 OpenObserve 候选方案和决策门槛；在 ADR 为 Accepted 且权威架构文档完成同步前，不改变现有支持范围、BOM 或发行物。

## 1. 决策摘要

OpenObserve 进入 OpenScope V1 默认后端候选。PoC 通过后，V1 的正式维护范围从 `OpenTelemetry Collector + Prometheus + Loki + Tempo + Grafana` 收敛为 `OpenTelemetry + OpenTelemetry Collector + OpenObserve`。Grafana Stack 保留为能力基准、迁移回退方案和未来规模化后端，不在 V1 同时承诺同等级维护。

这项调整不改变采集标准。OpenTelemetry（OTel）继续承担应用埋点、语义约定和 OTLP 数据契约；OpenTelemetry Collector 继续承担遥测网关职责，在本地开发和低风险单服务中可以省略，在生产、弱网络、多服务、文件日志、主机指标、脱敏、采样或多后端场景中默认部署。

OpenObserve 的优势集中在小中规模场景：单节点可以把日志、指标、链路、查询、仪表盘和告警放进一个后端，减少镜像、配置、存储、升级与排障面。它目前不能直接视为 Grafana Stack 的全面替代。OpenObserve v1.0.0 于 2026 年 9 月 11 日发布，是首个 1.x GA；官方 HA 架构仍需要 Kubernetes、对象存储、PostgreSQL、NATS 及五类节点；Service Graph、SSO、RBAC 等能力存在企业版边界。[OpenObserve v1.0.0 发布说明](https://github.com/openobserve/openobserve/releases/tag/v1.0.0)、[OpenObserve 架构](https://openobserve.ai/docs/architecture/)、[OpenObserve 企业版功能](https://openobserve.ai/docs/features/enterprise/)

本提案的决策状态是“有条件推荐”。PoC 的稳定性、恢复、权限、离线交付和查询兼容性门槛全部通过后，OpenObserve 才能成为 V1 默认后端。

## 2. 背景与目标

### 2.1 当前架构

OpenScope 现有方案以 OpenTelemetry 为采集层，以 Collector 为数据管道，后端由 Prometheus、Loki、Tempo 和 Grafana 组成：

```text
Applications
    │
    ▼
OpenTelemetry SDK / Agent
    │ OTLP
    ▼
OpenTelemetry Collector
    ├── Metrics ──► Prometheus
    ├── Logs ─────► Loki
    └── Traces ───► Tempo
                       │
                       ▼
                    Grafana
```

本文沿用项目中的“Grafana Stack”称呼。严格的 LGTM 通常以 Mimir 作为 Metrics 后端，OpenScope 当前用 Prometheus，更符合已有规模与单机部署需求。

### 2.2 约束发生了变化

OpenScope 当前面对的项目以个人服务、家用服务器、公司内部平台、小型内网、医院和政务交付为主。它们更看重：

- 离线安装、升级和故障恢复可以由少量人员完成；
- 后端组件少，资源占用和日常巡检项可控；
- Java 服务接入简单，后续还能扩展到 Go、Node.js 和 Python；
- 业务代码不绑定某个后端；
- 弱网络下允许缓存、重试和恢复；
- 交付包可以固定版本、校验摘要，并在无外网环境完成部署；
- 发生规模增长或治理要求变化时，仍有迁往其他 OTLP 后端的路径。

超大规模、每种信号独立扩缩容和最广泛的社区资产仍然重要，但不再占 V1 最高权重。

### 2.3 本次升级要解决的事

本次升级只调整默认后端与部署拓扑，不修改 OpenScope 的开放标准定位。目标包括：

- 减少 V1 正式维护的后端数量；
- 为轻量单节点和生产网关提供清晰边界；
- 用 PoC 数据决定是否替换默认后端；
- 保留 Grafana Stack 的回退能力，避免一次性迁移；
- 把仪表盘、告警、数据保留、备份恢复和离线升级纳入发行规范。

本次不承诺 OpenObserve HA 方案，也不承诺把历史遥测数据完整搬迁到新后端。历史数据默认留在旧系统中只读保留，直到超过原有保留期。

## 3. 候选目标架构

### 3.1 OpenScope V1 的分层

```mermaid
flowchart TB
    A[Applications] --> B[OTel SDK / Agent]
    B -->|OTLP| C{Deployment profile}
    C -->|Lite| D[OpenObserve]
    C -->|Gateway| E[OTel Collector]
    E --> D
    E -. Reference / fallback .-> F[Prometheus + Loki + Tempo]
    F --> G[Grafana]
```

各层职责如下：

| 层 | V1 组件 | 职责 | 稳定边界 |
|---|---|---|---|
| Instrumentation | OTel SDK、Java Agent 及后续语言 Agent | 生成 Logs、Metrics、Traces，遵守 OTel 语义约定 | 业务代码不调用 OpenObserve 专用 SDK |
| Protocol | OTLP/HTTP、OTLP/gRPC | 统一传输契约 | 后端切换只改配置和凭据 |
| Gateway | OTel Collector | 批处理、过滤、脱敏、资源补充、采样、队列、重试、路由、主机指标和文件日志 | Lite 可省略，生产默认保留 |
| Default backend candidate | OpenObserve | 接收、存储、查询、展示与告警 | PoC 通过后才成为默认 |
| Reference backend | Prometheus、Loki、Tempo、Grafana | 能力基准、回退与未来规模化选项 | V1 不承诺与默认后端双线同级维护 |

OpenObserve 原生接收 Logs、Metrics 和 Traces 的 OTLP 数据，并支持 OTLP/HTTP 与 OTLP/gRPC。[OpenObserve OTLP 接入文档](https://openobserve.ai/docs/ingestion/logs/otlp/)

### 3.2 Lite 模式

```text
Application
    │
OTel SDK / Agent
    │ OTLP
    ▼
OpenObserve
```

Lite 模式用于本地开发、个人项目、演示、短期测试和单服务低风险环境。应用直接发送 OTLP，减少一个常驻进程。采用该模式前应同时满足：网络稳定、凭据暴露风险可控、不需要文件日志和主机指标、不需要集中脱敏或采样、短时后端中断允许损失少量遥测数据。

### 3.3 Gateway 模式

```text
Applications / Hosts / File Logs
              │
              ▼
      OpenTelemetry Collector
      ├── filter / redact
      ├── enrich / sample
      ├── batch / retry
      └── persistent queue
              │ OTLP
              ▼
         OpenObserve
```

Gateway 模式是生产默认拓扑。OpenTelemetry 官方将网关模式用于集中凭据、过滤和采样，也明确指出它会增加一个维护与故障点。[OTel Collector 网关部署](https://opentelemetry.io/docs/collector/deploy/gateway/)

Collector 的发送队列、指数退避和基于 `file_storage` 的持久队列，可以在后端短时不可用或 Collector 重启时降低数据丢失风险。队列满、重试超时、磁盘故障或容量耗尽时仍可能丢数据，因此需要按业务流量计算容量并监控队列水位。[OTel Collector 韧性说明](https://opentelemetry.io/docs/collector/resiliency/)

Gateway 模式适用于公司项目 A、多服务平台、公司内部环境、医院和政务交付，也适用于需要统一 TLS、凭据、脱敏、路由和断连恢复的场景。

### 3.4 Scale / Reference 模式

当单节点的容量、可用性或治理能力不再满足要求时，重新比较两条路线：

```text
Route A: OTel Collector ──► OpenObserve HA
Route B: OTel Collector ──► Prometheus + Loki + Tempo ──► Grafana
```

OpenObserve HA 不再具有单二进制的运维优势。官方架构要求 Kubernetes、对象存储、PostgreSQL、NATS，以及 Router、Ingester、Compactor、Querier、Scheduler 五类节点。[OpenObserve 架构](https://openobserve.ai/docs/architecture/)

进入这一阶段后，应按实际吞吐、查询并发、可用性目标、权限模型和团队经验重新评估，不能直接沿用 V1 单节点结论。

## 4. OpenObserve 与当前 Grafana Stack 的比较

以下结论针对 OpenScope 的当前场景和 2026-09-16 的产品状态。它是选型判断，不代替 PoC 基准数据。

| 维度 | OpenObserve | Prometheus + Loki + Tempo + Grafana | OpenScope 判断 |
|---|---|---|---|
| 小规模部署 | 单节点包含存储、查询和 UI；Collector 可选 | 至少维护多个后端、数据源与 UI | OpenObserve 更适合 V1 轻量交付 |
| 日常维护 | 一套主要版本、配置、健康检查和保留策略 | 多套版本、配置、存储、数据源与升级节奏 | OpenObserve 占优 |
| OTel 集成 | 统一 OTLP 入口覆盖三类信号 | Collector 需要分别路由到各后端 | 两者都可保持应用侧 OTel 原生 |
| 查询与使用 | Logs 以 SQL/全文检索为主，Metrics 支持 PromQL，界面统一 | PromQL、LogQL、TraceQL 分工清晰，Grafana 关联能力成熟 | 入门和日常排障偏向 OpenObserve，专业深度偏向 Grafana Stack |
| Metrics | 支持 Prometheus 兼容接入与 PromQL，仍需验证查询覆盖和性能 | Prometheus 的数据模型、PromQL 和 exporter 生态成熟 | Grafana Stack 占优 |
| Logs | 统一存储和 SQL 查询，减少数据源切换 | Loki 的标签模型、LogQL 和现有资产丰富 | 按现有查询语料做 PoC |
| Traces | 内置 Trace 查询和展示 | Tempo、TraceQL、metrics-generator 与 Grafana 联动完整 | 复杂追踪分析偏向 Grafana Stack |
| 仪表盘与告警 | 产品内置，减少 provisioning 面 | Grafana 功能、插件和社区模板更多 | OpenObserve 易维护，Grafana 上限更高 |
| Service Graph | 官方文档标为 Enterprise-only | Tempo metrics-generator 或 Alloy 可生成服务图指标，由 Grafana 展示 | 完全 OSS 场景下 Grafana Stack 占优 |
| 权限与合规 | SSO、RBAC、Audit Trail 等存在企业版边界 | 需要按现有部署和 Grafana 版本核对 | 医院、政务项目必须单独过门槛 |
| 单节点故障域 | 后端、查询、UI、告警共享故障域 | 各信号后端可以独立故障 | Grafana Stack 隔离更好 |
| HA 与横向扩展 | 进入 HA 后依赖项和节点角色明显增加 | 各信号可独立扩缩容，经验与生态更丰富 | 规模化阶段重新选型 |
| 离线交付 | 单节点包更小，安装和升级步骤更少 | 多镜像、多配置和版本矩阵 | OpenObserve 占优 |
| 后端锁定 | 仪表盘、告警、SQL 和流水线会形成产品绑定 | 各组件接口和社区资产更易拆换 | 保持 OTLP 边界，并把配置纳入版本控制 |
| 成熟度 | 首个 1.x GA 刚发布，版本活跃，仍需观察补丁质量 | 组件有更长的生产使用历史 | Grafana Stack 占优 |
| 许可证与版本边界 | OSS 为 AGPL-3.0，另有 Enterprise 功能与许可 | 各组件分别核对许可证和版本 | 两边都需清单化审查，OpenObserve 还需确认功能版本 |

Prometheus 从 2012 年开始演进，强调独立节点和故障期间可用的监控能力；Loki 和 Tempo 分别提供日志与追踪的专用存储和查询模型。[Prometheus 概览](https://prometheus.io/docs/introduction/overview/)、[Loki 架构](https://grafana.com/docs/loki/latest/get-started/architecture/)、[Tempo 架构](https://grafana.com/docs/tempo/latest/introduction/architecture/)

OpenObserve 单节点默认使用 SQLite 和本地磁盘，也可以把 Parquet 数据放入兼容对象存储；其内置 UI、仪表盘和告警减少了组件拼装工作。[OpenObserve 架构](https://openobserve.ai/docs/architecture/)、[OpenObserve 仪表盘](https://openobserve.ai/docs/user-guide/analytics/dashboards/)、[OpenObserve 告警](https://openobserve.ai/docs/user-guide/analytics/alerts/)

### 4.1 为何把 OpenObserve 提升为 V1 默认后端候选

OpenScope V1 的主要成本来自交付和长期维护，不是单项查询能力不足。OpenObserve 能把原本分散在四个后端中的安装、存储、健康检查、升级、备份和 UI 配置集中到一套产品中。对个人项目 A、低流量 Spring Boot 项目、家用服务器和离线单机交付，这一变化有机会明显减少维护工作。

候选不等于已定案。首个 1.x GA 的发布时间很近，OpenObserve 的实际内存走势、查询兼容、升级可靠性、备份恢复和异常重启行为都需要在 OpenScope 的数据与硬件上验证。官方单机性能数字和存储成本宣传只作为容量测试的参考，不进入决策评分。

### 4.2 Grafana Stack 继续保留的原因

Grafana Stack 提供更成熟的 Metrics、Traces、仪表盘、社区资产和故障隔离。Tempo 的 metrics-generator 可以从追踪生成 RED 指标和服务图指标，并写入 Prometheus 兼容后端，Grafana 再负责展示。[Tempo Service Graph](https://grafana.com/docs/tempo/latest/metrics-from-traces/service_graphs/)

以下任一条件成立时，应优先保留或回到 Grafana Stack：

- PoC 出现无法接受的数据丢失、内存增长、查询错误或恢复失败；
- 项目要求完全 OSS，同时强制需要 Service Graph、细粒度 RBAC、SSO 或审计；
- PromQL、LogQL、TraceQL 资产迁移成本超过维护收益；
- 各信号需要独立扩缩容或独立故障域；
- OpenObserve HA 的依赖和运维复杂度不低于现有方案；
- 既有 exporter、仪表盘和告警规则是项目的主要生产资产。

## 5. OpenTelemetry 和 Collector 的保留边界

### 5.1 OpenTelemetry 是长期契约

OpenScope 对业务应用暴露 OTel SDK、自动探针、语义约定和 OTLP，不暴露 OpenObserve 专用数据模型。应用侧需要统一以下资源属性：

- `service.name`
- `service.version`
- `deployment.environment.name`
- `service.namespace` 或 OpenScope 约定的 `project.id`
- `host.name`、`k8s.cluster.name` 等运行环境标识
- 日志中的 `trace_id` 与 `span_id`

这些字段决定跨日志、指标和追踪的查询与关联效果，也让后端切换保持为配置变更。

### 5.2 Collector 是生产数据面

Collector 不再是所有场景的强制依赖，但继续作为 OpenScope Gateway 发布。它负责：

- 接收 OTLP、Prometheus scrape、filelog 和 hostmetrics；
- 补充项目、站点、环境和租户资源属性；
- 在进入后端前完成敏感字段删除、掩码和过滤；
- 执行 head sampling 或 tail sampling；
- 批处理、限流、重试和持久队列；
- 在 PoC 与迁移期并行输出到两个后端；
- 隔离后端凭据，避免凭据散落到每个应用；
- 暴露自身队列、失败、丢弃和导出延迟指标。

### 5.3 防止后端绑定的规则

- 业务代码只依赖 OTel API 和语义约定；
- 后端地址、组织、流名与认证信息只出现在部署配置；
- OpenObserve 仪表盘、告警、流水线和保留策略必须导出并纳入版本控制；
- OpenScope 不修改或 fork OpenObserve 源码，扩展优先放在 Collector 和模板层；
- OpenObserve 专用 SQL 只用于后端资产，不进入业务服务；
- 每个 V1 版本保留一条经过验证的 OTLP 回退路径；
- Collector 配置按 `lite`、`gateway`、`offline` 和 `migration-dual-write` 分 profile 管理。

## 6. PoC 验证计划

### 6.1 验证对象

PoC 使用三个真实程度不同的 profile：

| Profile | 代表场景 | 主要数据 | 验证重点 |
|---|---|---|---|
| A：个人自研项目 | 单体或少量 Spring Boot 服务、低流量 | JVM / HTTP Metrics、应用日志、Trace | 接入、查询、资源、Lite 模式 |
| B：公司内部项目 | 多服务，加 PostgreSQL、Redis 等依赖 | 三类信号、主机指标、文件日志 | Gateway、关联、告警、并发查询 |
| C：离线交付 | 模拟医院或政务单机，无外网 | 固定版本、离线镜像和安装包 | 安装、升级、备份、恢复、安全基线 |

Grafana Stack 使用同一批遥测、同一硬件或等价配额、同一保留期，作为对照组。所有结果记录版本、配置、数据量、字段数、基数、查询时间窗和并发数。

### 6.2 测试周期

建议按以下顺序执行：

1. 完成功能和离线安装基线；
2. 连续运行至少 72 小时，覆盖稳定负载与峰值负载；
3. 注入网络中断、后端重启、Collector 重启和磁盘压力；
4. 在副本数据上执行升级、备份恢复与回退；
5. 让实际使用者完成一组日常排障任务并记录耗时。

72 小时用于发现明显的内存增长、队列积压和 compaction 问题，不足以证明长期稳定。进入生产前还需要一个受控试点周期。

### 6.3 用例与验收门槛

表中的数值是 PoC 默认门槛。正式项目已有 SLA 时，以更严格的一项为准。

| ID | 验证项 | 方法 | 通过门槛 |
|---|---|---|---|
| P01 | 离线安装 | 从干净主机安装固定版本，导入本地镜像与配置 | 全程无外网；30 分钟内看到首条 Log、Metric 和 Trace；步骤可重复 |
| P02 | 三类信号接入 | 发送带连续序号的合成数据，并对照应用侧计数 | 稳态运行无可检测丢失；字段、时间戳、资源属性和 Trace 关系正确 |
| P03 | OTel 兼容 | Java Agent、SDK、Collector OTLP/HTTP 和 OTLP/gRPC 分别接入 | 不修改业务代码；只通过标准 OTel 配置完成切换 |
| P04 | 常用查询 | 运行预先固定的 20 条 PromQL、日志和 Trace 查询语料 | 结果语义经人工抽样一致；不支持项有明确替代或被列为阻断项 |
| P05 | 查询性能 | 执行 1 小时、24 小时和 7 天窗口查询，记录冷、热缓存 | 关键查询 p95：24 小时不超过 3 秒，7 天不超过 10 秒；超限项说明原因并复测 |
| P06 | 关联排障 | 从错误日志定位 Trace，再定位服务、接口和相关指标 | 10 个预设故障全部可定位；每个任务不超过现有 Grafana Stack 基线耗时 |
| P07 | 仪表盘 | 重建 JVM、HTTP RED、主机、日志和 Trace 五组视图 | 数据正确；刷新稳定；配置可导出、清空后可重建 |
| P08 | 告警 | 注入高错误率、高延迟、服务停止和日志关键字 | 全部按期触发和恢复；通知模板、冷却、去重和历史记录可验证 |
| P09 | 后端中断 | OpenObserve 停止 10 分钟，Collector 使用持久队列 | 应用不受影响；恢复后在 30 分钟内排空；队列容量内无可检测丢失 |
| P10 | 异常重启 | 分别强制终止 OpenObserve 和 Collector | 5 分钟内恢复接收与查询；历史数据可查；无存储损坏 |
| P11 | 备份恢复 | 把元数据与遥测数据恢复到一台干净主机 | 默认 RPO 不超过 15 分钟、RTO 不超过 60 分钟；仪表盘、告警、用户和保留策略完整 |
| P12 | 数据保留 | 配置短保留期并观察删除和磁盘回收 | 过期数据按策略删除；空间在一个记录到案的 compaction 周期内回收 |
| P13 | 资源走势 | 72 小时采集 CPU、RSS、磁盘、I/O、队列和查询指标 | 无持续单调内存增长、无 OOM；峰值保留 30% 资源余量；总体资源不高于对照组 |
| P14 | 升级与回退 | 在副本上执行前一稳定版到目标版升级，再按 runbook 回退 | 数据和配置兼容；回退步骤可执行；总维护时间低于对照组升级基线 |
| P15 | 权限与安全 | 验证 TLS、凭据轮换、最小权限、项目隔离和审计要求 | 所有交付必需项通过；依赖 Enterprise 的能力已确认预算、许可和离线授权方式 |
| P16 | 许可证与供应链 | 核对 AGPL、Enterprise 条款、SBOM、镜像摘要和漏洞扫描 | 法务或项目负责人接受；版本、摘要、依赖和来源可追踪 |

### 6.4 统一记录表

每轮测试至少记录以下数据，避免用主观星级代替结果：

| 类别 | 指标 |
|---|---|
| 环境 | CPU、内存、磁盘类型、文件系统、容器运行时、操作系统 |
| 版本 | OpenObserve、Collector、Java Agent、Grafana Stack 各组件版本 |
| 负载 | 每秒 Logs、Metrics points、Spans，平均记录大小，字段数与基数 |
| 资源 | 空闲与负载下 CPU p50/p95、RSS p50/p95、磁盘增量、I/O |
| 查询 | 查询文本、窗口、并发、冷热缓存、p50/p95/p99、结果行数 |
| 可靠性 | 接收、成功导出、重试、丢弃、队列峰值、恢复时间 |
| 运维 | 安装、升级、备份、恢复、故障定位所需步骤与人工时间 |
| 使用 | 预设排障任务完成率、耗时、失败原因和使用者反馈 |

## 7. 决策门槛

### 7.1 阻断条件

以下条件必须全部满足：

- P02、P09、P10、P11 没有未解释的数据丢失或存储损坏；
- 三个 profile 均能接收和查询 Logs、Metrics、Traces；
- 应用侧保持 OTel 原生，切换后端不改业务代码；
- P15 的权限与安全要求有可接受方案，包含许可成本；
- 离线安装、升级、备份、恢复和回退 runbook 已实际执行；
- AGPL、Enterprise 功能边界和分发方式完成项目级审查；
- 没有未关闭的 P0、P1 缺陷。

任一阻断条件失败，Grafana Stack 继续作为 V1 默认后端。问题修复后可以重新跑 PoC，不做带缺陷上线。

### 7.2 加权评分

阻断条件通过后，按同一张评分表比较两套方案：

| 维度 | 权重 | 评分依据 |
|---|---:|---|
| 稳定性与恢复 | 25 | P02、P09、P10、P11、P13、P14 |
| 可维护与离线交付 | 20 | 安装、升级、备份、恢复步骤和人工时间 |
| OTel 集成与迁移成本 | 15 | P03、查询与资产迁移量、回退难度 |
| 查询、仪表盘与使用体验 | 15 | P04 至 P08、真实排障任务 |
| 权限、安全与合规 | 15 | P15、功能版本边界、凭据和审计 |
| 资源与许可成本 | 10 | P13、硬件需求、商业许可和支持成本 |

每个维度按 0 至 5 分评分，折算为 100 分。OpenObserve 成为 V1 默认后端需要同时满足：

- 总分不少于 80；
- 不低于 Grafana Stack 对照组；
- “可维护与离线交付”至少比对照组提高 20%，按人工时间和步骤数计算；
- 没有依赖未确认购买的 Enterprise 能力；
- 项目负责人批准 ADR。

70 至 79 分进入延长试点，不切换默认值；低于 70 分或阻断条件失败，结束本轮替换。

## 8. 迁移路径

### 8.1 准备与资产盘点

冻结当前 Grafana Stack 的版本和配置，建立迁移清单：数据源、Collector pipeline、保留期、20 条查询语料、仪表盘、告警、通知渠道、用户权限、备份和恢复方式。没有使用记录或无人处理的告警先下线，避免把无效资产原样搬迁。

同时定义 OpenScope 后端接口：OTLP endpoint、认证头、资源属性、项目与环境命名、Trace 与日志关联字段、健康检查和可用性探针。

### 8.2 双写验证

通过 Collector 的独立 exporter 把同一批遥测并行发送到 OpenObserve 和 Grafana Stack。两个 exporter 分别配置队列、重试、超时和自监控，避免一侧背压拖慢另一侧。

双写只用于 PoC 和短期迁移。长期双写会增加成本与运维面，不属于 V1 目标架构。

### 8.3 查询、仪表盘与告警迁移

Metrics 的 PromQL 先直接迁移，再用固定语料核对语义和性能。LogQL 需要转换为 OpenObserve SQL，TraceQL 查询需要按 OpenObserve 的 Trace 查询能力重建。官方提供 Grafana 仪表盘与告警迁移工具，也明确指出 LogQL 到 SQL 仍可能需要人工处理。[OpenObserve 仪表盘与告警迁移](https://openobserve.ai/docs/migration/migrate-from-grafana-to-openobserve/dashboards-and-alerts/)

迁移后的每项资产必须满足：可导出、可版本控制、可在空环境重建、能触发一条验证数据。不能只在 UI 中手工保存。

### 8.4 切换顺序

1. 个人项目 A 或同级低风险项目先切换；
2. 公司项目 A 选择一个非关键环境，保留 7 至 14 天双写观察；
3. 新安装包把 OpenObserve 设为默认后端，Grafana Stack 改为显式 profile；
4. 已交付环境保持原配置，按项目窗口选择迁移，不强制原地升级；
5. 迁移完成后让旧 Grafana Stack 只读运行到原保留期结束；
6. 备份旧配置和最终数据清单后，再按单独变更单下线旧组件。

### 8.5 回退策略

以下情况触发回退：出现未解释的数据丢失或损坏、连续内存增长、关键查询结果不一致、告警漏报、恢复超出 SLA、权限隔离不满足交付要求，或升级无法按 runbook 回退。

回退时停止新数据进入 OpenObserve，Collector exporter 指回已保留的 Grafana Stack；OpenObserve 保持只读用于问题分析。应用配置和业务代码不变。只有在 Grafana Stack 接收与关键告警恢复后，才结束事件处理。

## 9. 风险与应对

| 风险 | 可能性 | 影响 | 应对 |
|---|---|---|---|
| 首个 1.x GA 的回归与补丁频率较高 | 高 | 高 | 固定具体版本和镜像摘要；观察补丁；72 小时压力测试加受控试点；禁止生产直接跟随 `latest` |
| 单节点扩大故障域 | 中 | 高 | 生产保留 Collector 持久队列；定期备份；演练恢复；监控磁盘、WAL 和队列 |
| OSS 缺少必需的 RBAC、SSO、审计或 Service Graph | 高 | 高 | 在 PoC 前列出强制需求；接受 Enterprise 许可或保留 Grafana Stack；不以替代功能含糊通过 |
| PromQL、LogQL、TraceQL 语义或性能不等价 | 中 | 高 | 固定查询语料双跑；逐条人工核对；将不支持项列为阻断或显式差异 |
| 仪表盘与告警迁移工具覆盖不完整 | 中 | 中 | 先盘点再迁移；人工复核；强制触发测试；保留旧系统只读窗口 |
| OpenObserve 专用 SQL 和配置形成后端锁定 | 中 | 中 | 业务侧只用 OTel；资产导出入库；维护 OTLP 回退 profile；不 fork 后端 |
| HA 后复杂度接近或超过现有方案 | 中 | 高 | 设置规模触发器；进入 HA 前重新做 ADR，不把单节点结论外推 |
| 厂商性能或成本宣传与实际数据不符 | 中 | 中 | 只采用本项目同硬件、同负载、同保留期的数据进行评分 |
| AGPL 与 Enterprise 许可不符合交付方式 | 中 | 高 | 不修改和嵌入后端源码；保留独立进程边界；商用和再分发前完成许可审查 |
| 离线包存在供应链或漏洞风险 | 中 | 高 | 固定 BOM、镜像摘要和 SBOM；离线扫描；签名和来源校验；建立补丁发布流程 |

OpenObserve OSS 仓库使用 AGPL-3.0，并提供单独的 Enterprise 许可。[OpenObserve 仓库与许可证](https://github.com/openobserve/openobserve#license)

## 10. 分阶段架构路线

| 阶段 | 架构状态 | 交付物 | 退出条件 |
|---|---|---|---|
| Phase 0：候选验证 | Grafana Stack 仍是默认；OpenObserve 并行 PoC | 测试环境、数据生成器、查询语料、结果记录、风险清单 | 三个 profile 完成测试，ADR 有足够证据 |
| Phase 1：稳定 OTel 契约 | 应用只依赖 OTel；Collector profile 标准化 | 资源约定、脱敏规则、采样策略、持久队列、后端切换配置 | 双后端切换不改业务代码，Collector 故障测试通过 |
| Phase 2：OpenObserve 成为 V1 默认 | Lite 与 Gateway 两种拓扑；Grafana Stack 为 reference profile | 固定 BOM、离线安装包、仪表盘、告警、备份恢复和升级 runbook | 阻断条件全过，总分不少于 80，ADR 批准 |
| Phase 3：生产加固 | 新项目默认 Gateway；旧项目按需迁移 | 自监控、容量模型、漏洞修复流程、恢复演练、试点复盘 | 受控试点达到项目 SLA，没有 P0/P1 缺陷 |
| Phase 4：规模化重评 | 在 OpenObserve HA 与 Grafana Stack 中重新选择 | 容量测试、HA 架构、成本模型、新 ADR | 由实际规模和治理需求决定，不预设后端 |

触发 Phase 4 的信号包括：单节点无法满足 RTO/RPO、资源连续超过 70%、查询 p95 连续超标、需要跨站点容灾、需要每种信号独立扩缩容，或 Enterprise 治理成本超过现有方案。

## 11. V1 维护范围

PoC 通过并完成 ADR 后，OpenScope V1 正式维护：

- OTel Java Agent 与 SDK 接入样例；
- OpenScope 资源和日志关联约定；
- `lite`、`gateway`、`offline`、`migration-dual-write` Collector profiles；
- OpenObserve 单节点部署；
- 一套经验证的 Metrics、Logs、Traces 仪表盘；
- 基础告警与通知模板；
- 数据保留、备份恢复、升级和回退 runbook；
- 固定版本 BOM、SBOM、摘要和离线发行包；
- OpenScope 自身的采集、队列、丢弃、查询与存储健康指标。

V1 不承诺：OpenObserve HA、同时维护两套等价后端、自动转换所有 Grafana 资产、迁移全部历史遥测数据、绕过 Enterprise 功能边界，或在业务代码中加入 OpenObserve 专用依赖。

## 12. ADR 决策记录

PoC 完成后新增 ADR，至少填写：

```text
Title: OpenScope V1 Default Observability Backend
Status: Accepted / Deferred / Rejected
Date:
Decision:
Profiles tested:
OpenObserve version:
Collector version:
Grafana Stack baseline:
Mandatory gates:
Weighted score:
Enterprise features required:
License review:
Known gaps:
Rollback path:
Review trigger:
```

若决策为 Accepted，OpenObserve 成为 V1 唯一正式维护的默认后端，Grafana Stack 转为 reference profile。若决策为 Deferred 或 Rejected，当前默认架构不变，保留 PoC 数据供后续版本复评。

## 参考资料

1. [OpenObserve v1.0.0 Release Notes](https://github.com/openobserve/openobserve/releases/tag/v1.0.0)
2. [OpenObserve Architecture and Deployment Modes](https://openobserve.ai/docs/architecture/)
3. [OpenObserve Getting Started](https://openobserve.ai/docs/getting-started/)
4. [OpenObserve OTLP Ingestion](https://openobserve.ai/docs/ingestion/logs/otlp/)
5. [OpenObserve Enterprise Features](https://openobserve.ai/docs/features/enterprise/)
6. [OpenObserve Service Graph](https://openobserve.ai/docs/user-guide/data-exploration/traces/service-graph/)
7. [Migrate from Grafana LGTM Stack to OpenObserve](https://openobserve.ai/docs/migration/migrate-from-grafana-to-openobserve/)
8. [Migrate Grafana Dashboards and Alerts](https://openobserve.ai/docs/migration/migrate-from-grafana-to-openobserve/dashboards-and-alerts/)
9. [OpenTelemetry Collector Gateway Deployment](https://opentelemetry.io/docs/collector/deploy/gateway/)
10. [OpenTelemetry Collector Resiliency](https://opentelemetry.io/docs/collector/resiliency/)
11. [Prometheus Overview](https://prometheus.io/docs/introduction/overview/)
12. [Grafana Loki Architecture](https://grafana.com/docs/loki/latest/get-started/architecture/)
13. [Grafana Tempo Architecture](https://grafana.com/docs/tempo/latest/introduction/architecture/)
14. [Grafana Tempo Service Graphs](https://grafana.com/docs/tempo/latest/metrics-from-traces/service_graphs/)
