#!/usr/bin/env bash
# Evaluate VisionPsy2 on the 25 model-card benchmarks (see eval/README.md), e.g.
#   eval/run_eval.sh --model VisionPsy2-850M --backend vllm
#   eval/run_eval.sh --model VisionPsy2-490M --backend llama.cpp --quant q4_k_m-imat
# Arguments are passed to visionpsy2-eval (eval/run_eval.sh --help lists them).
set -euo pipefail
EVAL_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(dirname "$EVAL_DIR")"
PY="${VP2_PYTHON:-$ROOT/vllm-inference/.venv/bin/python}"
if ! "$PY" -c "import vp2eval" 2>/dev/null; then
  echo "The evaluation package is not installed for $PY." >&2
  echo "Run: vllm-inference/.venv/bin/pip install \".[eval]\"   (from the repository root, see eval/README.md)" >&2
  exit 1
fi
exec "$PY" -m vp2eval.run \
  --config "$EVAL_DIR/models.json" \
  --inference-repo "$ROOT" \
  --reference "expected=$EVAL_DIR/expected_results.json" \
  --reference "model_card=$EVAL_DIR/model_card_scores.json" \
  --work-dir "$EVAL_DIR/results" \
  "$@"
