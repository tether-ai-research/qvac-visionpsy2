#!/usr/bin/env bash
# VisionPsy2 - OpenAI-compatible llama-server (non-thinking mode).
# Query it with ../vllm-inference/client.py --base-url http://localhost:8080/v1
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
# shellcheck source=config.sh
source "$ROOT/scripts/config.sh"

BACKEND="${BACKEND:-cuda}"
case "${BACKEND,,}" in
  cuda|gpu) DEFAULT_BIN="./llama.cpp/build_cuda/bin"; DEFAULT_NGL=99 ;;
  cpu)      DEFAULT_BIN="./llama.cpp/build_cpu/bin";  DEFAULT_NGL=0 ;;
  *) echo "ERROR: BACKEND must be cuda or cpu, got: $BACKEND" >&2; exit 1 ;;
esac

SERVER="${SERVER:-$DEFAULT_BIN/llama-server}"
LM="${LM:-$MODEL_DIR/$LM_FILE}"
MMPROJ="${MMPROJ:-$MODEL_DIR/$MMPROJ_FILE}"
HOST="${HOST:-127.0.0.1}"    # set HOST=0.0.0.0 to accept connections from other machines
PORT="${PORT:-8080}"
API_KEY="${API_KEY:-}"       # optional: require this bearer token on every request
CTX="${CTX:-131072}"
NGL="${NGL:-$DEFAULT_NGL}"
SERVE_ARGS="${SERVE_ARGS:-}"    # extra llama-server arguments, e.g. "-np 4"

die() { echo "ERROR: $*" >&2; exit 1; }

[[ -x "$SERVER" ]] || die "llama-server not found - run BACKEND=$BACKEND ./scripts/build.sh first"
[[ -f "$LM" ]]     || die "LM weights missing: $LM (run MODEL=$MODEL ./scripts/download.sh)"
[[ -f "$MMPROJ" ]] || die "mmproj weights missing: $MMPROJ (run MODEL=$MODEL ./scripts/download.sh)"

export LD_LIBRARY_PATH="$(dirname "$SERVER")${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

EXTRA_ARGS=()
[[ -n "$API_KEY" ]] && EXTRA_ARGS+=(--api-key "$API_KEY")
# shellcheck disable=SC2206
[[ -n "$SERVE_ARGS" ]] && EXTRA_ARGS+=($SERVE_ARGS)

echo "==== $MODEL_NAME - llama-server ($HOST:$PORT) ===="

exec "$SERVER" \
  -m "$LM" \
  --mmproj "$MMPROJ" \
  --alias "$MODEL_NAME" \
  -c "$CTX" \
  -ngl "$NGL" \
  --image-min-tokens "$IMAGE_MIN_TOKENS" \
  --image-max-tokens "$IMAGE_MAX_TOKENS" \
  --jinja \
  --chat-template-kwargs '{"enable_thinking":false}' \
  --host "$HOST" --port "$PORT" \
  ${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"}
