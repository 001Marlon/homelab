# Offizielles Hermes-Agent-Image, nur um wakeonlan ergänzt.
# Der Entrypoint (s6 /init) bleibt unverändert, s6 gibt die Rechte selbst ab.
FROM nousresearch/hermes-agent:latest
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends wakeonlan \
 && rm -rf /var/lib/apt/lists/*
