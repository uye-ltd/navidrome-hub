# Custom icons and the login background. infra-edge sends their paths here.
FROM docker.io/library/nginx:1.31.0-alpine@sha256:2f07d83bf561b506400dc183b1b2003803e39efbd22451f848adaba14d28c7c7

LABEL org.opencontainers.image.source="https://github.com/uye-ltd/navidrome-hub" \
      org.opencontainers.image.title="navidrome-static" \
      org.opencontainers.image.description="Custom icons and login background for Navidrome"

COPY docker/static/static.conf /etc/nginx/conf.d/default.conf
COPY static /srv/static
