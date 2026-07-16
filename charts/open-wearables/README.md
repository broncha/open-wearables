# Open Wearables Helm chart

Deploys the Open Wearables platform (FastAPI API, Celery worker/beat, optional
Flower, Svix, React frontend) with bundled Postgres + Redis. Modeled on
`docker-compose.prod.yml`. Tested against k3s (Traefik ingress, local-path storage).

## Prerequisites
- Kubernetes / k3s 1.25+
- Helm 3+
- Published images (Docker Hub `themomentum/open-wearables-{backend,frontend}`)
  or your own registry (see `image.*`).

## Install

```bash
helm install ow ./charts/open-wearables \
  --namespace open-wearables --create-namespace \
  --set secrets.data.SECRET_KEY=$(openssl rand -hex 32) \
  --set secrets.data.ADMIN_PASSWORD='choose-a-strong-password' \
  --set ingress.frontend.host=wearables.example.com \
  --set ingress.api.host=api.example.com
```

First boot runs DB migrations + seed scripts (`scripts/start/app.sh`) — the API
pod can take a few minutes to become ready:

```bash
kubectl -n open-wearables rollout status deploy/ow-open-wearables-api
```

## Key values

| Key | Default | Notes |
|-----|---------|-------|
| `image.backend.repository` / `image.frontend.repository` | `themomentum/open-wearables-*` | Point at your registry. |
| `image.registry` / `image.*.tag` / `image.pullPolicy` | `docker.io` / `latest` / `IfNotPresent` | |
| `imagePullSecrets` | `[]` | For private registries. |
| `secrets.data.SECRET_KEY` | `""` | **Required.** Also used as the Svix JWT secret. |
| `secrets.data.ADMIN_PASSWORD` | `""` | **Required.** Seeds the admin account. |
| `secrets.existingSecret` | `""` | Use an out-of-band Secret instead of `secrets.data`. |
| `config.*` | see values.yaml | Non-secret env (65-key surface); `DB_HOST`/`REDIS_HOST`/`SVIX_SERVER_URL` auto-injected. |
| `backend.replicas` | `1` | Keep 1 — `app.sh` runs migrations/seeds on start. |
| `worker.replicas` | `1` | Scale freely. |
| `beat.enabled` / `flower.enabled` | `true` / `false` | Beat is a singleton; Flower is opt-in. |
| `postgresql.enabled` / `redis.enabled` | `true` | Disable to use external managed services (then set `config.DB_HOST` / `config.REDIS_HOST`). |
| `postgresql.storageSize` / `redis.storageSize` | `10Gi` / `2Gi` | PVC sizes (k3s local-path by default). |
| `ingress.enabled` / `ingress.className` | `true` / `traefik` | |
| `ingress.tls.enabled` / `ingress.tls.clusterIssuer` | `false` / `""` | Set issuer for cert-manager TLS. |
| `frontend.apiUrl` | `""` | Browser-facing API URL; defaults to `ingress.api.host`. |

## Provider secrets

Add OAuth provider credentials (client secrets, subscription keys) under
`secrets.data`, and their non-secret client IDs under `config`. See
`backend/config/.env.example` for the full list.

## External Postgres / Redis

```bash
--set postgresql.enabled=false --set config.DB_HOST=my-pg-host \
--set redis.enabled=false      --set config.REDIS_HOST=my-redis-host
```

## Notes / limitations
- Health probes use TCP checks (no assumed HTTP health path).
- `backend.replicas > 1` re-runs seeds per pod. For HA, split migrations into a
  pre-upgrade Helm hook Job + a slim `fastapi run` command (not yet included).
- The `svix` database is created on first Postgres init via a mounted SQL script
  (mirrors compose); `app.sh` also creates it as a fallback.
