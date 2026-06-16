# --- Stage 1: Builder ---
FROM node:22-alpine AS builder

# Set working directory
WORKDIR /app

# Install build dependencies if needed (e.g., python3, make, g++)
# alpine is great for size but might need build-essentials for some native modules
RUN apk add --no-cache python3 make g++

# Copy the externalized dependency list and pi-native package list
COPY ./.config ./

# Copy agent settings for pi (to ~/.config/pi/ for pi to discover)
# Also copy to ~/.pi/agent/ because pi-lmstudio hardcodes this path
RUN mkdir -p /home/agentuser/.config/pi /home/agentuser/.pi/agent
COPY ./.pi-config/settings.json /home/agentuser/.config/pi/settings.json
COPY ./.pi-config/lmstudio.json /home/agentuser/.pi/agent/lmstudio.json
COPY ./.pi-config/settings.json /home/agentuser/.pi/agent/settings.json

# Suppress deprecation warnings during npm install
ENV NPM_CONFIG_LOGLEVEL=warn \
    NODE_NO_WARNINGS=1

# Create a minimal package.json to allow npm install to be driven by the lists
RUN npm config set loglevel warn && \
    npm init -y && \
    npm install $(cat dependencies.txt) && \
    npm install $(cat pi-packages.txt)

# Copy application source code
COPY . .

# If there is a build step (e.g., TypeScript), run it here
# RUN npm run build

# --- Stage 2: Runner ---
FROM node:22-alpine AS runner

# Set environment to production for performance and security
ENV NODE_ENV=production \
    PATH="/app/node_modules/.bin:$PATH"

WORKDIR /app

# Create a system user for the agent (security hardening)
RUN addgroup -S agentgroup && adduser -S agentuser -G agentgroup && mkdir -p /home/agentuser/.npm-global/lib/node_modules /home/agentuser/.npm-global/bin && chown -R agentuser:agentgroup /home/agentuser/.npm-global

# Copy only the necessary artifacts from the builder stage
# We copy node_modules and the application code
COPY --from=builder --chown=agentuser:agentgroup /app/node_modules ./node_modules
COPY --from=builder --chown=agentuser:agentgroup /app .

# Copy pi config to user's config directory (pi looks here by default)
# Also copy to ~/.pi/agent/ where pi-lmstudio expects its config
RUN mkdir -p /home/agentuser/.config/pi /home/agentuser/.pi/agent && chown -R agentuser:agentgroup /home/agentuser/.pi
COPY --from=builder --chown=agentuser:agentgroup /home/agentuser/.config/pi /home/agentuser/.config/pi
COPY --from=builder --chown=agentuser:agentgroup /home/agentuser/.pi/agent /home/agentuser/.pi/agent

# Copy MCP config to user's config directory (preserve hidden file name)
COPY --from=builder --chown=agentuser:agentgroup /app/.mcp.json /home/agentuser/.config/.mcp.json

# Switch to non-root user
RUN apk add --no-cache fd ripgrep
USER agentuser

# Set home directory and config paths
ENV HOME=/home/agentuser \
    MCP_CONFIG=/home/agentuser/.config/.mcp.json \
    PI_CONFIG_DIR=/home/agentuser/.config/pi \
    NPM_CONFIG_PREFIX=/home/agentuser/.npm-global

# Environment variable for LMStudio API token (required at runtime)
# Set via: docker run -e LM_STUDIO_TOKEN=your-token ...

# Use the pre-installed binary directly (not npx) to avoid runtime downloads
ENTRYPOINT ["/app/node_modules/.bin/pi"]