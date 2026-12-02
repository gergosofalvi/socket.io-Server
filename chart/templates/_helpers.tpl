{{/*
Expand the name of the chart.
*/}}
{{- define "socket-io-server.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "socket-io-server.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "socket-io-server.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "socket-io-server.labels" -}}
helm.sh/chart: {{ include "socket-io-server.chart" . }}
{{ include "socket-io-server.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels for the Socket.IO server
*/}}
{{- define "socket-io-server.selectorLabels" -}}
app.kubernetes.io/name: {{ include "socket-io-server.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/component: server
{{- end }}

{{- define "socket-io-server.redis.fullname" -}}
{{- printf "%s-redis" (include "socket-io-server.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "socket-io-server.redis.labels" -}}
helm.sh/chart: {{ include "socket-io-server.chart" . }}
{{ include "socket-io-server.redis.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "socket-io-server.redis.selectorLabels" -}}
app.kubernetes.io/name: {{ include "socket-io-server.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/component: redis
{{- end }}

{{- define "socket-io-server.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "socket-io-server.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{- define "socket-io-server.authSecretName" -}}
{{- if .Values.existingSecret }}
{{- .Values.existingSecret }}
{{- else if .Values.auth.existingSecret }}
{{- .Values.auth.existingSecret }}
{{- else }}
{{- include "socket-io-server.fullname" . }}
{{- end }}
{{- end }}

{{- define "socket-io-server.redisSecretName" -}}
{{- if .Values.existingSecret }}
{{- .Values.existingSecret }}
{{- else if and (not .Values.redis.enabled) .Values.externalRedis.existingSecret }}
{{- .Values.externalRedis.existingSecret }}
{{- else if .Values.redis.auth.existingSecret }}
{{- .Values.redis.auth.existingSecret }}
{{- else }}
{{- include "socket-io-server.fullname" . }}
{{- end }}
{{- end }}

{{- define "socket-io-server.redisPasswordKey" -}}
{{- if and (not .Values.redis.enabled) .Values.externalRedis.existingSecret }}
{{- .Values.externalRedis.existingSecretPasswordKey }}
{{- else }}
{{- .Values.redis.auth.existingSecretPasswordKey }}
{{- end }}
{{- end }}

{{- define "socket-io-server.redisUrl" -}}
{{- if .Values.redis.enabled }}
{{- printf "redis://%s:%v" (include "socket-io-server.redis.fullname" .) .Values.redis.service.port }}
{{- else }}
{{- required "externalRedis.url is required when redis.enabled is false" .Values.externalRedis.url }}
{{- end }}
{{- end }}

{{/*
Create the generated Secret when this chart owns AUTH_TOKEN and/or REDIS_PASSWORD.
*/}}
{{- define "socket-io-server.createSecret" -}}
{{- $createAuth := and (not .Values.existingSecret) (not .Values.auth.existingSecret) }}
{{- $createRedis := false }}
{{- if .Values.existingSecret }}
{{- $createRedis = false }}
{{- else if .Values.redis.enabled }}
{{- $createRedis = not .Values.redis.auth.existingSecret }}
{{- else }}
{{- $createRedis = not .Values.externalRedis.existingSecret }}
{{- end }}
{{- if or $createAuth $createRedis }}
true
{{- end }}
{{- end }}
