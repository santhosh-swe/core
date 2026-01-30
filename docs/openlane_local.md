# Running Openlane core locally (one-shot)

This repo includes a helper script that brings up the Openlane core stack in one go
using Docker Compose. It handles copying a default config if needed, starts the
required services, and optionally verifies the `/livez` endpoint.

## Prerequisites

- Docker + Docker Compose
- `curl` (for the default health check)

## Quick start

```bash
scripts/run_openlane_local.sh
```

By default, the script copies `config/config-dev.example.yaml` to
`config/.config.yaml` if the file does not exist, then starts the compose stack
and checks `http://localhost:17608/livez`.

## Options

```bash
scripts/run_openlane_local.sh \
  --config config/.config.yaml \
  --config-template config/config-dev.example.yaml \
  --build
```

### Use the published image

```bash
scripts/run_openlane_local.sh --published
```

### Skip the health check

```bash
scripts/run_openlane_local.sh --no-check
```

### Dry run

```bash
scripts/run_openlane_local.sh --dry-run
```

## Notes

- The script starts the same compose stack as `task docker:core` in `Taskfile.yaml`.
- The API listens on `http://localhost:17608` by default.
