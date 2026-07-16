{{- define "ow.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "ow.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "ow.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
app.kubernetes.io/name: {{ include "ow.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/part-of: open-wearables
{{- end -}}

{{- define "ow.selectorLabels" -}}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/name: {{ include "ow.name" . }}
{{- end -}}

{{- define "ow.configName" -}}{{ include "ow.fullname" . }}-config{{- end -}}
{{- define "ow.secretName" -}}
{{- if .Values.secrets.existingSecret -}}{{ .Values.secrets.existingSecret }}{{- else -}}{{ include "ow.fullname" . }}-secrets{{- end -}}
{{- end -}}

{{- define "ow.backendImage" -}}{{ .Values.image.registry }}/{{ .Values.image.backend.repository }}:{{ .Values.image.backend.tag | default .Chart.AppVersion }}{{- end -}}
{{- define "ow.frontendImage" -}}{{ .Values.image.registry }}/{{ .Values.image.frontend.repository }}:{{ .Values.image.frontend.tag | default .Chart.AppVersion }}{{- end -}}

{{- define "ow.dbHost" -}}
{{- if .Values.postgresql.enabled -}}{{ include "ow.fullname" . }}-postgres{{- else -}}{{ required "config.DB_HOST is required when postgresql.enabled=false" .Values.config.DB_HOST }}{{- end -}}
{{- end -}}
{{- define "ow.redisHost" -}}
{{- if .Values.redis.enabled -}}{{ include "ow.fullname" . }}-redis{{- else -}}{{ required "config.REDIS_HOST is required when redis.enabled=false" .Values.config.REDIS_HOST }}{{- end -}}
{{- end -}}
{{- define "ow.svixUrl" -}}http://{{ include "ow.fullname" . }}-svix:8071{{- end -}}

{{- define "ow.apiScheme" -}}{{ if .Values.ingress.tls.enabled }}https{{ else }}http{{ end }}{{- end -}}
{{- define "ow.apiPublicUrl" -}}
{{- if .Values.frontend.apiUrl -}}{{ .Values.frontend.apiUrl }}{{- else -}}{{ include "ow.apiScheme" . }}://{{ .Values.ingress.api.host }}{{- end -}}
{{- end -}}
{{- define "ow.frontendPublicUrl" -}}{{ include "ow.apiScheme" . }}://{{ .Values.ingress.frontend.host }}{{- end -}}

{{/* envFrom shared by all backend workloads */}}
{{- define "ow.backendEnvFrom" -}}
envFrom:
  - configMapRef:
      name: {{ include "ow.configName" . }}
  - secretRef:
      name: {{ include "ow.secretName" . }}
{{- end -}}
