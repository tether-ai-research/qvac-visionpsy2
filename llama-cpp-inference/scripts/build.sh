#!/usr/bin/env bash
# Clone upstream llama.cpp at the pinned tag and build llama-mtmd-cli + llama-server.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=config.sh
source "$ROOT/scripts/config.sh"
LLAMA="${LLAMA_DIR:-$ROOT/llama.cpp}"

if [[ ! -d "$LLAMA/.git" ]]; then
  echo "Cloning $LLAMA_CPP_REPO @ $LLAMA_CPP_TAG -> $LLAMA"
  git clone --depth 1 --branch "$LLAMA_CPP_TAG" "$LLAMA_CPP_REPO" "$LLAMA"
else
  echo "Using existing checkout $LLAMA ($(git -C "$LLAMA" describe --tags --always 2>/dev/null))"
fi

BACKEND="${BACKEND:-cuda}"
case "${BACKEND,,}" in
  cuda|gpu)
    BACKEND=cuda
    BUILD="${BUILD_DIR:-$LLAMA/build_cuda}"
    CUDA_ARCH="${CUDA_ARCH:-90}"
    CMAKE_EXTRA=(-DGGML_CUDA=ON -DCMAKE_CUDA_ARCHITECTURES="$CUDA_ARCH")
    echo "Building llama.cpp -> $BUILD (CUDA_ARCH=$CUDA_ARCH)"
    ;;
  cpu)
    BACKEND=cpu
    BUILD="${BUILD_DIR:-$LLAMA/build_cpu}"
    CMAKE_EXTRA=(-DGGML_CUDA=OFF)
    echo "Building llama.cpp -> $BUILD (CPU)"
    ;;
  *)
    echo "ERROR: BACKEND must be cuda or cpu, got: $BACKEND" >&2
    exit 1
    ;;
esac

rm -rf "${BUILD:?}"
# The server's prebuilt web UI is fetched by build number, which a shallow clone reports
# as b1, so the download fails. The scripts only use the OpenAI-compatible API.
cmake -S "$LLAMA" -B "$BUILD" -DCMAKE_BUILD_TYPE=Release \
  "${CMAKE_EXTRA[@]}" \
  -DLLAMA_CURL=OFF \
  -DLLAMA_USE_PREBUILT_UI=OFF \
  -DLLAMA_BUILD_TESTS=OFF
cmake --build "$BUILD" --target llama-mtmd-cli llama-server -j"$(nproc 2>/dev/null || echo 4)"
echo "Done: $BUILD/bin/llama-mtmd-cli, $BUILD/bin/llama-server"
