# VisionPsy2 - shared settings for the llama.cpp scripts.
# Pick the model with MODEL=850M (default) or MODEL=490M.
MODEL="${MODEL:-850M}"
case "${MODEL^^}" in
  490M) MODEL_NAME="VisionPsy2-490M" ;;
  850M) MODEL_NAME="VisionPsy2-850M" ;;
  *)
    echo "ERROR: MODEL must be 490M or 850M, got: $MODEL" >&2
    exit 1
    ;;
esac
GGUF_REPO="qvac/${MODEL_NAME}-GGUF"
MODEL_DIR="${MODEL_DIR:-models/${MODEL^^}}"
# Language-model quantization. Available in the GGUF repos: q4_k_m-imat (default), q4_0,
# iq4_xs-imat, iq4_nl-imat, q5_k_m, q5_k_m-imat, q8_0, bf16, fp32 (490M only).
QUANT="${QUANT:-q4_k_m-imat}"
LM_FILE="${MODEL_NAME}-${QUANT}.gguf"
MMPROJ_FILE="mmproj-${MODEL_NAME}-q8.gguf"
# Visual-token budget per image used in the evaluation.
IMAGE_MIN_TOKENS="${IMAGE_MIN_TOKENS:-64}"
IMAGE_MAX_TOKENS="${IMAGE_MAX_TOKENS:-16384}"

# Upstream llama.cpp release the scripts were tested with. Qwen3.5 (qwen35 LM
# + qwen3vl_merger mmproj) is supported upstream; no patches are needed.
LLAMA_CPP_REPO="${LLAMA_CPP_REPO:-https://github.com/ggml-org/llama.cpp}"
LLAMA_CPP_TAG="${LLAMA_CPP_TAG:-b11938}"
