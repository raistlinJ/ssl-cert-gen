# ssl-cert-gen

All-in-one Docker Compose stack for issuing and renewing Let's Encrypt certificates.

This stack now includes:

- An nginx service listening on port 80 for ACME HTTP-01 challenges.
- A certbot updater service that requests/renews certs using webroot mode.

This project writes cert files to:

- `./certs/server.crt`
- `./certs/server.key`

It keeps ACME state in:

- `./letsencrypt`

## Usage

1. Configure env values:

```powershell
Copy-Item .env.example .env
```

Set at least:

- `LETSENCRYPT_DOMAIN` (for example `acostanet.ddns.net`)
- `LETSENCRYPT_EMAIL`

2. Start the updater:

```powershell
docker compose up -d
```

3. Check logs:

```powershell
docker compose logs -f cert-updater
```

## Requirements

- Your domain DNS must point to this host's public IP.
- Port 80 must be reachable from the internet for HTTP-01 validation.
- Only this stack should bind host port 80.

## How Renewal Works

- nginx serves `/.well-known/acme-challenge/*` from a shared webroot.
- The updater runs `certbot certonly --webroot --keep-until-expiring`.
- If renewal is needed, certbot renews automatically.
- After each successful run, it copies:
	- `/etc/letsencrypt/live/<domain>/fullchain.pem` -> `server.crt`
	- `/etc/letsencrypt/live/<domain>/privkey.pem` -> `server.key`
- It repeats this check every `CHECK_INTERVAL_SECONDS`.

## Apply Updated Cert In nginx

nginx does not automatically reload cert files from disk. After a cert rotation, reload or restart nginx in your main stack:

```powershell
docker compose -f ../litellm-ollama-docker-compose/docker-compose-win.yml restart nginx
```

If you switch your main stack to Caddy, you do not need this project because Caddy handles Let's Encrypt lifecycle internally.
