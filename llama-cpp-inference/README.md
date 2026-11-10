# 🪶 VisionPsy2 - llama.cpp inference

VisionPsy2 runs on **upstream** [llama.cpp](https://github.com/ggml-org/llama.cpp): a `qwen35` language
model with a `qwen3vl_merger` vision projector, used through `libmtmd`. `build.sh` clones the pinned
release (`b11938`, set in `scripts/config.sh`) and builds it. Nothing is patched.

| Model | Language model | Vision projector | GGUF repo |
|-------|----------------|------------------|-----------|
| VisionPsy2-490M | `VisionPsy2-490M-q4_0.gguf` (268 MB) | `mmproj-VisionPsy2-490M-q8.gguf` (116 MB) | [qvac/VisionPsy2-490M-GGUF](https://huggingface.co/qvac/VisionPsy2-490M-GGUF) |
| VisionPsy2-850M | `VisionPsy2-850M-q4_0.gguf` (501 MB) | `mmproj-VisionPsy2-850M-q8.gguf` (114 MB) | [qvac/VisionPsy2-850M-GGUF](https://huggingface.co/qvac/VisionPsy2-850M-GGUF) |

Other language-model quantizations in the same repos can be selected with `QUANT=` in every script:

| `QUANT` | 490M | 850M |
|---------|-----:|-----:|
| `q4_k_m-imat` | 244 MB | 464 MB |
| `q4_0` (default) | 268 MB | 501 MB |
| `iq4_xs-imat` | 271 MB | 504 MB |
| `iq4_nl-imat` | 276 MB | 516 MB |
| `q5_k_m` / `q5_k_m-imat` | 307 MB | 578 MB |
| `q8_0` | 429 MB | 812 MB |
| `bf16` | 802 MB | 1517 MB |
| `fp32` | 1597 MB | 3021 MB |

## 1. Build

```bash
./scripts/build.sh                    # CUDA, CUDA_ARCH=90 (H100); use CUDA_ARCH=80 for A100, 89 for L40/4090
BACKEND=cpu ./scripts/build.sh        # CPU only
```

This builds `llama-mtmd-cli` and `llama-server` in `llama.cpp/build_{cuda,cpu}/bin/`. Use another
release with `LLAMA_CPP_TAG=...`, or an existing checkout with `LLAMA_DIR=...`.

## 2. Download weights

```bash
./scripts/download.sh                 # -> models/490M/   (needs the `hf` CLI: pip install -U huggingface_hub)
MODEL=850M ./scripts/download.sh      # -> models/850M/
QUANT=q8_0 ./scripts/download.sh      # another quantization (then run infer.sh with the same QUANT)
```

## 3. Run

```bash
./scripts/infer.sh
MODEL=850M IMAGE=my.jpg PROMPT="What does the sign say?" ./scripts/infer.sh
BACKEND=cpu THREADS=16 ./scripts/infer.sh
TEMP=0.7 ./scripts/infer.sh
```

| Variable | Default | Meaning |
|----------|---------|---------|
| `MODEL` | `490M` | `490M` or `850M` |
| `QUANT` | `q4_0` | language-model quantization (see table above) |
| `LM`, `MMPROJ` | `models/<MODEL>/...` | explicit GGUF paths |
| `IMAGE` / `PROMPT` | demo image / describe | input |
| `MAX_TOKENS` / `CTX` | `256` / `8192` | generation budget / context |
| `TEMP` | `0` | sampling temperature (0 = greedy) |
| `NGL` / `THREADS` | `99` (CUDA), `0` (CPU) / `8` | GPU layers / CPU threads |

Equivalent raw command:

```bash
llama-mtmd-cli -m models/490M/VisionPsy2-490M-q4_0.gguf \
  --mmproj models/490M/mmproj-VisionPsy2-490M-q8.gguf \
  --image ../assets/demo.jpg -p "Please describe the image." \
  -n 256 -c 8192 --temp 0 --jinja -ngl 99
```

`--jinja` applies the chat template embedded in the GGUF, which runs the model in non-thinking mode.

## 4. Server

```bash
MODEL=850M ./scripts/serve.sh         # OpenAI-compatible llama-server on 127.0.0.1:8080
python ../vllm-inference/client.py --base-url http://localhost:8080/v1 --model VisionPsy2-850M
```

`serve.sh` passes `--jinja --chat-template-kwargs '{"enable_thinking":false}'`. It also reads
`HOST` (127.0.0.1), `PORT` (8080), `API_KEY` (none), `CTX` and `NGL`. The server listens on
localhost only by default. To reach it from another machine, set `HOST=0.0.0.0` and an `API_KEY`.
