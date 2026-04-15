FROM node:20-alpine AS base
WORKDIR /app

# Install dependencies
FROM base AS deps
COPY package.json package-lock.json ./
RUN npm ci

# Build stage
FROM base AS builder
COPY package.json package-lock.json ./
COPY tsconfig.json ./
COPY prisma ./prisma
COPY src ./src

# install ALL deps (needed for build + prisma)
RUN npm ci \
 && npx prisma generate \
 && npm run build

# Production image
FROM node:20-alpine AS runner
WORKDIR /app

ENV NODE_ENV=production

# install only production deps
COPY package.json package-lock.json ./
RUN npm ci --omit=dev

# copy build output
COPY --from=builder /app/dist ./dist
COPY --from=builder /app/prisma ./prisma

# Prisma runtime artifacts (важно)
COPY --from=builder /app/node_modules/.prisma ./node_modules/.prisma

EXPOSE 5003

CMD ["node", "dist/app.js"]