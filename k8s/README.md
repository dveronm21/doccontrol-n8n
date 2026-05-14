# Kubernetes deployment (doccontrol)

## Helm (recommended)
From repo root:

```
helm upgrade --install doccontrol helm/doccontrol -n doccontrol --create-namespace
```

Update `helm/doccontrol/values.yaml` with your real domains, secrets, and sizes before installing.
If n8n is local-only, set:
- `ingress.n8nEnabled=false`
- `n8n.host=localhost`
- `n8n.webhookUrl=http://localhost:5678/`

## 1) Build web image (includes frontend + portal + nginx config)
From repo root:

```
docker build -f k8s/docker/doccontrol-web/Dockerfile -t doccontrol-web:local .
```

If using kind or minikube, load the image:

```
# kind
kind load docker-image doccontrol-web:local

# minikube
minikube image load doccontrol-web:local
```

## 2) Edit secrets
Update `k8s/01-secrets.yaml` with real values.

## 3) Apply manifests

```
kubectl apply -f k8s/00-namespace.yaml
kubectl apply -f k8s/01-secrets.yaml
kubectl apply -f k8s/02-configmap-n8n.yaml
kubectl apply -f k8s/03-postgres.yaml
kubectl apply -f k8s/04-redis.yaml
kubectl apply -f k8s/05-minio.yaml
kubectl apply -f k8s/06-ollama.yaml
kubectl apply -f k8s/07-tika.yaml
kubectl apply -f k8s/08-n8n.yaml
kubectl apply -f k8s/09-n8n-worker.yaml
kubectl apply -f k8s/10-doccontrol-web.yaml
kubectl apply -f k8s/11-ingress.yaml
kubectl apply -f k8s/12-minio-init-job.yaml
```

## 4) Ingress or port-forward
If you do not have ingress, use port-forward:

```
kubectl -n doccontrol port-forward svc/doccontrol-web 8080:80
kubectl -n doccontrol port-forward svc/n8n 5678:5678
```

If you keep n8n local-only, set:
- `N8N_HOST=localhost`
- `WEBHOOK_URL=http://localhost:5678/`
and do not expose n8n in ingress.

## Notes
- Change `N8N_HOST` and `WEBHOOK_URL` in `k8s/02-configmap-n8n.yaml` to match your ingress.
- Change ingress hosts in `k8s/11-ingress.yaml` to your real domains.
- For Ollama models, exec into pod and pull:
  `kubectl -n doccontrol exec -it sts/ollama -- ollama pull qwen2.5:7b`
- MinIO bucket creation is handled by `k8s/12-minio-init-job.yaml`.
- For data migration, see `k8s/migrate/README.md`.
