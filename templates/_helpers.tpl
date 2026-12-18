{{/*
Expand the name of the chart.
*/}}
{{- define "myapp.name" -}}
{{- default .Release.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "myapp.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s" .Release.Name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "myapp.chart" -}}
{{- printf "%s" .Release.Name | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "myapp.labels" -}}
{{ include "myapp.selectorLabels" . }}
{{- if .Values.publicVersionOverride }}
app.kubernetes.io/version: {{ .Values.publicVersionOverride }}
{{- else }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
{{- if eq (int .Values.service.port) 80 }}
k8s.kuboard.cn/layer: web
{{- else }}
k8s.kuboard.cn/layer: svc
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "myapp.selectorLabels" -}}
app.kubernetes.io/name: {{ include "myapp.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "myapp.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "myapp.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Render a probe. When a tcpSocket/httpGet/grpc handler targets the service's
primary port (by number), rewrite it to the named port "http" so the probe
follows service.port automatically. Named ports and other numeric ports are
left untouched, and exec probes have no port at all.
Input: dict with "root" (the template context) and "probe" (the probe values).
*/}}
{{- define "myapp.probe" -}}
{{- $root := .root -}}
{{- $probe := deepCopy .probe -}}
{{- $primary := int $root.Values.service.port -}}
{{- range $handler := list "tcpSocket" "httpGet" "grpc" -}}
{{- with index $probe $handler -}}
{{- if eq (int .port) $primary -}}
{{- $_ := set . "port" "http" -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- toYaml $probe -}}
{{- end }}

{{/*
Validate multi-port boundaries before rendering, so illegal values fail at
helm template/lint time instead of being rejected by the API server.
Checks:
1. service.port + portCount - 1 must not exceed 65535
2. When an explicit NodePort start is given, nodePort + portCount - 1 must not exceed 32767
Renders nothing on success; calls fail with a readable message on violation.
*/}}
{{- define "myapp.validatePorts" -}}
{{- $basePort := int .Values.service.port -}}
{{- $portCount := int .Values.service.portCount -}}
{{- $lastPort := add $basePort (sub $portCount 1) -}}
{{- if gt $lastPort 65535 -}}
{{- fail (printf "service.port(%d) + portCount(%d) - 1 = %d 超出最大端口 65535，请减小 port 或 portCount" $basePort $portCount $lastPort) -}}
{{- end -}}
{{- with .Values.service.nodeport -}}
{{- if and .enabled .nodePort -}}
{{- $baseNodePort := int .nodePort -}}
{{- if and (ge $baseNodePort 30000) (le $baseNodePort 32767) -}}
{{- $lastNodePort := add $baseNodePort (sub $portCount 1) -}}
{{- if gt $lastNodePort 32767 -}}
{{- fail (printf "service.nodeport.nodePort(%d) + portCount(%d) - 1 = %d 超出 NodePort 上限 32767，请减小 nodePort 或 portCount" $baseNodePort $portCount $lastNodePort) -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- end -}}
