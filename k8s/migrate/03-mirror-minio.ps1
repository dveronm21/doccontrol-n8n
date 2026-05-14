$ErrorActionPreference = "Stop"

# Update these values to match your environments
$localUrl = "http://localhost:9000"
$localUser = "doccontrol"
$localPass = "DocControl2026!"

$k8sUrl = "http://localhost:9005"
$k8sUser = "doccontrol"
$k8sPass = "Sistema.2025!"

$bucket = "doccontrol-docs"

mc alias set local $localUrl $localUser $localPass
if ($LASTEXITCODE -ne 0) { throw "mc alias set local failed" }

mc alias set k8s $k8sUrl $k8sUser $k8sPass
if ($LASTEXITCODE -ne 0) { throw "mc alias set k8s failed" }

mc mb --ignore-existing "k8s/$bucket"
mc mirror --overwrite "local/$bucket" "k8s/$bucket"

Write-Host "MinIO mirror completed"
