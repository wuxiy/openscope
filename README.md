<h1 align="center">OpenScope</h1>

<p align="center"><strong>OpenTelemetry-native observability distribution</strong></p>

<p align="center">
  <a href="docs/testing/v0.1-acceptance-checklist.md"><img src="https://img.shields.io/badge/V0.1-accepted-2ea44f" alt="V0.1 accepted"></a>
  <a href="distribution/bom.yaml"><img src="https://img.shields.io/badge/topology-standalone-0969da" alt="Standalone topology"></a>
  <a href="https://opentelemetry.io/"><img src="https://img.shields.io/badge/OpenTelemetry-native-7b42bc" alt="OpenTelemetry native"></a>
</p>

<p align="center">
  <a href="#核心能力">核心能力</a> ·
  <a href="#架构">架构</a> ·
  <a href="#快速开始">快速开始</a> ·
  <a href="#验证">验证</a> ·
  <a href="#文档">文档</a>
</p>

OpenScope 将 [OpenTelemetry](https://opentelemetry.io/)、Collector、Prometheus、Tempo、Loki 与 Grafana 组装为一套可重复部署、可验证的可观测性发行版。应用只对接 OTel API、Java Agent 与 OTLP，不绑定后端私有协议。

V0.1 已交付单机 `standalone` 拓扑，覆盖 Metrics、Traces、Logs、基础关联 Dashboard 与最小运维 CLI。

> [!IMPORTANT]
> V0.1 是单租户、单主机的首个可运行 pre-release，不宣称生产就绪、HA、跨网络安全或政务/医疗合规。Central、Distributed、离线发行包、TLS/mTLS、多租户、备份升级与 Tail Sampling 不在当前版本范围内。

## 核心能力

- **OTel 原生接入**：Spring Boot 应用通过固定版本 Java Agent，以 OTLP/HTTP 发送三类信号，无需引入 OpenScope SDK。
- **Collector 中心化治理**：统一 Resource 属性、批处理和已知敏感字段删除；应用侧不采集与 Collector 侧删除形成两道防线。
- **一套官方后端**：Prometheus、Tempo、Loki 与 Grafana 由同一 BOM 锁定版本和镜像 digest。
- **开箱即用的关联视图**：三数据源和 OpenScope Overview Dashboard 由 Git Provisioning 管理，支持 Logs ↔ Traces 基础跳转。
- **Fail-closed 运维入口**：`start`、`stop`、`status`、`doctor`、`version` 覆盖启动前检查、组件健康、Provisioning、存储和 BOM 一致性。
- **可执行验收**：验证脚本查询真实后端数据，不以容器运行状态替代三信号、关联和脱敏证明。

## 架构

```mermaid
flowchart LR
    A[Application<br/>OTel Java Agent] -->|OTLP/HTTP| C[OpenTelemetry Collector]
    C -->|Metrics| P[Prometheus]
    C -->|Traces| T[Tempo]
    C -->|Logs| L[Loki]
    P --> G[Grafana]
    T --> G
    L --> G
```

V0.1 在一个专用 Docker Compose 网络中运行五个受管组件。宿主机仅通过 loopback 暴露 Grafana `3000`、OTLP/gRPC `4317` 和 OTLP/HTTP `4318`；Prometheus、Tempo、Loki 的管理端口不对宿主机开放。

| 组件 | V0.1 版本 | 用途 |
| --- | --- | --- |
| OpenTelemetry Collector Contrib | `0.159.0` | OTLP 接收、治理与分发 |
| Prometheus | `v3.14.0` | Metrics |
| Tempo | `3.0.3` | Traces |
| Loki | `3.7.6` | Logs |
| Grafana | `13.2.0` | 查询、Dashboard 与信号关联 |
| OpenTelemetry Java Agent | `2.31.1` | Java 零代码自动埋点 |

版本与 digest 的唯一机器权威是 [`distribution/bom.yaml`](distribution/bom.yaml)，Java Agent 校验值见 [`agents/java/manifest.yaml`](agents/java/manifest.yaml)。

## 快速开始

### 前置条件

- Docker Engine 与 Docker Compose v2
- Bash、`curl` 和至少 10 GiB 可用磁盘空间
- `3000`、`4317`、`4318` 端口可用；Grafana 端口可在 `.env` 中调整
- 接入示例应用时需要 Java 21 与清单中锁定的 OpenTelemetry Java Agent

### 1. 配置并启动

```bash
cp distribution/standalone/.env.example distribution/standalone/.env
chmod 600 distribution/standalone/.env
```

编辑 `distribution/standalone/.env`，将 `GF_ADMIN_PASSWORD` 改为非默认强密码；按需修改 `GRAFANA_PORT`。

```bash
./cli/openscope start
./cli/openscope status
./cli/openscope doctor
```

Doctor 输出 `ALL OK` 后，访问 <http://127.0.0.1:3000> 并打开 **OpenScope Overview**。

> [!NOTE]
> 如果修改了 `GRAFANA_PORT`，请使用对应端口访问 Grafana。所有服务默认仅监听 `127.0.0.1`；远程主机需由运维者自行建立安全隧道。

### 2. 接入 Java 应用

下载并校验 [`agents/java/manifest.yaml`](agents/java/manifest.yaml) 中锁定的 Java Agent，然后使用完整 Resource 约定启动应用：

```bash
java -javaagent:/path/to/opentelemetry-javaagent.jar \
  -Dotel.service.name=my-service \
  -Dotel.resource.attributes=site.id=my-site,project.id=my-project,deployment.environment.name=dev,service.namespace=my-team,service.instance.id=my-service-01,service.version=0.1.0 \
  -Dotel.exporter.otlp.endpoint=http://127.0.0.1:4318 \
  -Dotel.exporter.otlp.protocol=http/protobuf \
  -Dotel.traces.exporter=otlp \
  -Dotel.metrics.exporter=otlp \
  -Dotel.logs.exporter=otlp \
  -Dotel.exporter.otlp.metrics.temporality.preference=cumulative \
  -Dotel.instrumentation.logback-appender.enabled=true \
  -jar app.jar
```

> [!TIP]
> 仓库内的 [`examples/springboot-simple`](examples/springboot-simple/) 提供了成功请求、失败请求与敏感字段探针，可用于验证完整信号链路。

### 3. 停止

```bash
./cli/openscope stop
```

`stop` 会保留 Prometheus、Tempo、Loki 和 Grafana 的数据卷。

## CLI

| 命令 | 说明 |
| --- | --- |
| `./cli/openscope start` | 校验环境、密码、端口、磁盘与 BOM 后启动五组件栈 |
| `./cli/openscope stop` | 停止当前 OpenScope Compose project，保留数据卷 |
| `./cli/openscope status` | 显示 Compose 服务与容器状态 |
| `./cli/openscope doctor` | 检查组件、OTLP、数据源、Dashboard、存储、权限与运行镜像 |
| `./cli/openscope version` | 输出发行版及锁定组件版本 |

## 验证

文档、BOM、Compose 与示例构建可独立验证：

```bash
./tools/verify-docs.sh
./tools/resolve-bom.sh --check
docker compose \
  --env-file distribution/standalone/.env.example \
  -f distribution/standalone/docker-compose.yml \
  config --quiet
./mvnw -q -pl examples/springboot-simple -am verify
```

<details>
<summary>运行完整 V0.1 产品集成验证</summary>

先启动 OpenScope 并构建示例应用，再将已校验的 Agent 路径传给验证脚本：

```bash
./cli/openscope start
./mvnw -q -pl examples/springboot-simple -am verify
AGENT_JAR=/path/to/opentelemetry-javaagent.jar ./tools/verify-v0.1.sh
```

该脚本会生成真实请求，并从 Tempo、Prometheus、Loki 与 Grafana API 验证三信号、Resource 属性、错误证据、Logs ↔ Traces 关联和敏感字段删除。

</details>

## 验收状态

V0.1 standalone 于 **2026-08-29** 完成机器验收和独立人工 closure audit：

- AC-01 至 AC-16、A1 至 I8 已关闭；最终两次产品集成验证均为 `36/36`
- Linux `amd64` 已完成真实运行、持久化、五组件故障注入与共享主机隔离验证
- `arm64` 已验证镜像 manifest，尚未执行真实运行验收

完整结论见 [验收清单](docs/testing/v0.1-acceptance-checklist.md)，最终执行记录与原始证据见 [`docs/testing/2026/08-29.md`](docs/testing/2026/08-29.md)。

## 当前边界与路线

| 状态 | 范围 |
| --- | --- |
| 已实现 | Standalone、Java Agent、OTLP 三信号、基础 Dashboard、Logs ↔ Traces、最小 CLI、BOM digest 锁定、基础脱敏 |
| 后续里程碑 | Spring Boot Starter、Central / Distributed、Alert / SLO、Tail Sampling、Persistent Queue、离线发行包、Backup / Restore / Upgrade、Kubernetes |

路线以 [`OpenScope-项目架构.md`](OpenScope-项目架构.md) 为长期产品权威；V0.1 的精确范围与非范围以 [standalone requirement](docs/requirements/2026-08-27-1937-v0.1-standalone-distribution.md) 为准。

## 仓库结构

```text
distribution/standalone/   Docker Compose、组件配置与环境模板
distribution/bom.yaml      组件版本与镜像 digest 的唯一机器权威
cli/openscope              start / stop / status / doctor / version
examples/springboot-simple Java Agent 接入与验收样例
grafana/                    数据源、Dashboard Provisioning 与 Dashboard JSON
agents/java/manifest.yaml  Java Agent 版本、下载地址与 SHA-256
tools/                     BOM、文档、本地与远程验收工具
docs/                      架构、需求、计划、测试证据与工程记忆
```

## 文档

- [项目架构](OpenScope-项目架构.md)：产品定位、架构原则、部署拓扑与演进路线
- [技术架构](OpenScope-技术架构.md)：技术选型、Collector 管线、安全、BOM 与测试策略
- [V0.1 standalone 技术合同](docs/architecture/v0.1-standalone-contract.md)：当前实现边界和运行约束
- [文档索引](docs/index.md)：工程文档与 AGE 工作流入口
