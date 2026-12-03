#!/usr/bin/env bash
# Download the GGUF pair (language model at QUANT, default q4_k_m-imat, + Q8_0 mmproj) for MODEL=490M|850M.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
# shellcheck source=config.sh
source "$ROOT/scripts/config.sh"

command -v hf >/dev/null || { echo "ERROR: 'hf' CLI not found - pip install -U huggingface_hub" >&2; exit 1; }

echo "Downloading $GGUF_REPO -> $MODEL_DIR"
hf download "$GGUF_REPO" "$LM_FILE" "$MMPROJ_FILE" --local-dir "$MODEL_DIR"
for f in "$LM_FILE" "$MMPROJ_FILE"; do
  [[ -s "$MODEL_DIR/$f" ]] || { echo "ERROR: $MODEL_DIR/$f was not downloaded (check QUANT=$QUANT and Hub access)" >&2; exit 1; }
done
ls -lh "$MODEL_DIR"/*.gguf
