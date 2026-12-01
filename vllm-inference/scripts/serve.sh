#!/usr/bin/env bash
# VisionPsy2 - OpenAI-compatible vLLM server. Query it with client.py.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=config.sh
source "$ROOT/scripts/config.sh"

CKPT="${CKPT:-$MODEL_ID}"
HOST="${HOST:-127.0.0.1}"    # set HOST=0.0.0.0 to accept connections from other machines
PORT="${PORT:-8000}"
API_KEY="${API_KEY:-}"       # optional: require this bearer token on every request
MAX_MODEL_LEN="${MAX_MODEL_LEN:-131072}"
GPU_MEM_UTIL="${GPU_MEM_UTIL:-0.90}"
LIMIT_MM_IMAGE="${LIMIT_MM_IMAGE-4}"     # images per request; empty = no limit (benchmarks with many images)
SERVE_ARGS="${SERVE_ARGS:-}"              # extra vllm serve arguments, e.g. "--enforce-eager"

die() { echo "ERROR: $*" >&2; exit 1; }

command -v vllm >/dev/null || die "vllm not found - run ./scripts/setup.sh and activate the venv"
if [[ -d "$CKPT" ]]; then
  [[ -f "$CKPT/config.json" ]] || die "checkpoint dir has no config.json: $CKPT"
fi

EXTRA_ARGS=()
[[ -n "$API_KEY" ]] && EXTRA_ARGS+=(--api-key "$API_KEY")
[[ -n "$LIMIT_MM_IMAGE" ]] && EXTRA_ARGS+=(--limit-mm-per-prompt "{\"image\": ${LIMIT_MM_IMAGE}, \"video\": 0}")
# shellcheck disable=SC2206
[[ -n "$SERVE_ARGS" ]] && EXTRA_ARGS+=($SERVE_ARGS)

echo "==== $MODEL_NAME - vLLM serve ($HOST:$PORT) ===="

exec vllm serve "$CKPT" \
    --served-model-name "$MODEL_NAME" \
    --max-model-len "$MAX_MODEL_LEN" \
    --reasoning-parser qwen3 \
    --host "$HOST" --port "$PORT" \
    --gpu-memory-utilization "$GPU_MEM_UTIL" \
    ${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"}
