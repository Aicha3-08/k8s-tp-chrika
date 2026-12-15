{{/* Labels communs à toutes les ressources */}}
{{- define "ensah-app.labels" -}}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
{{- end }}

{{/* securityContext du Pod quand security.hardened=true */}}
{{- define "ensah-app.podSecurity" -}}
{{- if .Values.security.hardened }}
securityContext:
  runAsNonRoot: true
  seccompProfile:
    type: RuntimeDefault
{{- end }}
{{- end }}
