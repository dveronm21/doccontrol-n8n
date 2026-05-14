$ErrorActionPreference = "Stop"

$dumpPath = Join-Path $PSScriptRoot "n8n.dump"
if (-not (Test-Path $dumpPath)) {
  throw "Dump not found at $dumpPath"
}

$pod = kubectl -n doccontrol get pods -l app=postgres -o jsonpath="{.items[0].metadata.name}"
if (-not $pod) {
  throw "Postgres pod not found in namespace doccontrol"
}

kubectl -n doccontrol cp $dumpPath "$pod:/tmp/n8n.dump"
if ($LASTEXITCODE -ne 0) { throw "kubectl cp failed" }

kubectl -n doccontrol exec -i $pod -- pg_restore -U n8n_user -d n8n --clean --if-exists /tmp/n8n.dump
if ($LASTEXITCODE -ne 0) { throw "pg_restore failed" }

Write-Host "Restore completed on $pod"
