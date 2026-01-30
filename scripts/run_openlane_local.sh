#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Run the Openlane core stack locally in one go using Docker Compose.

Usage:
  scripts/run_openlane_local.sh [options]

Options:
  --config <path>         Path to the core config file (default: config/.config.yaml).
  --config-template <path>
                          Template config to copy when --config is missing
                          (default: config/config-dev.example.yaml).
  --published             Use the published API image instead of building locally.
  --build                 Force a rebuild of local images before starting.
  --no-check              Skip the /livez health check after startup.
  --check-url <url>       Override the health check URL (default: http://localhost:17608/livez).
  --check-timeout <secs>  Health check timeout in seconds (default: 60).
  --dry-run               Print the docker compose command without running it.
  --help                  Show this message.
USAGE
}

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_PATH="$REPO_ROOT/config/.config.yaml"
CONFIG_TEMPLATE="$REPO_ROOT/config/config-dev.example.yaml"
USE_PUBLISHED=false
FORCE_BUILD=false
CHECK_HEALTH=true
CHECK_URL="http://localhost:17608/livez"
CHECK_TIMEOUT=60
DRY_RUN=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --config)
      CONFIG_PATH="$2"
      shift 2
      ;;
    --config-template)
      CONFIG_TEMPLATE="$2"
      shift 2
      ;;
    --published)
      USE_PUBLISHED=true
      shift
      ;;
    --build)
      FORCE_BUILD=true
      shift
      ;;
    --no-check)
      CHECK_HEALTH=false
      shift
      ;;
    --check-url)
      CHECK_URL="$2"
      shift 2
      ;;
    --check-timeout)
      CHECK_TIMEOUT="$2"
      shift 2
      ;;
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage
      exit 1
      ;;
  esac
done

if [[ "$DRY_RUN" == false ]]; then
  if ! command -v docker >/dev/null 2>&1; then
    echo "Docker is required but was not found in PATH." >&2
    exit 1
  fi
fi

if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
  DOCKER_COMPOSE=(docker compose)
elif command -v docker-compose >/dev/null 2>&1; then
  DOCKER_COMPOSE=(docker-compose)
elif [[ "$DRY_RUN" == true ]]; then
  DOCKER_COMPOSE=(docker compose)
else
  echo "Docker Compose is required but was not found." >&2
  exit 1
fi

if [[ ! -f "$CONFIG_PATH" ]]; then
  if [[ ! -f "$CONFIG_TEMPLATE" ]]; then
    echo "Config template not found: $CONFIG_TEMPLATE" >&2
    exit 1
  fi
  echo "Config file not found at $CONFIG_PATH. Copying from $CONFIG_TEMPLATE."
  cp "$CONFIG_TEMPLATE" "$CONFIG_PATH"
fi

COMPOSE_FILES=(
  "docker/docker-compose-redis.yml"
  "docker/docker-compose-fga.yml"
  "docker/docker-compose-riverboat.yml"
)

if [[ "$USE_PUBLISHED" == true ]]; then
  COMPOSE_FILES+=("docker/docker-compose-published.yml")
else
  COMPOSE_FILES+=("docker/docker-compose.yml")
fi

COMPOSE_ARGS=()
for file in "${COMPOSE_FILES[@]}"; do
  COMPOSE_ARGS+=( -f "$file" )
done

UP_ARGS=(up -d)
if [[ "$FORCE_BUILD" == true && "$USE_PUBLISHED" == false ]]; then
  UP_ARGS+=( --build )
fi

if [[ "$DRY_RUN" == true ]]; then
  echo "Dry run enabled. Docker Compose command:"
  printf '%q ' "${DOCKER_COMPOSE[@]}" "${COMPOSE_ARGS[@]}" "${UP_ARGS[@]}"
  echo
  exit 0
fi

(
  cd "$REPO_ROOT"
  echo "Starting Openlane core stack..."
  "${DOCKER_COMPOSE[@]}" "${COMPOSE_ARGS[@]}" "${UP_ARGS[@]}"
)

if [[ "$CHECK_HEALTH" == true ]]; then
  if ! command -v curl >/dev/null 2>&1; then
    echo "curl is required to run the health check." >&2
    exit 1
  fi

  echo "Waiting for $CHECK_URL (timeout: ${CHECK_TIMEOUT}s)..."
  start_time=$(date +%s)
  while true; do
    if curl --fail --silent "$CHECK_URL" >/dev/null; then
      echo "Openlane is live at $CHECK_URL"
      break
    fi

    now=$(date +%s)
    elapsed=$((now - start_time))
    if (( elapsed >= CHECK_TIMEOUT )); then
      echo "Timed out waiting for $CHECK_URL" >&2
      exit 1
    fi

    sleep 2
  done
fi
