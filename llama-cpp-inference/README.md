# 🪶 VisionPsy2 - llama.cpp inference

VisionPsy2 runs on **upstream** [llama.cpp](https://github.com/ggml-org/llama.cpp): a `qwen35` language
model with a `qwen3vl_merger` vision projector, used through `libmtmd`. `build.sh` clones the pinned
release (`b11938`, set in `scripts/config.sh`) and builds it. Nothing is patched.

| Model | Language model | Vision projector | GGUF repo |
|-------|----------------|------------------|-----------|
| VisionPsy2-490M | `VisionPsy2-490M-q4_k_m-imat.gguf` (244 MB) | `mmproj-VisionPsy2-490M-q8.gguf` (114 MB) | [qvac/VisionPsy2-490M-GGUF](https://huggingface.co/qvac/VisionPsy2-490M-GGUF) |
| VisionPsy2-850M | `VisionPsy2-850M-q4_k_m-imat.gguf` (464 MB) | `mmproj-VisionPsy2-850M-q8.gguf` (114 MB) | [qvac/VisionPsy2-850M-GGUF](https://huggingface.co/qvac/VisionPsy2-850M-GGUF) |

Other language-model quantizations in the same repos can be selected with `QUANT=` in every script
(accuracy of each build vs BF16 is in the GGUF model cards):

| `QUANT` | 490M | 850M |
|---------|-----:|-----:|
| `q4_k_m-imat` (default, recommended) | 244 MB | 464 MB |
| `q4_0` (legacy, used for the on-device latency numbers) | 268 MB | 501 MB |
| `iq4_xs-imat` | 271 MB | 504 MB |
| `iq4_nl-imat` | 276 MB | 516 MB |
| `q5_k_m` / `q5_k_m-imat` | 307 MB | 578 MB |
| `q8_0` | 429 MB | 812 MB |
| `bf16` | 802 MB | 1517 MB |
| `fp32` | 1597 MB | — |

## 1. Build

```bash
./scripts/build.sh                    # CUDA, CUDA_ARCH=90 (H100); use CUDA_ARCH=80 for A100, 89 for L40/4090
BACKEND=cpu ./scripts/build.sh        # CPU only
```

This builds `llama-mtmd-cli` and `llama-server` in `llama.cpp/build_{cuda,cpu}/bin/`. Use another
release with `LLAMA_CPP_TAG=...` (remove `llama.cpp/` first if it already exists), or an existing
checkout with `LLAMA_DIR=...`; in that case point `infer.sh` and `serve.sh` at its binaries with
`CLI=...` and `SERVER=...`. `llama-server` is built without its browser UI; the OpenAI-compatible API
used below is unaffected.

## 2. Download weights

```bash
./scripts/download.sh                 # -> models/850M/   (needs the `hf` CLI: pip install -U huggingface_hub)
MODEL=490M ./scripts/download.sh      # -> models/490M/
QUANT=q8_0 ./scripts/download.sh      # another quantization (then run infer.sh with the same QUANT)
```

## 3. Run

```bash
./scripts/infer.sh
MODEL=490M IMAGE=my.jpg PROMPT="What does the sign say?" ./scripts/infer.sh
BACKEND=cpu THREADS=16 ./scripts/infer.sh
SAMPLE=1 ./scripts/infer.sh           # temp 0.7 / top_p 0.8 / top_k 20 / presence_penalty 1.5
```

| Variable | Default | Meaning |
|----------|---------|---------|
| `MODEL` | `850M` | `850M` or `490M` |
| `QUANT` | `q4_k_m-imat` | language-model quantization (see table above) |
| `LM`, `MMPROJ` | `models/<MODEL>/...` | explicit GGUF paths |
| `IMAGE` / `PROMPT` | demo image / describe | input image (local path, or http(s) URL downloaded with `curl`) / prompt |
| `MAX_TOKENS` / `CTX` | `256` / `131072` | generation budget / context |
| `IMAGE_MIN_TOKENS` / `IMAGE_MAX_TOKENS` | `16` / `16384` | visual-token budget per image |
| `SAMPLE` | `0` | `1` = sample with `temp 0.7, top_p 0.8, top_k 20, presence_penalty 1.5` instead of greedy |
| `NGL` / `THREADS` | `99` (CUDA), `0` (CPU) / `8` | GPU layers / CPU threads |

Equivalent raw command:

```bash
llama-mtmd-cli -m models/850M/VisionPsy2-850M-q4_k_m-imat.gguf \
  --mmproj models/850M/mmproj-VisionPsy2-850M-q8.gguf \
  --image ../assets/demo.jpg -p "Please describe the image." \
  -n 256 -c 131072 --temp 0 --jinja -ngl 99 \
  --image-min-tokens 16 --image-max-tokens 16384
```

`--jinja` applies the chat template embedded in the GGUF, which runs the model in non-thinking mode.
The context and image-token settings are the ones used in the evaluation.

## 4. Server

```bash
./scripts/serve.sh                    # OpenAI-compatible llama-server on 127.0.0.1:8080
python ../vllm-inference/client.py --base-url http://localhost:8080/v1
```

`serve.sh` passes `--jinja --chat-template-kwargs '{"enable_thinking":false}'` and the same image-token
limits as `infer.sh`. It also reads `HOST` (127.0.0.1), `PORT` (8080), `API_KEY` (none), `CTX`, `NGL` and
`SERVE_ARGS` (extra `llama-server` arguments). The server listens on
localhost only by default. To reach it from another machine, set `HOST=0.0.0.0` and an `API_KEY`.
