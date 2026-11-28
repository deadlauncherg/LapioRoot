FROM debian:12-slim

ENV DEBIAN_FRONTEND=noninteractive \
    LAPIOPLAYS_HOME=/data/lapioplays

RUN apt-get update && apt-get install -y --no-install-recommends \
    bash ca-certificates curl wget git proot python3 xz-utils tar \
    nano less procps iproute2 \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /data/lapioplays /opt/lapioplays \
    && chmod 755 /opt/lapioplays

WORKDIR /opt/lapioplays
COPY root.sh /opt/lapioplays/root.sh
RUN chmod 755 /opt/lapioplays/root.sh

# Render Background Worker: open the Render Shell and run ./root.sh.
CMD ["sleep", "infinity"]
