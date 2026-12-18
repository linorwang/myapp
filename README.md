# MyApp Helm Chart

一键把应用部署到 Kubernetes。兼容 Helm 3 / Helm 4，内置默认值合法，开箱即用，无需任何预处理。

## 这个 Chart 会创建什么

| 资源 | 何时创建 |
|---|---|
| Deployment + 集群内 Service（ClusterIP） | 总是创建 |
| 对外 NodePort Service（名为 `<release>-ext`） | `service.nodeport.enabled=true` |
| ServiceAccount | `serviceAccount.create=true`（默认开启） |
| HPA 自动扩缩容 | `autoscaling.enabled=true` |
| PDB 中断预算 | `pdb.enabled=true`；`pdb.enabled` 留空时随 HPA 一起生成（兼容旧行为） |
| HTTPRoute（Gateway API 路由） | `httpRoute.enabled=true` |

## 三步部署

```bash
# 1. 校验（自动套用 values.schema.json 检查参数）
helm lint .

# 2. 复制示例配置，改成你的应用（镜像、副本、端口、资源等）
cp values-example.yaml my-values.yaml

# 3. 部署（安装和升级是同一条命令，可重复执行）
helm upgrade --install myapp . -f my-values.yaml -n test --create-namespace
```

不想写配置文件也可以直接用内置默认值部署：

```bash
helm upgrade --install myapp . -n test --create-namespace
```

## 怎么改参数

三种方式，优先级从低到高：

| 方式 | 适用场景 | 示例 |
|---|---|---|
| 覆盖文件 `-f`（推荐） | 多环境、长期维护 | `helm upgrade ... -f my-values.yaml` |
| `--set` | 临时改一两个值 | `--set image.imageUrl=reg/app:v2 --set replicaCount=3` |
| envsubst 模板 | CI 流水线用环境变量注入 | 见文末[附录](#附录ci-中用环境变量生成配置envsubst) |

> **不要直接改 `values.yaml`**，它是内置默认值。在自己的覆盖文件里只写要改的字段即可。
> 部署前预览渲染结果：`helm template myapp . -f my-values.yaml`

## 常用参数速查

完整定义见 [values.yaml](values.yaml)，取值约束见 [values.schema.json](values.schema.json)。

### 第一档：几乎每次都要改

| 参数 | 作用 | 默认值 | 约束 |
|---|---|---|---|
| `image.imageUrl` | 镜像地址 | `myapp:v1` | 必填非空 |
| `imagePullSecrets[0].name` | 镜像仓库拉取密钥 | `vma-harbor` | 换私有仓库时必改 |
| `image.pullPolicy` | 拉取策略 | `IfNotPresent` | `Always` / `IfNotPresent` / `Never` |
| `replicaCount` | Pod 副本数 | `1` | ≥ 0；开 HPA 后失效 |
| `service.port` | 服务主端口 | `8080` | 1–65535 |
| `service.portCount` | 端口数量 | `1` | ≥ 1，多端口自动 `port+1`、`port+2`… |
| `resources.limits` | 资源上限 | CPU `2000m` / 内存 `2Gi` | 支持 `500m`、`2Gi` 等写法 |
| `resources.requests` | 资源保底 | CPU `100m` / 内存 `256Mi` | 同上 |

### 第二档：常用功能开关

| 参数 | 作用 | 默认值 |
|---|---|---|
| `autoscaling.enabled` | 开启 HPA（`pdb.enabled` 留空时同时生成 PDB） | `false` |
| `autoscaling.minReplicas` / `maxReplicas` | 副本数下限 / 上限 | `1` / `3` |
| `autoscaling.targetCPUUtilizationPercentage` | CPU 阈值 %，设 `null` 关闭该指标 | `80`（1–100） |
| `autoscaling.targetMemoryUtilizationPercentage` | 内存阈值 % | `80`（1–100） |
| `pdb.enabled` | 独立控制 PDB 生成 | `null`（留空=随 HPA 生成；`true` 总是生成；`false` 不生成） |
| `pdb.minAvailable` | 驱逐时最少可用副本 | `null`（自动回退，见下） |
| `service.nodeport.enabled` | 额外创建 NodePort Service | `false` |
| `service.nodeport.nodePort` | NodePort 端口（**字符串**） | `""`（留空自动分配；手填需在 30000–32767） |
| `httpRoute.enabled` | 创建 HTTPRoute | `false` |
| `httpRoute.gatewayName` / `gatewayNamespace` | 挂载的 Gateway | `ingress-gateway` / `istio-ingress` |
| `httpRoute.hostnames` | 域名列表 | `[]` |
| `httpRoute.rules` | 路由规则（path / pathType / port / filters） | 1 条 `/` Prefix → 8080 |
| `podAntiAffinity.enabled` | Pod 分散到不同节点 | `true` |
| `podAntiAffinity.type` | `preferred`（优选）/ `required`（强制） | `preferred` |
| `podAntiAffinity.weight` | 优选权重（仅 preferred 生效） | `100`（1–100） |

### 第三档：高级参数（保持默认即可）

| 参数 | 作用 | 默认值 |
|---|---|---|
| `publicVersionOverride` | 覆盖 `app.kubernetes.io/version` 标签 | 空，回退到 Chart 的 `appVersion` |
| `nameOverride` / `fullnameOverride` | 自定义资源名称 | 空 |
| `serviceAccount.create` / `automount` / `name` / `annotations` | ServiceAccount 行为 | `true` / `true` / 空 / `{}` |
| `podAnnotations` / `podLabels` | Pod 注解 / 标签 | `{}` |
| `podSecurityContext` / `securityContext` | Pod / 容器安全上下文 | 设置本地端口范围、禁止提权 |
| `terminationGracePeriodSeconds` | 优雅终止秒数，设 0 不渲染该字段 | `10` |
| `strategy` | 滚动更新策略 | maxSurge 25%、maxUnavailable 0 |
| `startupProbe` / `livenessProbe` / `readinessProbe` | 三类探针 | 均为 tcpSocket:8080；端口等于 `service.port` 时自动改用命名端口 `http`，另支持 httpGet / exec / grpc |
| `volumes` / `volumeMounts` | 存储卷与挂载 | 默认挂载 `/etc/localtime` |
| `nodeSelector` / `tolerations` / `affinity` | 节点调度 | `{}` / `[]` / `{}` |

## 必知的机制与注意点

1. **开 HPA 后 `replicaCount` 失效（K8s 机制，无法避免）。** 此时 Deployment 不渲染 `replicas`，副本数交给 HPA，下限是 `autoscaling.minReplicas`。PDB 已与 HPA 解耦：默认仍随 HPA 生成且 `minAvailable=minReplicas`，也可用 `pdb.enabled` / `pdb.minAvailable` 独立控制。
2. **NodePort 是“额外”的 Service。** 开启后新建 `<release>-ext`，原 ClusterIP Service 不变；多端口时 NodePort 按 `30080、30081…` 自动递增；`nodePort` 留空则交给 K8s 自动分配。
3. **探针端口已与 `service.port` 自动联动。** 探针端口等于主端口时，渲染会自动改写为命名端口 `http`，改 `service.port` 无需再手动改探针；探测其他端口时写数字即可（不会被改写）。
4. **`affinity` 和 `podAntiAffinity` 互斥。** 填了自定义 `affinity`，自动反亲和性就整块跳过，二者不会合并。
5. **两个易忽略的细节：** `service.nodeport.nodePort` 是字符串，`enabled=false` 时留空即可，仅开启时手填值才需在 30000–32767 内。发布历史上限不支持在 values 里配置，用命令行 `--history-max` 控制（Chart 模板触达不到 Helm 的 release 存储层）。

## 拿来就用的配置片段

```yaml
# ① 换镜像 + 3 副本
image:
  imageUrl: myregistry.com/myapp:v2.0.0
  pullPolicy: Always
replicaCount: 3

# ② 自动扩缩容（此时 replicaCount 失效）
autoscaling:
  enabled: true
  minReplicas: 2
  maxReplicas: 10
  targetCPUUtilizationPercentage: 70

# ③ 对外暴露 NodePort（nodePort 留空 "" 则由 K8s 自动分配）
service:
  nodeport:
    enabled: true
    nodePort: "30080"

# ③-b 不开 HPA 也想要 PDB
pdb:
  enabled: true
  minAvailable: 1

# ④ 接入 Gateway 路由
httpRoute:
  enabled: true
  hostnames:
    - myapp.example.com
```

## 打包推送到 OCI 并远程部署

除了直接用本地目录部署，还可以把 Chart 打包成 tgz 推送到 OCI 仓库（Harbor、ACR、ECR 等均支持），
部署机无需 Chart 源码，直接拉取远程 OCI 地址安装。下面以 `registry.example.com/charts` 为例，
完整走一遍「登录 → 打包 → 推送 → 远程部署」。

### 1. 登录 OCI 仓库

```bash
helm registry login registry.example.com -u <用户名> -p <密码>
# 凭据保存在 helm registry config 中，后续 push/pull 无需重复登录
```

### 2. 本地打包

版本号取自 [Chart.yaml](Chart.yaml) 的 `version`（当前为 `1.2.0`），产物名为 `myapp-1.2.0.tgz`：

```bash
helm lint .
helm package . -d .dist
# 产物：.dist/myapp-1.2.0.tgz
```

### 3. 推送到 OCI 仓库

```bash
helm push .dist/myapp-1.2.0.tgz oci://registry.example.com/charts
```

推送后 Chart 的完整引用地址为 `oci://registry.example.com/charts/myapp:1.2.0`
（仓库前缀里**不写** chart 名，名称取自 Chart.yaml，tag 即版本号）。

### 4. 从远程 OCI 直接部署

部署机上不需要 Chart 源码，`-f` 覆盖文件、`--set` 用法与本地部署完全一致：

```bash
helm upgrade --install myapp oci://registry.example.com/charts/myapp \
  --version 1.2.0 \
  -f my-values.yaml \
  -n test --create-namespace
```

### 5. 验证与拉取

```bash
# 查看远程 Chart 的 values 和元信息，无需下载
helm show all oci://registry.example.com/charts/myapp --version 1.2.0

# 离线拉取 tgz 到本地
helm pull oci://registry.example.com/charts/myapp --version 1.2.0
```

### 注意事项

- **版本不可变**：OCI 以 version 作为 tag，重复 push 同一版本会被仓库拒绝；发新版先改 `Chart.yaml` 的 `version` 再打包推送。
- **自建 HTTP / 自签证书仓库**：push、pull、install 时加 `--plain-http`（明文 HTTP）或 `--insecure-skip-tls-verify`（跳过证书校验）。
- **覆盖值不进包**：`my-values.yaml` 是部署时通过 `-f` 传入的，不会被打进 tgz；同一 Chart 版本可配合不同 values 部署到多个环境。
- **登出**：`helm registry logout registry.example.com`。

## HTTPRoute 路由

**前置条件：** 集群需先安装 Gateway API CRD：

```bash
kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.0.0/standard-install.yaml
```

基础配置（默认对接 Istio 的 ingress-gateway）：

```yaml
httpRoute:
  enabled: true
  gatewayName: ingress-gateway
  gatewayNamespace: istio-ingress
  hostnames:
    - myapp.example.com
  rules:
    - path: /
      pathType: Prefix   # Prefix / Exact / PathPrefix
      port: 8080
```

多路径、过滤器、注解等进阶写法：

```yaml
httpRoute:
  enabled: true
  gatewayName: ingress-gateway
  gatewayNamespace: istio-ingress
  hostnames:
    - myapp.example.com
  rules:
    - path: /
      pathType: Prefix
      port: 8080
    - path: /api
      pathType: Prefix
      port: 8081
      filters:                              # 可选：请求头修改等过滤器
        - type: RequestHeaderModifier
          requestHeaderModifier:
            add:
            - name: X-Forwarded-For
              value: "true"
  annotations:                              # 可选：资源注解
    cert-manager.io/cluster-issuer: letsencrypt-prod
  labels:                                   # 可选：资源标签
    environment: production
```

部署后验证：

```bash
kubectl get httproute -n test
kubectl describe httproute myapp -n test
```

## 多端口命名规则

`portCount > 1` 时，端口号自动递增，名称固定为：第 1 个 `http`，第 2 个 `http-1`，第 3 个 `http-2`，以此类推。
例如 `portCount=3、port=8080` → 端口 `8080/8081/8082`，名称 `http / http-1 / http-2`。

## 常用命令

```bash
helm lint .                              # 校验参数
helm template myapp . -f my-values.yaml  # 预览渲染结果
helm status myapp -n test                # 查看发布状态
helm test myapp -n test                  # 运行连接测试
kubectl get pods,svc,hpa,pdb -n test     # 查看工作负载
helm uninstall myapp -n test             # 卸载
```

## 常见问题

**Q：报错 `values don't meet the specifications of the schema(s)`？**
A：参数不符合 [values.schema.json](values.schema.json) 约束，按报错里的字段路径改取值范围或类型即可。常见约束：端口 1–65535、NodePort 仅在 `nodeport.enabled=true` 时要求 30000–32767（关闭时留空即可）、`pullPolicy` 和 `pathType` 只能取枚举值。

**Q：Pod 一直 Pending？**
A：若用了强制反亲和（`podAntiAffinity.type=required`），Pod 数量不能超过节点数。

**Q：还需要用 sed 预处理 values.yaml 吗？**
A：不需要。values.yaml 已是合法默认值，可直接部署；仅 CI 需要环境变量注入时，才用 values.template.yaml 生成 `-f` 覆盖文件。

## 附录：CI 中用环境变量生成配置（envsubst）

流水线里可用 [values.template.yaml](values.template.yaml) 配合环境变量生成**覆盖文件**（通过 `-f` 传入，不替换 values.yaml）：

```bash
# 必填变量
export Replicas=1 PublicVersion=v1 IMAGE_URL=myapp:v1 PORT=8080
export MaxCpu=2000m MaxMen=2Gi MinCpu=100m MinMen=256Mi

# 可选变量（括号内为默认值）
export HPA_ENABLED=false HPA_MIN_REPLICAS=1 HPA_MAX_REPLICAS=3 HPA_TARGET_CPU=80 HPA_TARGET_MEM=80
export NODEPORT_ENABLED=false NODEPORT_PORT= PORT_COUNT=1
# NODEPORT_PORT 留空=K8s 自动分配；PDB 变量不设置时沿用随 HPA 生成的旧行为
export PDB_ENABLED= PDB_MIN_AVAILABLE=
export POD_ANTI_AFFINITY_ENABLED=true
export HTTPROUTE_ENABLED=false HTTPROUTE_GATEWAY_NAME="ingress-gateway" \
       HTTPROUTE_GATEWAY_NAMESPACE="istio-ingress" HTTPROUTE_PATH="/" HTTPROUTE_PATH_TYPE="Prefix"

# 生成覆盖文件并部署
envsubst < values.template.yaml > values-generated.yaml
helm upgrade --install myapp . -f values-generated.yaml -n test --create-namespace
```

## 更新日志

### v1.2.0
- 探针端口与 `service.port` 自动联动：探针端口等于主端口时渲染为命名端口 `http`，改端口无需再手动同步三个探针
- PDB 与 HPA 解耦：新增独立 `pdb.enabled` / `pdb.minAvailable`（支持整数与百分比），不配置时完全沿用旧行为
- `service.nodeport.nodePort` 放宽：`enabled=false` 时允许留空；开启时留空则由 K8s 自动分配 NodePort
- envsubst 新增 `PDB_ENABLED` / `PDB_MIN_AVAILABLE` 变量，`NODEPORT_PORT` 改为可选

### v1.1.0
- 对齐 Helm 4（兼容 Helm 3）：values.yaml 改为合法原生默认值，开箱即可 `helm lint/install`，不再依赖 sed 占位符替换
- 新增 values.schema.json，对关键参数做类型 / 范围 / 枚举校验
- 修复多端口命名不一致（`port-N` → `http-N`），Deployment / Service / serviceext 三处统一
- envsubst 流程改为生成 `-f` 覆盖文件，不再改写内置 values.yaml

### v1.0.1
- 修复 Helm 模板布尔值比较错误
- 更新多端口命名规则：`port-1` → `http-1`
- 修复 sed 命令分隔符问题
