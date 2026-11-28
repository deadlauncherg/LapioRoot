# Optional generic OCI image. This is not tied to a hosting provider.
FROM debian:12-slim
ENV DEBIAN_FRONTEND=noninteractive \
    LAPIOPLAYS_HOME=/data/lapioplays
RUN apt-get update && apt-get install -y --no-install-recommends \
    bash ca-certificates curl wget git python3 xz-utils tar \
    nano less procps iproute2 \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /opt/lapioplays
COPY root.sh install.sh ./
RUN chmod 755 root.sh install.sh && mkdir -p /data/lapioplays
VOLUME ["/data"]
CMD ["bash", "-lc", "sleep infinity"]
