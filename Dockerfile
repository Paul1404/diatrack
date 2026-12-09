# syntax=docker/dockerfile:1

# Stage 1: install all deps and build the app
FROM oven/bun:1.4.5-alpine AS builder
WORKDIR /app
COPY package.json bun.lock ./
RUN bun install --frozen-lockfile
COPY . .
RUN bun run build

# Stage 2: production-only dependencies
FROM oven/bun:1.4.5-alpine AS prod-deps
WORKDIR /app
COPY package.json bun.lock ./
RUN bun install --production --frozen-lockfile --omit=peer

# Stage 3: runtime
FROM oven/bun:1.4.5-alpine AS runner
WORKDIR /app
ENV NODE_ENV=production

# Keep Alpine security fixes current between upstream Bun image releases.
RUN apk upgrade --no-cache

COPY --from=prod-deps /app/node_modules ./node_modules
COPY --from=builder /app/dist ./dist
COPY package.json server.js static-file.js security-headers.js migrate.mjs ./
COPY drizzle ./drizzle

# Vertex uses port 3000.
ENV PORT=3000
EXPOSE 3000

# Fleet runs migrations in an init container before starting the server.
USER bun
CMD ["bun", "server.js"]
