# Migration (Docker to Kubernetes)

This folder includes helper scripts to move Postgres and MinIO data from the docker-compose stack into the cluster.

## Postgres
1. Run `01-export-postgres.ps1` to create `n8n.dump` from the local docker container.
2. Run `02-import-postgres.ps1` to restore into the cluster Postgres pod.

## MinIO
1. Start a port-forward in a separate terminal:

```
kubectl -n doccontrol port-forward svc/minio 9005:9000
```

2. Run `03-mirror-minio.ps1` to mirror the bucket from local MinIO to the cluster.

## Notes
- Update credentials inside the scripts to match your `k8s/01-secrets.yaml` or `helm/doccontrol/values.yaml`.
- Ensure the bucket exists in the cluster (the script creates it if missing).
