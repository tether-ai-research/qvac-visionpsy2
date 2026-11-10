# VisionPsy2 - shared settings for the vLLM scripts.
# Pick the model with MODEL=490M (default) or MODEL=850M, or point CKPT at a
# Hub repo id / local folder directly.
MODEL="${MODEL:-490M}"
case "${MODEL^^}" in
  490M) MODEL_NAME="VisionPsy2-490M" ;;
  850M) MODEL_NAME="VisionPsy2-850M" ;;
  *)
    echo "ERROR: MODEL must be 490M or 850M, got: $MODEL" >&2
    exit 1
    ;;
esac
MODEL_ID="qvac/$MODEL_NAME"
