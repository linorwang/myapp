# MyApp Helm Chart

一键部署应用到 Kubernetes。

## 快速开始

### 方式一：使用 envsubst（推荐）

更优雅的方式，使用 envsubst 替换环境变量：

```bash
# 必填变量（自己改）
export Replicas=1
export PublicVersion=v1
export IMAGE_URL=myapp:v1
export PORT=8080
export MaxCpu=2000m
export MaxMen=2Gi
export MinCpu=100m
export MinMen=256Mi

# 可选变量（有默认值，不改也行）
export HPA_ENABLED=false          # 是否启用自动扩缩容
export HPA_MIN_REPLICAS=1         # 最小副本数
export HPA_MAX_REPLICAS=3         # 最大副本数
export HPA_TARGET_CPU=80          # CPU使用率阈值(%)
export HPA_TARGET_MEM=80          # 内存使用率阈值(%)
export NODEPORT_ENABLED=false     # 是否启用NodePort
export NODEPORT_PORT=30080        # NodePort端口
export POD_ANTI_AFFINITY_ENABLED=true  # 是否启用Pod分散部署
export PORT_COUNT=1               # 端口数量
export HTTPROUTE_ENABLED=false    # 是否启用HTTPRoute
export HTTPROUTE_GATEWAY_NAME="ingress-gateway"  # Gateway名称
export HTTPROUTE_GATEWAY_NAMESPACE="istio-ingress"  # Gateway命名空间
export HTTPROUTE_PATH="/"         # 路径匹配
export HTTPROUTE_PATH_TYPE="Prefix" # 路径类型(Prefix/Exact/PathPrefix)

# 使用 envsubst 生成 values 文件并部署
envsubst < values.template.yaml > values-generated.yaml
helm upgrade --install myapp . -f values-generated.yaml -n test --create-namespace

# 可选：清理临时文件
# rm -f values-generated.yaml
```

### 方式二：使用 sed 替换（旧方式）

```bash
# 设置变量（同上）
export Replicas=1
export PublicVersion=v1
export IMAGE_URL=myapp:v1
# ... 其他变量

# 执行替换（注意：使用 | 作为分隔符避免与URL中的 / 冲突）
sed -i \
  -e "s|{{Replicas}}|${Replicas}|g" \
  -e "s|{{PublicVersion}}|${PublicVersion}|g" \
  -e "s|{{IMAGE_URL}}|${IMAGE_URL}|g" \
  -e "s|{{PORT}}|${PORT}|g" \
  -e "s|{{PORT_COUNT}}|${PORT_COUNT}|g" \
  -e "s|{{MaxCpu}}|${MaxCpu}|g" \
  -e "s|{{MaxMen}}|${MaxMen}|g" \
  -e "s|{{MinCpu}}|${MinCpu}|g" \
  -e "s|{{MinMen}}|${MinMen}|g" \
  -e "s|{{HPA_ENABLED}}|${HPA_ENABLED}|g" \
  -e "s|{{HPA_MIN_REPLICAS}}|${HPA_MIN_REPLICAS}|g" \
  -e "s|{{HPA_MAX_REPLICAS}}|${HPA_MAX_REPLICAS}|g" \
  -e "s|{{HPA_TARGET_CPU}}|${HPA_TARGET_CPU}|g" \
  -e "s|{{HPA_TARGET_MEM}}|${HPA_TARGET_MEM}|g" \
  -e "s|{{NODEPORT_ENABLED}}|${NODEPORT_ENABLED}|g" \
  -e "s|{{NODEPORT_PORT}}|${NODEPORT_PORT}|g" \
  -e "s|{{POD_ANTI_AFFINITY_ENABLED}}|${POD_ANTI_AFFINITY_ENABLED}|g" \
  -e "s|{{HTTPROUTE_ENABLED}}|${HTTPROUTE_ENABLED}|g" \
  -e "s|{{HTTPROUTE_GATEWAY_NAME}}|${HTTPROUTE_GATEWAY_NAME}|g" \
  -e "s|{{HTTPROUTE_GATEWAY_NAMESPACE}}|${HTTPROUTE_GATEWAY_NAMESPACE}|g" \
  -e "s|{{HTTPROUTE_PATH}}|${HTTPROUTE_PATH}|g" \
  -e "s|{{HTTPROUTE_PATH_TYPE}}|${HTTPROUTE_PATH_TYPE}|g" \
  values.yaml

# 部署
helm upgrade --install myapp . -n test --create-namespace
```

## 常用配置

| 配置项 | 说明 | 默认值 |
|--------|------|--------|
| Replicas | Pod 数量 | 1 |
| IMAGE_URL | 镜像地址 | - |
| PORT | 服务端口 | 8080 |
| PORT_COUNT | 端口数量 | 1 |
| HPA_ENABLED | 启用自动扩缩容 | false |
| NODEPORT_ENABLED | 启用 NodePort | false |

## HTTPRoute 使用说明

### 前置条件

使用HTTPRoute前，确保集群中已安装Gateway API CRDs：

```bash
kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.0.0/standard-install.yaml
```

### 基本配置

在`values.yaml`中启用HTTPRoute并配置基础参数（默认使用Istio的ingress-gateway）：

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
```

### 多路径路由

配置多个路由规则：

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
    - path: /health
      pathType: Exact
      port: 8080
```

### 使用过滤器

添加请求头修改等过滤器：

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
      filters:
        - type: RequestHeaderModifier
          requestHeaderModifier:
            add:
            - name: X-Forwarded-For
              value: "true"
```

### 添加注解和标签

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
  annotations:
    cert-manager.io/cluster-issuer: letsencrypt-prod
  labels:
    environment: production
    tier: frontend
```

### 验证HTTPRoute

部署后验证HTTPRoute资源：

```bash
# 查看HTTPRoute状态
kubectl get httproute -n <namespace>

# 查看详细信息
kubectl describe httproute <release-name> -n <namespace>
```

## 端口命名规则

当配置多个端口时（PORT_COUNT > 1），端口命名规则如下：

- 第1个端口：`http`
- 第2个端口：`http-1`
- 第3个端口：`http-2`
- 以此类推...

## 常用命令

```bash
# 查看状态
helm status myapp -n test
kubectl get pods -n test

# 卸载
helm uninstall myapp -n test
```

## 常见问题

**Q: 报错 `invalid map key`？**
A: values.yaml 的占位符没替换完，检查所有 {{xxx}} 都替换了。

**Q: 报错 `unknown option to s` ？**
A: sed 命令使用了错误的分隔符，请使用 `|` 而不是 `/` 作为分隔符，避免与镜像 URL 中的 `/` 冲突。

**Q: 报错 `incompatible types for comparison`？**
A: Helm 模板中布尔值比较错误，已修复，请使用最新版本的 chart。

**Q: Pod 一直 Pending？**
A: 如果用了强制反亲和性，确保 Pod 数量 ≤ 节点数。

## 更新日志

### v1.0.1
- 修复 Helm 模板布尔值比较错误
- 更新多端口命名规则：`port-1` → `http-1`
- 修复 sed 命令分隔符问题
