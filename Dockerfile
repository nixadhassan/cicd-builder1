# ── CI/CD Builder — Dockerfile ────────────────────────────────────────────────
# Self-contained Node.js image. No external dependencies required.

# ---------- Build stage ----------
FROM node:20-alpine AS base
WORKDIR /app

# Copy package files (if you add npm deps later)
COPY package*.json ./
RUN npm ci --omit=dev 2>/dev/null || true

# Copy application source
COPY server.js .
COPY public/ ./public/

# ---------- Runtime stage ----------
FROM node:20-alpine AS runtime
WORKDIR /app

RUN addgroup -S cicd && adduser -S cicd -G cicd

# Create build artifacts directory with correct permissions
RUN mkdir -p /app/.builds && chown cicd:cicd /app/.builds

COPY --from=base --chown=cicd:cicd /app .

USER cicd

EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
  CMD wget -qO- http://localhost:3000/api/status/healthcheck 2>/dev/null | grep -q "error" && exit 0 || exit 1

ENV NODE_ENV=production \
    PORT=3000

CMD ["node", "server.js"]
