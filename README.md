<h1 align="center">OpenScope</h1>

<p align="center"><strong>OpenTelemetry-native observability distribution</strong></p>

<p align="center">
  <a href="docs/testing/v0.1-acceptance-checklist.md"><img src="https://img.shields.io/badge/V0.1-accepted-2ea44f" alt="V0.1 accepted"></a>
  <a href="distribution/bom.yaml"><img src="https://img.shields.io/badge/topology-standalone-0969da" alt="Standalone topology"></a>
  <a href="https://opentelemetry.io/"><img src="https://img.shields.io/badge/OpenTelemetry-native-7b42bc" alt="OpenTelemetry native"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-d22128" alt="License: Apache-2.0"></a>
</p>

<p align="center">
  <a href="#核心能力">核心能力</a> ·
  <a href="#架构">架构</a> ·
  <a href="#快速开始">快速开始</a> ·
  <a href="#cli">CLI</a> ·
  <a href="#常见问题">常见问题</a> ·
  <a href="#验证">验证</a> ·
  <a href="#文档">文档</a>
</p>

OpenScope 将 [OpenTelemetry](https://opentelemetry.io/)、Collector、Prometheus、Tempo、Loki 与 Grafana 组装为一套可重复部署、可验证的可观测性发行版。应用只对接 OTel API、Java Agent 与 OTLP，不绑定后端私有协议。

V0.1 已交付单机 `standalone` 拓扑，覆盖 Metrics、Traces、Logs、基础关联 Dashboard 与最小运维 CLI。仓库尚无 Release 或安装包，当前从源码运行。

> [!IMPORTANT]
> V0.1 是单租户、单主机的首个可运行 pre-release，不宣称生产就绪、HA、跨网络安全或政务/医疗合规。以下内容均不在当前版本范围内：Central / Distributed 拓扑、Spring Boot Starter、stdout 与文件日志采集、Host Metrics、告警与 SLO、Tail Sampling、TLS/mTLS、多租户、离线发行包、备份与升级、Kubernetes。

## 核心能力

- **OTel 原生接入**：Spring Boot 应用通过固定版本 Java Agent，以 OTLP/HTTP 发送三类信号，无需引入 OpenScope SDK。
- **Collector 中心化治理**：统一 Resource 属性、批处理和已知敏感 key 删除；应用侧默认不采集与 Collector 侧删除形成两道防线。
- **一套官方后端**：Prometheus、Tempo、Loki 与 Grafana 由同一 BOM 锁定版本和镜像 digest。
- **开箱即用的关联视图**：三数据源和 OpenScope Overview Dashboard 由 Git Provisioning 管理，展示 HTTP RED（请求速率、错误率、P95 延迟）与服务列表，支持 Logs ↔ Traces 双向跳转。
- **Fail-closed 运维入口**：`start`、`stop`、`status`、`doctor`、`version` 覆盖启动前检查、组件健康、Provisioning、存储和 BOM 一致性，任一检查失败即非零退出。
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

V0.1 在一个专用 Docker Compose 网络中运行五个受管组件，镜像全部以 `tag@sha256` 锁定。Traces 经 OTLP/gRPC 写入 Tempo，Metrics 与 Logs 经 OTLP/HTTP 分别写入 Prometheus 原生 receiver 和 Loki。宿主机仅通过 loopback 暴露 Grafana（默认 `3000`）、OTLP/gRPC `4317` 和 OTLP/HTTP `4318`；Prometheus、Tempo、Loki 的管理端口不对宿主机开放。

| 组件 | V0.1 版本 | 用途 |
| --- | --- | --- |
| OpenTelemetry Collector Contrib | `0.159.0` | OTLP 接收、治理与分发 |
| Prometheus | `v3.14.0` | Metrics |
| Tempo | `3.0.3` | Traces |
| Loki | `3.7.6` | Logs |
| Grafana | `13.2.0` | 查询、Dashboard 与信号关联 |
| OpenTelemetry Java Agent | `2.31.1` | Java 零代码自动埋点 |

版本与 digest 的唯一机器权威是 [`distribution/bom.yaml`](distribution/bom.yaml)，Java Agent 的版本、下载地址与 SHA-256 见 [`agents/java/manifest.yaml`](agents/java/manifest.yaml)。

## 快速开始

### 前置条件

- Docker Engine 与 Docker Compose v2 插件（`docker compose`）。首次启动会按 digest 拉取 ghcr.io 与 Docker Hub 上的镜像，直连不可达时需先配置 registry mirror
- Bash 与 `curl`
- `distribution/standalone` 所在文件系统至少 10 GiB 可用、使用率低于 90%
- `4317`、`4318` 端口空闲；Grafana 的 `3000` 可通过 `GRAFANA_PORT` 更换
- 接入示例应用时需要 Java 21

```bash
git clone https://github.com/wuxiy/openscope.git
cd openscope
```

### 1. 配置并启动

```bash
cp distribution/standalone/.env.example distribution/standalone/.env
chmod 600 distribution/standalone/.env
```

编辑 `distribution/standalone/.env`，把 `GF_ADMIN_PASSWORD` 改为非默认强密码——`start` 会拒绝空密码和模板默认值。`chmod 600` 同样是硬性要求：`doctor` 只接受权限为 `400` 或 `600` 的 `.env`。

```bash
./cli/openscope start
./cli/openscope status
./cli/openscope doctor
```

`doctor` 末行为 `[doctor] ALL OK` 即表示就绪。随后访问 <http://127.0.0.1:3000>，以 `admin` 和 `.env` 中的密码登录，在 **OpenScope** 文件夹打开 **OpenScope Overview**。

修改了 `GRAFANA_PORT` 就用新端口访问。所有服务只监听 `127.0.0.1`；在远程主机上部署时，请自行建立安全隧道，不要把端口暴露到局域网。

### 2. 接入 Java 应用

下载 Agent 并对照 manifest 校验 SHA-256：

```bash
mkdir -p dependencies
AGENT_URL="$(awk '$1 == "artifact_url:" {print $2}' agents/java/manifest.yaml)"
AGENT_SHA256="$(awk '$1 == "sha256:" {print $2}' agents/java/manifest.yaml)"
curl -fsSL "$AGENT_URL" -o dependencies/opentelemetry-javaagent.jar
echo "$AGENT_SHA256  dependencies/opentelemetry-javaagent.jar" | shasum -a 256 -c -
```

校验通过时输出 `dependencies/opentelemetry-javaagent.jar: OK`。`dependencies/` 已被 git 忽略，也是 `tools/verify-v0.1.sh` 默认查找 Agent 的位置。

> [!NOTE]
> 下载地址是 Maven Central。无法直连时，可以从任意镜像下载同一路径下的文件，以 manifest 中的 SHA-256 校验结果为准。

用 Agent 启动应用，并带上完整的 Resource 约定：

```bash
java -javaagent:dependencies/opentelemetry-javaagent.jar \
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

| 属性 | 含义 |
| --- | --- |
| `service.name` | 服务名 |
| `service.namespace`、`service.instance.id`、`service.version` | 服务分组、实例标识与版本 |
| `site.id`、`project.id`、`deployment.environment.name` | OpenScope 约定的站点、项目与部署环境 |

OpenScope Overview Dashboard 顶部的 site / environment / project / namespace / service / instance 变量按这些属性过滤。写入 Prometheus 后，属性名中的点号会规范化为下划线（如 `site_id`）。

| 参数 | 作用 |
| --- | --- |
| `otel.exporter.otlp.endpoint`、`otel.exporter.otlp.protocol` | V0.1 默认经 OTLP/HTTP（`http/protobuf`）发往 `4318` |
| `otel.exporter.otlp.metrics.temporality.preference=cumulative` | 指标按 cumulative 语义导出 |
| `otel.instrumentation.logback-appender.enabled=true` | Logback 日志经 OTLP 导出；V0.1 不采集 stdout 或日志文件 |

> [!TIP]
> 应用导出 Traces 与 Logs 只需数秒，Metrics 则按 Agent 默认的 60 秒间隔导出；经过 Collector 的批处理后，面板上的指标要再等一会儿才出现。[`examples/springboot-simple`](examples/springboot-simple/) 是一个只靠 Agent 埋点的 Spring Boot 示例（`8090` 端口，提供 `/ok`、`/fail`、`/sensitive` 三个探针），可以用同样的参数启动它来验证链路。

### 3. 停止

```bash
./cli/openscope stop
```

`stop` 只停止容器，Prometheus、Tempo、Loki 和 Grafana 的数据卷会保留。

## 配置

运行时配置都在 `distribution/standalone/.env`：

| 变量 | 说明 | 默认值 |
| --- | --- | --- |
| `GF_ADMIN_PASSWORD` | Grafana `admin` 用户的密码；为空或等于模板中的占位值时 `start` 拒绝启动 | 模板占位值，必须修改 |
| `GF_ADMIN_USER` | CLI 与验收脚本访问 Grafana API 时使用的用户名，保持为 `admin` | `admin` |
| `GRAFANA_PORT` | Grafana 在宿主机 `127.0.0.1` 上的端口 | `3000` |
| `OPEN_SCOPE_BOM_*` | 组件 tag 与 digest；`cli/openscope` 启动时从 `distribution/bom.yaml` 注入 | 保持模板原样 |

`OPEN_SCOPE_BOM_*_DIGEST` 在模板中是空值，所以请始终通过 `./cli/openscope start` 启动，不要直接执行 `docker compose up`。

## CLI

| 命令 | 说明 |
| --- | --- |
| `./cli/openscope start` | 校验 Docker、密码、BOM、磁盘与端口后启动五组件栈 |
| `./cli/openscope stop` | 停止当前 OpenScope Compose project，保留数据卷 |
| `./cli/openscope status` | 显示 Compose 服务与容器状态 |
| `./cli/openscope doctor` | 检查组件、OTLP、数据源、Dashboard、存储、权限与运行镜像 |
| `./cli/openscope version` | 输出发行版及锁定组件版本 |

不带参数运行会打印用法并以退出码 2 结束，其余命令在任何检查失败时非零退出。`doctor` 依次检查五组内容：组件运行状态、后端就绪、OTLP 监听、Grafana 与 Provisioned 资产、权限、存储与 BOM 一致性。

## 常见问题

| 现象 | 原因与处理 |
| --- | --- |
| `ERROR: .env missing at` | 还没有创建 `distribution/standalone/.env`，按“配置并启动”的步骤复制模板 |
| `ERROR: GF_ADMIN_PASSWORD must be a non-default secret (AC-C5)` | 密码为空或仍是模板默认值，改成自定义强密码 |
| `ERROR: port` 开头，且含 `already in use by a foreign process` | 端口被其他进程占用。Grafana 改 `GRAFANA_PORT`；`4317`、`4318` 在 V0.1 中固定 |
| `ERROR: workspace disk guard` | `distribution/standalone` 所在文件系统空间不足或使用率过高 |
| `doctor` 报 `.env permissions 644 (expected 400 or 600)` | 执行 `chmod 600 distribution/standalone/.env` |

## 验证

文档、BOM、Compose 文件与示例构建可以独立验证：

```bash
./tools/verify-docs.sh
./tools/resolve-bom.sh --check
docker compose \
  --env-file distribution/standalone/.env.example \
  -f distribution/standalone/docker-compose.yml \
  config --quiet
./mvnw -q -pl examples/springboot-simple -am verify
```

这四条都不需要运行中的栈，覆盖范围有限：`verify-docs.sh` 检查必需文件、禁用的配置字面量以及计划与验收状态的一致性；`resolve-bom.sh --check` 检查 BOM 条目格式是否完整；`config --quiet` 只说明 Compose 文件可解析，因为 `.env.example` 里的 digest 为空，实际 digest 由 `cli/openscope` 启动时注入；`mvnw verify` 构建示例应用（仓库目前没有单元测试）。

<details>
<summary>运行完整的 V0.1 产品集成验证</summary>

前置条件：OpenScope 已启动，示例应用已构建，Agent 位于 `dependencies/opentelemetry-javaagent.jar`（其他路径用环境变量 `AGENT_JAR` 指定），本机有 `python3`，`8090` 端口空闲。

```bash
./cli/openscope start
./mvnw -q -pl examples/springboot-simple -am verify
./tools/verify-v0.1.sh
```

脚本用 Agent 拉起示例应用并发送真实请求，再从 Tempo、Prometheus、Loki 与 Grafana API 验证三信号、Resource 属性、错误证据、Logs ↔ Traces 关联、应用侧不采集与 Collector 侧删除，最后打印 `checks`、`passed`、`failed` 的计数和 `VERIFY-V0.1 PASSED` 或 `VERIFY-V0.1 FAILED`。运行结束后栈保持运行，示例进程会被回收（加 `--keep-running` 可保留）。

远端全流程验收脚本 `tools/verify-v0.1-remote.sh` 需通过环境变量 `REMOTE_HOST` 提供目标主机，仓库不保存任何主机地址。

</details>

## 验收状态

V0.1 standalone 于 **2026-08-29** 完成机器验收和独立人工 closure audit：

- AC-01 至 AC-16、A1 至 I8 已关闭；最终两次产品集成验证均为 `36/36`
- Linux `amd64` 已完成真实运行、持久化、五组件故障注入与共享主机隔离验证
- `arm64` 已验证镜像 manifest，尚未执行真实运行验收

完整结论见 [验收清单](docs/testing/v0.1-acceptance-checklist.md)，最终执行记录与原始证据见 [`docs/testing/2026/08-29.md`](docs/testing/2026/08-29.md)。公开仓库中的证据已经脱敏：验证主机信息与无关容器的标识被替换为占位符或化名，判定过程与结论未变，规则见该记录末尾的“证据脱敏说明”。

## 当前边界与路线

V0.1 已实现 Standalone、Java Agent、OTLP 三信号、基础 Dashboard、Logs ↔ Traces、最小 CLI、BOM digest 锁定和基础脱敏。脱敏只针对已知敏感 key（如 `Authorization`、`Cookie`、`token`、`password`、请求与响应 body）；Java Agent 默认附加的运行环境属性（如 `host.name`、`process.*`）不在删除范围内。

后续里程碑（依据 [`OpenScope-项目架构.md`](OpenScope-项目架构.md) §15）：

| 里程碑 | 主要内容 |
| --- | --- |
| V0.2 | Spring Boot Starter、MDC、Project / Site 管理模型、JVM / HTTP RED / Database Dashboard、扩展 Logs ↔ Trace、Metrics ↔ Trace |
| V0.3 | Alert、采样、可配置高级脱敏、Retention、Persistent Queue、离线发行、Upgrade / Backup / Restore 与深度 Doctor |
| V1.0 | Java 稳定版，Standalone / Central / Distributed 稳定，最小 SLO，完整发行版与文档体系 |
| V2 | Node.js / Go / Python，Kubernetes / Helm，Mimir Scale-out，Profiling、eBPF 等生态集成 |

另有一项尚未生效的提案：评估以 [OpenObserve](docs/analysis/2026-09-16-0917-openobserve-backend-evaluation.md) 作为 V1 的默认后端。它处于 PoC 计划草案阶段；在 ADR 被接受并同步架构文档之前，不改变当前支持范围、BOM 或发行物。

路线以 [`OpenScope-项目架构.md`](OpenScope-项目架构.md) 为长期产品权威；V0.1 的精确范围与非范围以 [standalone requirement](docs/requirements/2026-08-27-1937-v0.1-standalone-distribution.md) 为准。

## 仓库结构

```text
cli/openscope               start / stop / status / doctor / version
distribution/bom.yaml       组件版本与镜像 digest 的唯一机器权威
distribution/standalone/    Docker Compose、组件配置与环境模板
grafana/                    数据源、Dashboard Provisioning 与 Dashboard JSON
agents/java/manifest.yaml   Java Agent 版本、下载地址与 SHA-256
examples/springboot-simple  Java Agent 接入与验收样例
tools/                      BOM、文档、本地与远端验收脚本
docs/                       架构、需求、计划、测试证据与工程记忆
AGENTS.md                   AI agent 的入口规则与按需加载路由
missions/                   AGE 工作流引擎的任务配置（引擎经外部 MISSION_DRIVER_HOME shim 调用）
pom.xml、mvnw               示例应用的 Maven 构建
```

## 文档

- [项目架构](OpenScope-项目架构.md)：产品定位、架构原则、部署拓扑与演进路线
- [技术架构](OpenScope-技术架构.md)：技术选型、Collector 管线、安全、BOM 与测试策略
- [V0.1 standalone 技术合同](docs/architecture/v0.1-standalone-contract.md)：当前实现边界和运行约束
- [文档索引](docs/index.md)：工程文档与 AGE 工作流入口
- [AGENTS.md](AGENTS.md)：AI agent 协作开发时的入口规则

## 许可证

[Apache-2.0](LICENSE)
