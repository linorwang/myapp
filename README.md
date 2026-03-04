# MyApp Helm Chart

这是一个用于部署应用到Kubernetes集群的Helm Chart模板项目。

## 项目结构

```
.
├── .helmignore              # Helm忽略文件
├── Chart.yaml               # Chart配置文件
├── values.yaml              # 配置模板（含占位符）
├── values-example.yaml      # 配置示例文件
└── templates/               # Kubernetes资源模板
    ├── _helpers.tpl         # 辅助模板
    ├── deployment.yaml      # Deployment配置
    ├── service.yaml         # ClusterIP Service配置（始终存在）
    ├── serviceext.yaml      # NodePort Service配置（可选）
    ├── hpa.yaml             # 水平自动扩缩容配置
    ├── pdb.yaml             # Pod中断预算配置（随HPA自动启用）
    ├── serviceaccount.yaml  # 服务账户配置
    └── tests/               # 测试模板
```

## 快速开始

### 使用sed命令替换配置

使用sed命令替换values.yaml中的占位符（变量从外部传入）：

```bash
# 基本配置（不启用HPA，不启用NodePort，单端口）
sed -i \
  -e "s/{{Replicas}}/${Replicas}/g" \
  -e "s/{{PublicVersion}}/${PublicVersion}/g" \
  -e "s/{{IMAGE_URL}}/${IMAGE_URL}/g" \
  -e "s/{{PORT}}/${PORT}/g" \
  -e "s/{{PORT_COUNT}}/1/g" \
  -e "s/{{MaxCpu}}/${MaxCpu}/g" \
  -e "s/{{MaxMen}}/${MaxMen}/g" \
  -e "s/{{MinCpu}}/${MinCpu}/g" \
  -e "s/{{MinMen}}/${MinMen}/g" \
  -e "s/{{NODEPORT_ENABLED}}/false/g" \
  -e "s/{{POD_ANTI_AFFINITY_ENABLED}}/true/g" \
  values.yaml

# 基本配置 + 启用NodePort + 多端口（3个端口）
sed -i \
  -e "s/{{Replicas}}/${Replicas}/g" \
  -e "s/{{PublicVersion}}/${PublicVersion}/g" \
  -e "s/{{IMAGE_URL}}/${IMAGE_URL}/g" \
  -e "s/{{PORT}}/${PORT}/g" \
  -e "s/{{PORT_COUNT}}/3/g" \
  -e "s/{{MaxCpu}}/${MaxCpu}/g" \
  -e "s/{{MaxMen}}/${MaxMen}/g" \
  -e "s/{{MinCpu}}/${MinCpu}/g" \
  -e "s/{{MinMen}}/${MinMen}/g" \
  -e "s/{{NODEPORT_ENABLED}}/true/g" \
  -e "s/{{NODEPORT_PORT}}/${NODEPORT_PORT}/g" \
  -e "s/{{POD_ANTI_AFFINITY_ENABLED}}/true/g" \
  values.yaml

# 启用HPA + Pod反亲和性 + NodePort + 多端口（推荐配置）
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
  -e "s/{{HPA_MIN_REPLICAS}}/${HPA_MIN_REPLICAS}/g" \
  -e "s/{{HPA_MAX_REPLICAS}}/${HPA_MAX_REPLICAS}/g" \
  -e "s/{{HPA_TARGET_CPU}}/${HPA_TARGET_CPU}/g" \
  -e "s/{{HPA_TARGET_MEM}}/${HPA_TARGET_MEM}/g" \
  -e "s/{{NODEPORT_ENABLED}}/true/g" \
  -e "s/{{NODEPORT_PORT}}/${NODEPORT_PORT}/g" \
  -e "s/{{POD_ANTI_AFFINITY_ENABLED}}/true/g" \
  values.yaml
```

**注意：** 启用HPA时，需要手动将 `autoscaling.enabled` 设置为 `true`。

### 部署到Kubernetes

```bash
# 安装到默认命名空间
helm install myapp .

# 安装到指定命名空间
helm install myapp . -n my-namespace --create-namespace

# 升级已安装的Chart
helm upgrade myapp . -n my-namespace

# 使用 upgrade --install 方式（推荐）- 如果不存在则安装，存在则升级
helm upgrade --install myapp . -n my-namespace --create-namespace

# 使用远程仓库部署
helm upgrade --install ${JobName} --namespace ${NameSpace} lxlrepo/myapp -f values.yaml

# 使用远程仓库部署并设置历史记录限制
helm upgrade --install ${JobName} --namespace ${NameSpace} lxlrepo/myapp -f values.yaml --history-max 5

# 完整示例 - 使用远程仓库、指定命名空间、配置文件、历史记录限制
helm upgrade --install myapp --namespace production lxlrepo/myapp -f values.yaml --history-max 5 --create-namespace
```

## 配置说明

### 基本配置

| 占位符 | 说明 | 示例值 |
|--------|------|--------|
| `{{Replicas}}` | Pod副本数量 | `3` |
| `{{PublicVersion}}` | 应用版本 | `v1.0.0` |
| `{{IMAGE_URL}}` | 容器镜像地址 | `your-registry.com/your-image:tag` |
| `{{PORT}}` | 服务端口 | `8080` |
| `{{PORT_COUNT}}` | 端口数量（默认1） | `3` |
| `{{MaxCpu}}` | CPU资源限制 | `2000m` |
| `{{MaxMen}}` | 内存资源限制 | `2Gi` |
| `{{MinCpu}}` | CPU资源请求 | `250m` |
| `{{MinMen}}` | 内存资源请求 | `256Mi` |

### 多端口配置说明

如果应用需要暴露多个端口，可以通过设置 `{{PORT_COUNT}}` 来配置端口数量。端口号会自动计算：主端口, 主端口+1, 主端口+2...

**示例：**
- `{{PORT}} = 8080`，`{{PORT_COUNT}} = 3`
- 生成的端口：8080, 8081, 8082
- 端口名称：http, port-1, port-2

如果启用了NodePort，NodePort也会自动计算：主NodePort, 主NodePort+1, 主NodePort+2...

**示例：**
- `{{NODEPORT_PORT}} = 30080`，`{{PORT_COUNT}} = 3`
- 生成的NodePort：30080, 30081, 30082

### NodePort 服务配置

| 占位符 | 说明 | 示例值 | 默认行为 |
|--------|------|--------|----------|
| `{{NODEPORT_ENABLED}}` | 是否启用NodePort服务 | `true` / `false` | 不传或非`true`则不创建 |
| `{{NODEPORT_PORT}}` | NodePort端口号 | `30080` | 不传则由Kubernetes自动分配 |

**NodePort说明：**
- ClusterIP服务始终存在，命名为 `{fullname}`（例如：`myapp`）
- 启用NodePort后，会额外创建一个NodePort服务，命名为 `{fullname}-ext`（例如：`myapp-ext`）
- NodePort端口范围：30000-32767
- 如果不指定 `NODEPORT_PORT`，Kubernetes会自动分配一个可用端口
- 两个服务选择相同的Pod，可同时使用

### HPA（水平自动扩缩容）配置

| 配置项 | 说明 | 示例值 | 默认行为 |
|--------|------|--------|----------|
| `autoscaling.enabled` | 是否启用HPA | `true` / `false` | `false` |
| `{{HPA_MIN_REPLICAS}}` | HPA最小副本数 | `2` | - |
| `{{HPA_MAX_REPLICAS}}` | HPA最大副本数 | `10` | - |
| `{{HPA_TARGET_CPU}}` | HPA目标CPU使用率 | `70` | - |
| `{{HPA_TARGET_MEM}}` | HPA目标内存使用率 | `80` | - |

**HPA说明：**
- 启用HPA时，会自动启用PDB（PodDisruptionBudget）
- HPA会同时监控CPU和内存使用率，只要其中一个指标达到阈值就会触发扩缩容
- PDB的最小可用副本数与HPA的minReplicas保持一致
- 启用HPA时，Deployment不设置`replicas`字段，让HPA全权控制副本数

### Pod反亲和性配置

| 配置项 | 说明 | 可选值 | 默认值 |
|--------|------|--------|--------|
| `podAntiAffinity.enabled` | 是否启用Pod反亲和性 | `{{POD_ANTI_AFFINITY_ENABLED}}` | `true` |
| `podAntiAffinity.type` | 反亲和性类型 | `preferred` / `required` | `preferred` |
| `podAntiAffinity.weight` | 权重（仅preferred模式） | `1-100` | `100` |

**Pod反亲和性说明：**
- **preferred（优选模式）**：尽量将Pod分散到不同节点，但如果无法满足也会调度
- **required（强制模式）**：强制要求Pod分散到不同节点，无法满足时Pod会Pending

### 优雅终止配置

| 配置项 | 说明 | 默认值 |
|--------|------|--------|
| `terminationGracePeriodSeconds` | 优雅终止时间（秒） | `10` |

**terminationGracePeriodSeconds 配置参考：**

| 应用类型 | 推荐配置 | 说明 |
|---------|---------|------|
| 简单应用/API | 5-10秒 | 快速响应，无复杂清理逻辑 |
| Web应用/微服务 | 10-15秒 | 处理请求中，完成事务提交 |
| 消息队列消费者 | 15-30秒 | 确保消息处理完成 |
| 有状态应用/数据库 | 30-60秒 | 数据持久化，连接优雅关闭 |
| Kubernetes默认 | 30秒 | 保守的默认值 |

## 场景配置示例

### 场景1：3个节点 + 5个Pod + HPA（推荐配置）

**特点**：Pod数量可能超过节点数，使用优选反亲和性

```bash
sed -i \
  -e "s/{{Replicas}}/3/g" \
  -e "s/{{PublicVersion}}/v1.0.0/g" \
  -e "s/{{IMAGE_URL}}/my-registry.com/myapp:v1.0.0/g" \
  -e "s/{{PORT}}/8080/g" \
  -e "s/{{PORT_COUNT}}/1/g" \
  -e "s/{{MaxCpu}}/2000m/g" \
  -e "s/{{MaxMen}}/2Gi/g" \
  -e "s/{{MinCpu}}/500m/g" \
  -e "s/{{MinMen}}/512Mi/g" \
  -e "s/{{HPA_MIN_REPLICAS}}/3/g" \
  -e "s/{{HPA_MAX_REPLICAS}}/10/g" \
  -e "s/{{HPA_TARGET_CPU}}/70/g" \
  -e "s/{{HPA_TARGET_MEM}}/80/g" \
  -e "s/{{NODEPORT_ENABLED}}/false/g" \
  -e "s/{{POD_ANTI_AFFINITY_ENABLED}}/true/g" \
  values.yaml
```

**手动修改values.yaml启用HPA：**
```yaml
autoscaling:
  enabled: true  # 改为true
```

---

### 场景2：3个节点 + 3个Pod（高可用要求）

**特点**：Pod数量等于节点数，使用强制反亲和性保证高可用

```bash
sed -i \
  -e "s/{{Replicas}}/3/g" \
  -e "s/{{PublicVersion}}/v1.0.0/g" \
  -e "s/{{IMAGE_URL}}/my-registry.com/myapp:v1.0.0/g" \
  -e "s/{{PORT}}/8080/g" \
  -e "s/{{PORT_COUNT}}/1/g" \
  -e "s/{{MaxCpu}}/2000m/g" \
  -e "s/{{MaxMen}}/2Gi/g" \
  -e "s/{{MinCpu}}/500m/g" \
  -e "s/{{MinMen}}/512Mi/g" \
  -e "s/{{NODEPORT_ENABLED}}/false/g" \
  -e "s/{{POD_ANTI_AFFINITY_ENABLED}}/true/g" \
  values.yaml
```

**手动修改values.yaml的反亲和性类型：**
```yaml
podAntiAffinity:
  enabled: true
  type: required          # 改为强制模式
  weight: 100
```

---

### 场景3：启用NodePort服务

**特点**：同时提供ClusterIP和NodePort两种访问方式

```bash
sed -i \
  -e "s/{{Replicas}}/3/g" \
  -e "s/{{PublicVersion}}/v1.0.0/g" \
  -e "s/{{IMAGE_URL}}/my-registry.com/myapp:v1.0.0/g" \
  -e "s/{{PORT}}/8080/g" \
  -e "s/{{PORT_COUNT}}/1/g" \
  -e "s/{{MaxCpu}}/2000m/g" \
  -e "s/{{MaxMen}}/2Gi/g" \
  -e "s/{{MinCpu}}/500m/g" \
  -e "s/{{MinMen}}/512Mi/g" \
  -e "s/{{NODEPORT_ENABLED}}/true/g" \
  -e "s/{{NODEPORT_PORT}}/30080/g" \
  -e "s/{{POD_ANTI_AFFINITY_ENABLED}}/true/g" \
  values.yaml
```

**部署后会创建两个服务：**
- ClusterIP：`myapp`（集群内部访问）
- NodePort：`myapp-ext`（外部访问，端口30080）

---

### 场景4：关闭Pod反亲和性

**特点**：不关心Pod分布，允许Pod集中调度

```bash
sed -i \
  -e "s/{{Replicas}}/5/g" \
  -e "s/{{PublicVersion}}/v1.0.0/g" \
  -e "s/{{IMAGE_URL}}/my-registry.com/myapp:v1.0.0/g" \
  -e "s/{{PORT}}/8080/g" \
  -e "s/{{PORT_COUNT}}/1/g" \
  -e "s/{{MaxCpu}}/2000m/g" \
  -e "s/{{MaxMen}}/2Gi/g" \
  -e "s/{{MinCpu}}/500m/g" \
  -e "s/{{MinMen}}/512Mi/g" \
  -e "s/{{NODEPORT_ENABLED}}/false/g" \
  -e "s/{{POD_ANTI_AFFINITY_ENABLED}}/false/g" \
  values.yaml
```

---

### 场景5：仅使用HPA，关闭反亲和性

```bash
sed -i \
  -e "s/{{Replicas}}/3/g" \
  -e "s/{{PublicVersion}}/v1.0.0/g" \
  -e "s/{{IMAGE_URL}}/my-registry.com/myapp:v1.0.0/g" \
  -e "s/{{PORT}}/8080/g" \
  -e "s/{{PORT_COUNT}}/1/g" \
  -e "s/{{MaxCpu}}/2000m/g" \
  -e "s/{{MaxMen}}/2Gi/g" \
  -e "s/{{MinCpu}}/500m/g" \
  -e "s/{{MinMen}}/512Mi/g" \
  -e "s/{{HPA_MIN_REPLICAS}}/2/g" \
  -e "s/{{HPA_MAX_REPLICAS}}/10/g" \
  -e "s/{{HPA_TARGET_CPU}}/70/g" \
  -e "s/{{HPA_TARGET_MEM}}/80/g" \
  -e "s/{{NODEPORT_ENABLED}}/false/g" \
  -e "s/{{POD_ANTI_AFFINITY_ENABLED}}/false/g" \
  values.yaml
```

**手动修改values.yaml启用HPA：**
```yaml
autoscaling:
  enabled: true  # 改为true
```

---

### 场景6：完整配置（HPA + NodePort + 反亲和性）

```bash
sed -i \
  -e "s/{{Replicas}}/3/g" \
  -e "s/{{PublicVersion}}/v1.0.0/g" \
  -e "s/{{IMAGE_URL}}/my-registry.com/myapp:v1.0.0/g" \
  -e "s/{{PORT}}/8080/g" \
  -e "s/{{PORT_COUNT}}/3/g" \
  -e "s/{{MaxCpu}}/2000m/g" \
  -e "s/{{MaxMen}}/2Gi/g" \
  -e "s/{{MinCpu}}/500m/g" \
  -e "s/{{MinMen}}/512Mi/g" \
  -e "s/{{HPA_MIN_REPLICAS}}/3/g" \
  -e "s/{{HPA_MAX_REPLICAS}}/10/g" \
  -e "s/{{HPA_TARGET_CPU}}/70/g" \
  -e "s/{{HPA_TARGET_MEM}}/80/g" \
  -e "s/{{NODEPORT_ENABLED}}/true/g" \
  -e "s/{{NODEPORT_PORT}}/30080/g" \
  -e "s/{{POD_ANTI_AFFINITY_ENABLED}}/true/g" \
  values.yaml
```

**手动修改values.yaml启用HPA：**
```yaml
autoscaling:
  enabled: true  # 改为true
```

## 配置决策指南

### 什么时候使用 preferred 反亲和性？

- ✅ Pod数量可能超过节点数
- ✅ 使用HPA动态扩缩容
- ✅ 希望尽量分散但不希望Pod无法调度
- ✅ 生产环境，可用性优先

### 什么时候使用 required 反亲和性？

- ✅ Pod数量 ≤ 节点数
- ✅ 不使用HPA或HPA maxReplicas ≤ 节点数
- ✅ 严格要求高可用，不容忍多个Pod在同一节点
- ✅ 测试环境或有特殊要求的场景

### 什么时候关闭反亲和性？

- ✅ 节点资源不均衡，需要集中调度
- ✅ 应用对节点故障不敏感
- ✅ 快速部署测试，不关心分布

## 常用命令

查看部署状态：
```bash
helm status myapp -n my-namespace
```

查看Pod状态：
```bash
kubectl get pods -n my-namespace -l app.kubernetes.io/name=myapp -o wide
```

查看Pod分布（确认反亲和性是否生效）：
```bash
kubectl get pods -n my-namespace -l app.kubernetes.io/name=myapp -o custom-columns=NAME:.metadata.name,NODE:.spec.nodeName,STATUS:.status.phase
```

查看服务：
```bash
kubectl get svc -n my-namespace
```

访问NodePort服务（如果启用）：
```bash
# 查看NodePort服务详情
kubectl get svc myapp-ext -n my-namespace -o wide

# 使用任意节点IP + NodePort访问
# http://<node-ip>:<node-port>
```

查看HPA状态（如果启用）：
```bash
kubectl get hpa -n my-namespace
kubectl describe hpa myapp -n my-namespace
```

查看PDB状态（如果启用）：
```bash
kubectl get pdb -n my-namespace
```

查看Deployment详情：
```bash
kubectl describe deployment myapp -n my-namespace
```

卸载Chart：
```bash
helm uninstall myapp -n my-namespace
```

## 注意事项

1. 部署前请确保已安装Helm和kubectl
2. 确保Kubernetes集群可访问
3. 确保配置的镜像仓库可访问
4. 使用sed替换镜像地址时，注意转义斜杠（/）
5. **使用required反亲和性时，确保HPA的maxReplicas ≤ 节点数，否则会导致Pod无法调度**
6. 启用HPA时，Deployment的replicas字段会被忽略，由HPA控制
7. NodePort端口范围必须在30000-32767之间
8. 启用NodePort时会创建两个服务：ClusterIP（`myapp`）和NodePort（`myapp-ext`）

## 故障排查

### Pod一直Pending（使用required反亲和性时）

**原因**：Pod数量超过节点数，强制反亲和性无法满足

**解决**：
1. 减少Pod副本数或HPA maxReplicas
2. 增加集群节点数
3. 改为preferred模式

### HPA不自动扩缩容

**检查**：
```bash
kubectl describe hpa myapp -n my-namespace
kubectl top pods -n my-namespace
```

**常见原因**：
- metrics-server未安装
- 资源请求/限制未正确配置
- 目标使用率设置过高

## 许可证

本项目仅供学习和参考使用。
