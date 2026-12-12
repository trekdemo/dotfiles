# A bare Ubuntu box with a non-root user: just enough to run the README
# one-liner. Everything else has to come from the bootstrap.
FROM ubuntu:24.04
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends sudo curl git ca-certificates \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --create-home --shell /bin/bash dev \
 && echo 'dev ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/dev
USER dev
WORKDIR /home/dev
# Mount point for the tool cache volume; must exist so the volume is dev-owned.
RUN mkdir -p .local/share/mise
COPY --chown=dev boot.sh check.sh /opt/dotfiles-test/
ENTRYPOINT ["/bin/bash", "/opt/dotfiles-test/boot.sh"]
