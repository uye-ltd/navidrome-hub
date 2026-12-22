# navidrome-hub

Docker Compose configuration for the Navidrome UYE media server.

## Setup

1. Copy `.env.example` to `.env` and fill in your values
2. Start the stack:
   ```bash
   docker compose up -d
   ```

## Reverse Proxy (SSL Termination)

Navidrome runs plain HTTP inside the container. SSL should be terminated at the reverse proxy.

In production the proxy is NGINX from the `infra-edge` repository (site file `nginx/templates/sites/navidrome.conf.template`): `https://navidrome.uye.rocks` -> `127.0.0.1:4533`.

Set `BaseUrl` in `data/navidrome.toml` to your public HTTPS URL:

```toml
BaseUrl = "https://music.yourdomain.com"
```

The reverse proxy must forward to `http://127.0.0.1:4533` and pass these headers:

```
X-Forwarded-For
X-Forwarded-Proto: https
X-Real-IP
Host
```

To prevent direct access to Navidrome (bypassing the proxy), `docker-compose.yaml` binds the port to loopback only (`127.0.0.1:4533:4533`), so LAN clients must use the HTTPS address.

`TLSCert`/`TLSKey` should remain unset — those are only for running Navidrome with direct TLS.

## Auto-Deploy via Webhook

On every push to `main`, GitHub sends a signed POST request to the server, which pulls the latest code and restarts the stack.

```
GitHub push → POST /hooks/deploy → entrypoint.sh → git pull → deploy.sh → docker compose up -d
```

`entrypoint.sh` is the fixed script called by the webhook. It pulls the latest code first, then `exec`s into `deploy.sh`, ensuring the always-current version of `deploy.sh` runs on every deploy. **Do not add deploy logic to `entrypoint.sh`** — keep it minimal so it rarely needs to change.

### Server-side setup (one-time)

**1. Clone the repo**
```bash
git clone https://github.com/<org>/navidrome-hub /home/rwrotson/navidrome-hub
```

**2. Install the webhook daemon**
```bash
sudo apt install webhook
```

**3. Install the systemd unit from the repo**
```bash
sudo cp /home/rwrotson/navidrome-hub/webhook.service /etc/systemd/system/webhook.service
sudo systemctl daemon-reload
```

`webhook.service` loads `.env` via `EnvironmentFile=`, so `WEBHOOK_SECRET` (and other
variables) are available to the webhook binary without hardcoding them in the unit.

**4. Enable and start**
```bash
sudo systemctl enable --now webhook
```

**5. Custom icons and login background**

The `static` service serves `static/favicons/` as `/app/<file>` and `static/images_/` as
`/static/images_/<file>` on `127.0.0.1:4534`. The `infra-edge` NGINX sends requests for these paths
there and falls back to Navidrome's built-in files. A new kind of icon needs its path in the
`infra-edge` site file.

### GitHub webhook setup

Repo → Settings → Webhooks → Add webhook:
- **Payload URL**: `http://<server-ip>:9000/hooks/deploy`
- **Content type**: `application/json`
- **Secret**: same value as `WEBHOOK_SECRET` in `.env`
- **Events**: Just the push event

### Verification

1. Push a commit to `main`
2. GitHub → Settings → Webhooks → Recent Deliveries — should show `200`
3. On server: `journalctl -u webhook -f`
4. `docker compose ps` should show the updated container
5. In a browser, verify that `navidrome.uye.rocks` plays music and shows the custom icons and login background
