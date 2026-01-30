# Running OpenLane locally (one-shot)

This repo includes a helper script to run OpenLane locally in one go using Docker.

## Prerequisites

- Docker installed and running
- A valid OpenLane design directory (containing `config.tcl` or `config.json`)
- An installed PDK (set `PDK_ROOT` and `PDK`)

## Quick start

```bash
export PDK_ROOT=/path/to/pdks
export PDK=sky130A

scripts/run_openlane_local.sh --design path/to/your/design
```

## Options

```bash
scripts/run_openlane_local.sh --design path/to/your/design \
  --config path/to/your/design/config.tcl \
  --tag my_run_tag \
  --pdk-root /path/to/pdks \
  --pdk sky130A \
  --image efabless/openlane:latest \
  --pull
```

## Dry run

```bash
scripts/run_openlane_local.sh --design path/to/your/design --dry-run
```

## Notes

- The script mounts the repository into the OpenLane container at `/work`.
- Output will land in your design's `runs/` directory under the selected tag.
