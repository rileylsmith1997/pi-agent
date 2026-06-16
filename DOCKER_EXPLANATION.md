# Docker Configuration for pi-agent

This directory contains a production-ready, multi-stage Docker configuration for running the pi-coding-agent as a lightweight, secure, and pipeline-oriented infrastructure engineering tool.

## Architecture Overview

The setup uses a **multi-stage build process** to separate the build environment from the runtime environment.

### 1. Builder Stage (`node:22-alpine AS builder`)

*   **Purpose**: Handles dependency resolution and installation.
*   **Process**:
    *   Installs necessary build tools (`python3`, `make`, `g++`) required for some Node.js native modules.
    *   Reads dependencies from `.config/dependencies.txt`.
    *   Reads pi-native packages from `.config/pi-packages.txt`.
    *   Copies `.pi-config/` settings to image (for pi-lmstudio and MCP discovery).
    *   Uses `npm install` to populate `node_modules`.
    *   Copies the full application source into the image.

### 2. Runner Stage (`node:22-alpine AS runner`)

*   **Purpose**: Provides a minimal, hardened runtime environmentine 23 where it shows the actual API key value. I need to rewrite the documentation to not expose the actual key but instead explain how to obtain/configure one.
*   **Process**:
    *   Installs `fd` and `ripgrep`.
    *   Creates a non-root user (`agentuser`) and group (`agentgroup`), drops privileges.
    *   Only copies the pre-installed `node_modules` and application files from the builder stage. This significantly reduces the final image size by excluding build tools and caches.
    *   Sets `NODE_ENV=production` for optimized performance.
    *   Sets up environment variables for MCP config, PI config, and NPM prefix.

## Entry Point

*   Runs `/app/node_modules/.bin/pi` (a pre-installed binary from `@mariozechner/pi-coding-agent`)

## LMStudio Integration

*   **Config**: `.pi-config/lmstudio.json`
*   **URL**: `http://127.0.0.1:12234` (with `--network host`)

## Network Requirements

**Critical**: Always use `--network host` when running the container. This allows the pi-coding-agent to reach services on the host (e.g., LMStudio on port 12234).

```bash
docker run --rm -it --network host pi-agent
```

## Dependency Management

### npm packages

Edit `.config/dependencies.txt` with npm package names (one per line). These are installed via `npm install`.

### pi-native packages

Edit `.config/pi-packages.txt` with pi-native packages. These are installed via `npm install` as well.

### Rebuilding

After modifying either file, rebuild the Docker image:

```bash
docker build -t pi-agent .
```

## Security Hardening Features

*   **Non-Root Execution**: A dedicated system user (`agentuser`) is created and used to run the application. If the agent is compromised, the attacker's access is limited to the context of this low-privilege user.
*   **Reduced Attack Surface**: By using a multi-stage build, we ensure that compilers, package managers (beyond what's needed), and other development utilities are not present in the final image, making it harder for an attacker to download or compile malicious tools.
*   **Immutable Dependency List**: Dependencies are externalized into `.config/dependencies.txt`, allowing for clear auditing of what is being installed.
*   **Minimal Final Image**: The runner stage only includes production dependencies, `fd`, and `ripgrep`—no build tools or development utilities.