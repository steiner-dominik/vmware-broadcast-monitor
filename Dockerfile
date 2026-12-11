# uv only exports the lockfile during the build and never ends up in the final
# image. A named stage (not an inline --mount image) so Dependabot bumps it.
FROM ghcr.io/astral-sh/uv:0.13.13 AS uv

FROM python:3.15-slim

# Release version (CalVer YYYY.M.N), passed in by the release workflow.
ARG VERSION=dev

# Links the GHCR package to the repository (visibility, README, permissions).
LABEL org.opencontainers.image.source="https://github.com/steiner-dominik/vmware-broadcast-monitor" \
      org.opencontainers.image.description="Detects broadcast storms and in-guest bridging loops on vSphere and alerts via Telegram/Slack" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${VERSION}"

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    APP_VERSION=${VERSION}

WORKDIR /app

# Installed straight from uv.lock (fully pinned, transitive dependencies included)
# with --require-hashes, so a tampered or substituted package fails the build.
COPY pyproject.toml uv.lock ./
RUN --mount=from=uv,source=/uv,target=/bin/uv \
    uv export --frozen --no-dev --no-emit-project --output-file /tmp/requirements.txt \
 && pip install --no-cache-dir --require-hashes -r /tmp/requirements.txt \
 && rm /tmp/requirements.txt \
 && useradd --system --uid 10001 --no-create-home app

COPY monitor.py .

USER app
ENTRYPOINT ["python", "/app/monitor.py"]
