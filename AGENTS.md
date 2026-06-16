# pi-pipeline

## Architecture
- **Runtime**: Node.js 20 Alpine, multi-stage build (builder → runner).
- **Process**: Runs `npx @mariozechner/pi-coding-agent` as a non-root user (`agentuser`).
- **Config**: `.pi-config/settings.json` (pi-lmstudio), `.config/.mcp.json` (MCP servers).

## Build
```bash
docker build -t pi-agent .
```

## Run
```bash
docker run --rm -it --network host pi-agent --path ./src
```

**Critical networking**: Always use `--network host` so the agent can reach services on the host (e.g., LMStudio on port 12234).

## LMStudio Integration
- **Config**: `.pi-config/lmstudio.json`
- **Authentication**: Set the `LM_STUDIO_API_KEY` environment variable when running the container:
  ```bash
  docker run --rm -it --network host -e LM_STUDIO_API_KEY=your-api-key pi-agent --path ./src
  ```
  Contact your infrastructure team to obtain valid credentials. Do not hardcode API keys in documentation or source control.
- **URL**: `http://127.0.0.1:12234` (with `--network host`)

## Dependency Management
- **npm packages**: `.config/dependencies.txt`
- **pi-native packages**: `.config/pi-packages.txt`
- Add to the relevant file, then rebuild the Docker image.