# Upstream Navidrome plus our configuration. uye-deploy accepts only images signed by this
# repository's CI. Before raising the version, read "Updating Navidrome" in README.md.
FROM docker.io/navidrome/navidrome:0.65.0@sha256:9e53a54af883627d7c4ca54a7a11c804e4b89844544eb715656fa93badce0ce4

LABEL org.opencontainers.image.source="https://github.com/uye-ltd/navidrome-hub" \
      org.opencontainers.image.title="navidrome-hub" \
      org.opencontainers.image.description="Navidrome with the UYE configuration"

COPY docker/navidrome/navidrome.toml /etc/navidrome/navidrome.toml
ENV ND_CONFIGFILE=/etc/navidrome/navidrome.toml
