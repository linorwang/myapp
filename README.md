# MyApp Helm Chart

一键部署应用到 Kubernetes。

## 快速开始

### 1. 替换配置

先设置变量，再用 sed 替换：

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

# 执行替换
sed -i \
  -e "s/{{Replicas}}/${Replicas}/g" \
  -e "s/{{PublicVersion}}/${PublicVersion}/g" \
  -e "s/{{IMAGE_URL}}/${IMAGE_URL}/g" \
  -e "s/{{PORT}}/${PORT}/g" \
  -e "s/{{PORT_COUNT}}/${PORT_COUNT}/g" \
  -e "s/{{MaxCpu}}/${MaxCpu}/g" \
  -e "s/{{MaxMen}}/${MaxMen}/g" \
  -e "s/{{MinCpu}}/${MinCpu}/g" \
  -e "s/{{MinMen}}/${MinMen}/g" \
  -e "s/{{HPA_ENABLED}}/${HPA_ENABLED}/g" \
  -e "s/{{HPA_MIN_REPLICAS}}/${HPA_MIN_REPLICAS}/g" \
  -e "s/{{HPA_MAX_REPLICAS}}/${HPA_MAX_REPLICAS}/g" \
  -e "s/{{HPA_TARGET_CPU}}/${HPA_TARGET_CPU}/g" \
  -e "s/{{HPA_TARGET_MEM}}/${HPA_TARGET_MEM}/g" \
  -e "s/{{NODEPORT_ENABLED}}/${NODEPORT_ENABLED}/g" \
  -e "s/{{NODEPORT_PORT}}/${NODEPORT_PORT}/g" \
  -e "s/{{POD_ANTI_AFFINITY_ENABLED}}/${POD_ANTI_AFFINITY_ENABLED}/g" \
  values.yaml
```

**重要：所有占位符必须替换，否则报错！**

### 2. 部署

```bash
# 安装
helm install myapp . -n test --create-namespace

# 或升级（推荐）
helm upgrade --install myapp . -n test --create-namespace
```

## 常用配置

| 配置项 | 说明 | 默认值 |
|--------|------|--------|
| Replicas | Pod 数量 | 1 |
| IMAGE_URL | 镜像地址 | - |
| PORT | 服务端口 | 8080 |
| HPA_ENABLED | 启用自动扩缩容 | false |
| NODEPORT_ENABLED | 启用 NodePort | false |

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

**Q: Pod 一直 Pending？**
A: 如果用了强制反亲和性，确保 Pod 数量 ≤ 节点数。
