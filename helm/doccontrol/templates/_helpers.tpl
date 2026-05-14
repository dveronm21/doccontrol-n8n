{{- define "doccontrol.name" -}}
doccontrol
{{- end -}}

{{- define "doccontrol.fullname" -}}
{{- printf "%s-%s" (include "doccontrol.name" .) .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "doccontrol.namespace" -}}
{{- if .Values.namespace.create -}}
{{- .Values.namespace.name -}}
{{- else -}}
{{- .Release.Namespace -}}
{{- end -}}
{{- end -}}
