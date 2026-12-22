# navidrome-hub

Navidrome for the UYE media server: the configuration, custom icons and login background, packaged
as two signed images.

| Image | Contents | Production port |
|---|---|---|
| `ghcr.io/uye-ltd/navidrome-hub` | upstream Navidrome + `docker/navidrome/navidrome.toml` | `127.0.0.1:4533` |
| `ghcr.io/uye-ltd/navidrome-static` | nginx + `static/` | `127.0.0.1:4534` |

## Deployment

```
merge to main → CI: smoke test, build, sign, promote `latest` → uye-deploy on the server picks it up
```

The executor (`infra-ansible`, `roles/uye_deploy`) checks for a new release every few minutes,
verifies the signatures, starts the containers, waits for their health and restores the previous
images on failure. **Merging to `main` is a production deploy**, and every merge restarts Navidrome.

`infra-ansible` also owns the Compose manifests, volumes, network and the password encryption key.
First install: `playbooks/navidrome.yml` there. Result of the last cycle, on the server:
`cat /run/uye-deploy/status.json`.

### Updating Navidrome

Dependabot proposes new upstream versions. Read the release notes before merging:

- **A rollback restores the image, not the database.** An older Navidrome must not run on a database
  that a newer one has migrated.
- The executor waits 180 seconds for health. If a release has a heavy migration, first run it on a
  copy of the database and measure it.

To go back after a migration, revert the version in `main` and restore a backup from before the
update. Backups are taken twice a day, 14 are kept, in `/data/.navidrome-backups` on the server.

### Adding a music folder

The container sees only the top-level music folders listed in
`infra-ansible/roles/uye_deploy/files/compose/navidrome.yml`, not the whole disk. A new top-level
folder needs a mount there.

## Reverse proxy

NGINX from `infra-edge` (`nginx/templates/sites/navidrome.conf.template`) terminates TLS for
`https://navidrome.uye.rocks`. It sends the icon paths under `/app/` and `/static/images_/` to the
static container and falls back to Navidrome if a file is missing. A new kind of icon needs its path
in that file.

`ExtAuth.TrustedSources` in `navidrome.toml` must equal the subnet of `navidrome-net` in
`infra-ansible`. It makes Navidrome take the client address from the proxy, so login limits count per
client. `ExtAuth.UserHeader` must stay empty, otherwise a request header could log anyone in.

## Local run

```bash
cp .env.example .env   # set NAVIDROME_MUSIC_PATH
docker compose up --build
```

Smoke test, the same as in CI:

```bash
docker build -t nh:dev -f docker/navidrome/Dockerfile .
docker build -t ns:dev -f docker/static/Dockerfile .
tests/smoke.sh nh:dev ns:dev
```
