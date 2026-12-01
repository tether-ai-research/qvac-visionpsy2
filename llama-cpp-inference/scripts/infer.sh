#!/usr/bin/env bash
# VisionPsy2 - one-shot image+prompt inference with llama-mtmd-cli.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
# shellcheck source=config.sh
source "$ROOT/scripts/config.sh"

BACKEND="${BACKEND:-cuda}"
case "${BACKEND,,}" in
  cuda|gpu) BACKEND=cuda; DEFAULT_BIN="./llama.cpp/build_cuda/bin"; DEFAULT_NGL=99 ;;
  cpu)      BACKEND=cpu;  DEFAULT_BIN="./llama.cpp/build_cpu/bin";  DEFAULT_NGL=0 ;;
  *)
    echo "ERROR: BACKEND must be cuda or cpu, got: $BACKEND" >&2
    exit 1
    ;;
esac

CLI="${CLI:-$DEFAULT_BIN/llama-mtmd-cli}"
LM="${LM:-$MODEL_DIR/$LM_FILE}"
MMPROJ="${MMPROJ:-$MODEL_DIR/$MMPROJ_FILE}"
IMAGE="${IMAGE:-../assets/demo.jpg}"
PROMPT="${PROMPT:-Please describe the image.}"
MAX_TOKENS="${MAX_TOKENS:-256}"
NGL="${NGL:-$DEFAULT_NGL}"
THREADS="${THREADS:-8}"
CTX="${CTX:-131072}"
SAMPLE="${SAMPLE:-0}"

SAMPLING=(--temp 0)
[[ "$SAMPLE" == "1" ]] && SAMPLING=(--temp 0.7 --top-p 0.8 --top-k 20 --presence-penalty 1.5)

die() { echo "ERROR: $*" >&2; exit 1; }

[[ -x "$CLI" ]]    || die "llama-mtmd-cli not found - run BACKEND=$BACKEND ./scripts/build.sh first"
[[ -f "$LM" ]]     || die "LM weights missing: $LM (run MODEL=$MODEL ./scripts/download.sh)"
[[ -f "$MMPROJ" ]] || die "mmproj weights missing: $MMPROJ (run MODEL=$MODEL ./scripts/download.sh)"
[[ "$IMAGE" == http://* || "$IMAGE" == https://* || -f "$IMAGE" ]] || die "image missing: $IMAGE"

export LD_LIBRARY_PATH="$(dirname "$CLI")${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

echo "==== $MODEL_NAME - llama.cpp infer ===="
echo "  CLI:      $CLI ($BACKEND)"
echo "  LM:       $LM"
echo "  mmproj:   $MMPROJ"
echo "  image:    $IMAGE"
echo "  prompt:   $PROMPT"
echo "  ngl: $NGL   threads: $THREADS   ctx: $CTX   max_tokens: $MAX_TOKENS   sample: $SAMPLE"
echo "================================="

STDERR_FILE=$(mktemp)
STDOUT_FILE=$(mktemp)
IMAGE_TMP=$(mktemp)
trap 'rm -f "$STDERR_FILE" "$STDOUT_FILE" "$IMAGE_TMP"' EXIT

# llama-mtmd-cli only reads local files, so http(s) images are downloaded first.
IMAGE_FILE="$IMAGE"
if [[ "$IMAGE" == http://* || "$IMAGE" == https://* ]]; then
  command -v curl >/dev/null || die "curl not found - needed to download $IMAGE"
  curl -fsSL "$IMAGE" -o "$IMAGE_TMP" || die "could not download image: $IMAGE"
  IMAGE_FILE="$IMAGE_TMP"
fi

# --jinja uses the chat template embedded in the GGUF (non-thinking by default).
set +e
"$CLI" \
  -m "$LM" \
  --mmproj "$MMPROJ" \
  --image "$IMAGE_FILE" \
  -p "$PROMPT" \
  -n "$MAX_TOKENS" \
  "${SAMPLING[@]}" \
  -t "$THREADS" \
  -c "$CTX" \
  --image-min-tokens "$IMAGE_MIN_TOKENS" \
  --image-max-tokens "$IMAGE_MAX_TOKENS" \
  --jinja \
  -ngl "$NGL" \
  >"$STDOUT_FILE" 2>"$STDERR_FILE"
RC=$?
set -e

TEXT=$(sed -E 's/\x1b\[[0-9;?]*[A-Za-z]//g' "$STDOUT_FILE" \
  | sed -e 's/\[end of text\].*$//' -e 's/<|im_end|>.*$//' \
  | tr -d '\r' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')

echo
echo "---- model output ----"
echo "$TEXT"
echo "----------------------"

if [[ $RC -ne 0 ]]; then
  tail -40 "$STDERR_FILE" >&2
  die "llama-mtmd-cli failed (exit=$RC)"
fi
