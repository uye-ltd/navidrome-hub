# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Navidrome for the UYE media server, packaged as two signed images: `navidrome-hub` (upstream Navidrome
plus `navidrome.toml`) and `navidrome-static` (nginx with the custom icons and login background).
See README.md for deployment and update rules.

**Merging to `main` is a production deploy**: CI signs the images and `uye-deploy` on the server
applies them. Compose manifests, secrets and the network live in `infra-ansible`
(`roles/uye_deploy`), the public route in `infra-edge`. Never deploy by hand.

## Common Commands

```bash
docker compose up --build                                # local run, needs .env
docker build -t nh:dev -f docker/navidrome/Dockerfile .
docker build -t ns:dev -f docker/static/Dockerfile .
tests/smoke.sh nh:dev ns:dev                             # the same test as in CI
```

## Repository Structure

- `docker/navidrome/` — Dockerfile (pinned upstream version) and `navidrome.toml`
- `docker/static/` — Dockerfile and nginx config; the files are in `static/`
- `docker-compose.yaml`, `.env.example` — local run only
- `tests/smoke.sh` — starts both images and checks health, options, header login and login limits
- `data/`, `backups/` — runtime data, ignored by git

## Rules

- The repository is public. Secrets never go into `navidrome.toml` or the images.
- `ExtAuth.UserHeader` stays empty, and `ExtAuth.TrustedSources` equals the `navidrome-net` subnet in
  `infra-ansible`. Changing either one alone breaks login security or the login limit.
- Do not change `PID.*`: it re-identifies every album and track.
- A rollback restores the image, not the database.
