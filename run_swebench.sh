#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load .env file
if [[ -f "$SCRIPT_DIR/.env" ]]; then
    set -a
    source "$SCRIPT_DIR/.env"
    set +a
else
    echo "Error: .env file not found at $SCRIPT_DIR/.env"
    exit 1
fi

# Read from .env variables (CLI args can still override)
API_BASE="${NVIDIA_BASE_URL:-}"
API_KEY="${NVAPI_KEY:-}"
MODEL="${MODEL_ANTHROPIC:-anthropic/claude-opus-4-5-20250929}"
SPLIT="test"
WORKERS=1
SLICE="0:1"
OUTPUT="results/"

usage() {
    cat <<EOF
Usage: $0 [OPTIONS]

Run mini-swe-agent on SWE-bench Verified.

Loads NVAPI_KEY, MODEL_ANTHROPIC, and NVIDIA_BASE_URL from .env file.
CLI options override .env values.

Options:
  --api-base URL       Override NVIDIA_BASE_URL from .env
  --api-key KEY        Override NVAPI_KEY from .env
  --model NAME         Override MODEL_ANTHROPIC from .env (default: anthropic/claude-opus-4-5-20250929)
  --split SPLIT        Dataset split: test, dev (default: $SPLIT)
  --workers N          Parallel workers (default: $WORKERS)
  --slice START:END    Instance slice, e.g. 0:5 (default: all)
  --output DIR         Output directory (default: $OUTPUT)
  -h, --help           Show this help message
EOF
    exit 0
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --api-base)  API_BASE="$2"; shift 2 ;;
        --api-key)   API_KEY="$2"; shift 2 ;;
        --model)     MODEL="$2"; shift 2 ;;
        --split)     SPLIT="$2"; shift 2 ;;
        --workers)   WORKERS="$2"; shift 2 ;;
        --slice)     SLICE="$2"; shift 2 ;;
        --output)    OUTPUT="$2"; shift 2 ;;
        -h|--help)   usage ;;
        *) echo "Unknown option: $1"; usage ;;
    esac
done

if [[ -z "$API_BASE" ]]; then
    echo "Error: NVIDIA_BASE_URL not set in .env and --api-base not provided"
    exit 1
fi

if [[ -z "$API_KEY" ]]; then
    echo "Error: NVAPI_KEY not set in .env and --api-key not provided"
    exit 1
fi

# Install mini-swe-agent if not already available
if ! python -c "import minisweagent" 2>/dev/null; then
    echo "Installing mini-swe-agent..."
    pip install -e "$SCRIPT_DIR"
fi

# Build the command
# Pass api_base and api_key directly through model_kwargs so litellm routes correctly
CMD=(
    python -m minisweagent.run.benchmarks.swebench
    --subset verified
    --split "$SPLIT"
    -m "$MODEL"
    -w "$WORKERS"
    -o "$OUTPUT"
    --environment-class docker
    --redo-existing
    -c swebench.yaml
    -c "model.model_kwargs.api_base=$API_BASE"
    -c "model.model_kwargs.api_key=$API_KEY"
    -c "model.litellm_model_registry=$SCRIPT_DIR/model_registry.json"
    -c "agent.step_limit=300"
    -c "agent.cost_limit=3"
)

if [[ -n "$SLICE" ]]; then
    CMD+=(--slice "$SLICE")
fi

echo "Running: ${CMD[*]}"
exec "${CMD[@]}"
