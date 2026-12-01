#!/usr/bin/env bash
# Create a virtualenv with vLLM. VisionPsy2 is a stock Qwen3.5 checkpoint, so no
# plugin is needed: any vLLM release with Qwen3.5 support works.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

VENV="${VENV:-$ROOT/.venv}"
PYTHON="${PYTHON:-python3}"
VLLM_VERSION="${VLLM_VERSION:-0.25.1}"
# transformers is pinned: newer releases break Qwen3-VL image processing in vLLM 0.25.1
# ("Found 1 <|image_pad|> tokens in the text but no images were passed" at startup).
TRANSFORMERS_VERSION="${TRANSFORMERS_VERSION:-5.14.1}"
# Default PyPI wheels target the newest CUDA toolkit (CUDA 13 drivers). On machines with a
# CUDA 12 driver set CUDA=cu129: vLLM's +cu129 release wheel and the cu129 PyTorch index.
CUDA="${CUDA:-}"
PIP_ARGS=()
if [[ "$CUDA" == cu129 ]]; then
  VLLM_PACKAGE="${VLLM_PACKAGE:-https://github.com/vllm-project/vllm/releases/download/v$VLLM_VERSION/vllm-$VLLM_VERSION+cu129-cp38-abi3-manylinux_2_28_x86_64.whl}"
  PIP_ARGS=(--extra-index-url https://download.pytorch.org/whl/cu129)
fi
VLLM_PACKAGE="${VLLM_PACKAGE:-vllm==$VLLM_VERSION}"

echo "Setting up VisionPsy2 vLLM runtime -> $VENV ($VLLM_PACKAGE)"
"$PYTHON" -m venv "$VENV"
# shellcheck disable=SC1091
source "$VENV/bin/activate"
pip install --upgrade pip
pip install ${PIP_ARGS[@]+"${PIP_ARGS[@]}"} "$VLLM_PACKAGE" "transformers==$TRANSFORMERS_VERSION" openai
if [[ "$CUDA" == cu129 ]]; then
  # the PyPI torchcodec wheel is a CUDA 13 build
  pip install --force-reinstall --no-deps --index-url https://download.pytorch.org/whl/cu129 torchcodec
fi
echo "Done. Activate with: source $VENV/bin/activate"
