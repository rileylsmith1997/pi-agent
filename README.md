# pi-pipeline Usage Guide

> A guide for teams using the pi-coding-agent to automate software engineering tasks.

## What is pi-pipeline?

The pi-pipeline is a Dockerized tool that runs the [pi-coding-agent](https://github.com/mariozechner/pi-coding-agent) -- an AI-powered coding assistant -- as part of your CI/CD or local development workflows. It connects to a local large language model (via LMStudio) to perform tasks like code review, refactoring, and documentation.

This guide covers how the image is built, how to run it, and how to use it in basic pipeline integrations.

---

## Prerequisites

- [Docker](https://docs.docker.com/get-docker/) installed and running
- A local LMStudio server running on your machine (port `1234`)
- An API key for your LMStudio instance (obtain from your infrastructure team)

---

## Quick Start

### 1. Build the Image

```bash
docker build -t pi-agent .
```

This creates a Docker image optimized for running the pi-coding-agent.

### 2. Run the Container

```bash
docker run --rm -it \
  --network host \
  -e LM_STUDIO_TOKEN=your-api-key \
  pi-agent --path ./src
```

**Important flags:**
- `--network host` -- Required so the container can reach your local LMStudio server
- `-e LM_STUDIO_TOKEN=...` -- Passes your LMStudio API key to the container

---

## How the Image is Built

The Docker image uses a **multi-stage build** to keep the final image small and secure.

### Stage 1: Builder

- Installs all Node.js dependencies from `.config/dependencies.txt` and `.config/pi-packages.txt`
- Copies configuration files (`.pi-config/` and `.config/`) into the image
- Compiles any native modules

### Stage 2: Runner

- Starts from a minimal `node:22-alpine` image
- Copies only the installed `node_modules` (not the source code)
- Creates a dedicated non-root user (`agentuser`) for security
- Copies configuration files to expected locations
- Drops all unnecessary permissions

### Security Features

- Runs as a non-root user
- Excludes build tools from the final image
- No hardcoded secrets or API keys

---

## Configuration

### LMStudio Configuration

The file `.pi-config/lmstudio.json` points to your local LMStudio instance. Update the `url` field if your server runs on a different port:

```json
{
  "url": "http://127.0.0.1:12234",
  "model": "qwen/qwen3-4b-2507"
}
```

### MCP Servers

The file `.config/.mcp.json` configures MCP (Model Context Protocol) servers that extend the agent's capabilities. The default configuration includes:

- **chrome-devtools** -- Browser automation
- **microsoft-learn** -- Microsoft documentation access

### Adding Dependencies

| Type | File | Example |
|------|------|---------|
| npm packages | `.config/dependencies.txt` | `lodash@1.0.0` |
| pi-native packages | `.config/pi-packages.txt` | `pi-lmstudio@0.1.0` |

After modifying either file, rebuild the image:

```bash
docker build -t pi-agent .
```

---

## Running in Pipeline Integrations

### Local Development

```bash
docker run --rm -it --network host -e LM_STUDIO_TOKEN=your-api-key pi-agent --path ./src
```

### CI/CD (GitHub Actions Example)

```yaml
jobs:
  code-review:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Build pi-agent image
        run: docker build -t pi-agent .

      - name: Run pi-agent
        run: |
          docker run --network host \
            -e LM_STUDIO_TOKEN=${{ secrets.LM_STUDIO_TOKEN }} \
            -v .:/app pi-agent --path ./src
```

### Git Hook Integration

For pre-commit code reviews, add a `.git/hooks/pre-commit` script:

```bash
#!/bin/bash
docker run --rm --network host -e LM_STUDIO_TOKEN=your-api-key pi-agent --path .
```

Make it executable with `chmod +x .git/hooks/pre-commit`.

---

## Troubleshooting

### "Cannot connect to LMStudio"

Ensure LMStudio is running locally and accessible on port `12234`. Verify with:

```bash
curl http://127.0.0.1:12234/v1/models
```

### "Permission denied" errors

Run the container as a user with access to the target directory:

```bash
docker run --rm -it --network host -v $(pwd):/app -e LM_STUDIO_TOKEN=your-api-key pi-agent --path /app
```

### "API key rejected"

Verify your LM_STUDIO_TOKEN is valid by testing the connection:

```bash
curl -H "Authorization: Bearer your-api-key" \
     http://127.0.0.1:12234/v1/chat/completions \
     -d '{"model":"qwen3-4b","messages":[],"max_tokens":0}'
```

---

## Need Help?

- Contact your infrastructure team for LMStudio credentials
- Check the [pi-coding-agent repository](https://github.com/mariozechner/pi-coding-agent) for upstream issues
- Review the [Dockerfile](./Dockerfile) for build details
