#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Run OpenLane locally in one shot using Docker.

Usage:
  scripts/run_openlane_local.sh --design <design_dir> [options]

Options:
  --design <path>        Path to the OpenLane design directory (required).
  --config <path>        Path to a config.tcl or config.json (optional).
  --tag <name>           Run tag name (default: local_run_<timestamp>).
  --pdk-root <path>      PDK root directory (defaults to $PDK_ROOT).
  --pdk <name>           PDK name (defaults to $PDK).
  --image <name>         OpenLane Docker image (default: efabless/openlane:latest).
  --pull                 Pull the Docker image before running.
  --dry-run              Print the Docker command and exit without running it.
  --help                 Show this message.

Environment variables:
  PDK_ROOT and PDK are required unless provided via --pdk-root/--pdk.
USAGE
}

DESIGN_DIR=""
CONFIG_PATH=""
TAG="local_run_$(date +%Y%m%d_%H%M%S)"
PDK_ROOT_ARG=""
PDK_ARG=""
IMAGE="efabless/openlane:latest"
PULL_IMAGE=false
DRY_RUN=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --design)
      DESIGN_DIR="$2"
      shift 2
      ;;
    --config)
      CONFIG_PATH="$2"
      shift 2
      ;;
    --tag)
      TAG="$2"
      shift 2
      ;;
    --pdk-root)
      PDK_ROOT_ARG="$2"
      shift 2
      ;;
    --pdk)
      PDK_ARG="$2"
      shift 2
      ;;
    --image)
      IMAGE="$2"
      shift 2
      ;;
    --pull)
      PULL_IMAGE=true
      shift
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

if [[ -z "$DESIGN_DIR" ]]; then
  echo "--design is required." >&2
  usage
  exit 1
fi

if [[ "$DRY_RUN" == false ]]; then
  if ! command -v docker >/dev/null 2>&1; then
    echo "Docker is required but was not found in PATH." >&2
    exit 1
  fi
fi

if [[ -n "$PDK_ROOT_ARG" ]]; then
  export PDK_ROOT="$PDK_ROOT_ARG"
fi

if [[ -n "$PDK_ARG" ]]; then
  export PDK="$PDK_ARG"
fi

if [[ -z "${PDK_ROOT:-}" || -z "${PDK:-}" ]]; then
  echo "PDK_ROOT and PDK must be set (or provided via --pdk-root/--pdk)." >&2
  exit 1
fi

if [[ ! -d "$PDK_ROOT" ]]; then
  echo "PDK_ROOT does not exist: $PDK_ROOT" >&2
  exit 1
fi

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DESIGN_PATH="$DESIGN_DIR"

if [[ ! -d "$DESIGN_PATH" ]]; then
  echo "Design directory not found: $DESIGN_PATH" >&2
  exit 1
fi

if [[ -n "$CONFIG_PATH" && ! -f "$CONFIG_PATH" ]]; then
  echo "Config file not found: $CONFIG_PATH" >&2
  exit 1
fi

if [[ "$PULL_IMAGE" == true ]]; then
  docker pull "$IMAGE"
fi

DOCKER_ARGS=(
  --rm
  -v "$REPO_ROOT:/work"
  -v "$PDK_ROOT:$PDK_ROOT"
  -e PDK_ROOT
  -e PDK
  -w /work
)

OPENLANE_CMD=(/openlane/flow.tcl -design "$DESIGN_PATH" -tag "$TAG")

if [[ -n "$CONFIG_PATH" ]]; then
  OPENLANE_CMD+=( -config "$CONFIG_PATH" )
fi

echo "Running OpenLane with image: $IMAGE"
echo "Design: $DESIGN_PATH"
echo "Tag: $TAG"

if [[ "$DRY_RUN" == true ]]; then
  echo "Dry run enabled. Docker command:"
  printf 'docker run'
  printf ' %q' "${DOCKER_ARGS[@]}" "$IMAGE" "${OPENLANE_CMD[@]}"
  echo
  exit 0
fi

set -x
# shellcheck disable=SC2068
exec docker run ${DOCKER_ARGS[@]} "$IMAGE" "${OPENLANE_CMD[@]}"
