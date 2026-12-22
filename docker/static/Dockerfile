# Custom icons and the login background. infra-edge sends their paths here.
FROM docker.io/library/nginx:1.30.9-alpine@sha256:83cc137be6094da4a311e2882a048eb15d463ff06250f4c05dd611d27468bdce

LABEL org.opencontainers.image.source="https://github.com/uye-ltd/navidrome-hub" \
      org.opencontainers.image.title="navidrome-static" \
      org.opencontainers.image.description="Custom icons and login background for Navidrome"

COPY docker/static/static.conf /etc/nginx/conf.d/default.conf
COPY static /srv/static
