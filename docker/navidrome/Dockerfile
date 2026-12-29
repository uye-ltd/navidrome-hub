# Upstream Navidrome plus our configuration. uye-deploy accepts only images signed by this
# repository's CI. Before raising the version, read "Updating Navidrome" in README.md.
FROM docker.io/navidrome/navidrome:0.66.0@sha256:3df0fca81d2b81d3ccff31ab654dff091f87925aaf88ff1724fc4a6baed2e04f

LABEL org.opencontainers.image.source="https://github.com/uye-ltd/navidrome-hub" \
      org.opencontainers.image.title="navidrome-hub" \
      org.opencontainers.image.description="Navidrome with the UYE configuration"

COPY docker/navidrome/navidrome.toml /etc/navidrome/navidrome.toml
ENV ND_CONFIGFILE=/etc/navidrome/navidrome.toml
