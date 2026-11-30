# fsc-keys – Flightsim Companion key service

Small HTTP service that keeps app-owned keys off the devices. The app only
knows its URL (`https://fsc-api.over-world.org`).

| Endpoint | |
|---|---|
| `GET /healthz` | `ok` |
| `GET /v1/config` | Public configuration: ChartFox OAuth client id (public client, PKCE) and endpoints, which proxied services are available. Never contains secrets. |

Planned (M6): OpenAIP airspaces, fetched and cached here with the app's key.

Requests to `/v1/*` are rate-limited per client address (`RATE_LIMIT_PER_MINUTE`, default 60).
Behind a reverse proxy set `TRUST_PROXY=true` so `X-Forwarded-For` is used; without it the header is ignored.

## Self-hosted (Docker)

```sh
cp compose.example.yaml compose.yaml
printf 'CHARTFOX_CLIENT_ID=...\nTRUST_PROXY=true\n' > keys.env   # never commit
docker compose up -d --build
curl -s localhost:8080/v1/config
```

Point the reverse proxy for `fsc-api.over-world.org` (HTTPS) at `127.0.0.1:8080`.

## Cloudflare Workers (optional)

Same code (`src/worker.ts`). Set the values as secrets with
`npx wrangler secret put CHARTFOX_CLIENT_ID`, then `npx wrangler deploy`.

## Development

```sh
npm install
npm test            # vitest
npm run dev         # builds and serves on :8080 (PORT to change)
```
