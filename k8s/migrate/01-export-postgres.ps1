$ErrorActionPreference = "Stop"

$dumpPath = Join-Path $PSScriptRoot "n8n.dump"

docker exec n8n_postgres pg_dump -U n8n_user -F c -f /tmp/n8n.dump n8n
if ($LASTEXITCODE -ne 0) { throw "pg_dump failed" }

docker cp n8n_postgres:/tmp/n8n.dump $dumpPath
if ($LASTEXITCODE -ne 0) { throw "docker cp failed" }

Write-Host "Dump saved to $dumpPath"
