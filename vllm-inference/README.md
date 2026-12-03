# ⚡ VisionPsy2 - vLLM inference

VisionPsy2 is a stock Qwen3.5 checkpoint. vLLM supports it natively, with no plugin.
Tested with `vllm==0.25.1`.

## Setup

```bash
./scripts/setup.sh                 # creates .venv with vllm + openai
source .venv/bin/activate
```

On machines with a CUDA 12 driver, run `CUDA=cu129 ./scripts/setup.sh` (the `+cu129` builds of vLLM
and PyTorch). transformers is pinned to 5.14.1 (`TRANSFORMERS_VERSION=...`): newer releases break image
inputs in vLLM 0.25.1. Override the vLLM version with `VLLM_VERSION=...`, or the exact wheel with
`VLLM_PACKAGE=...`.

## One-shot inference (offline engine)

```bash
./scripts/infer.sh                                     # VisionPsy2-850M
MODEL=490M ./scripts/infer.sh
IMAGE=my.jpg PROMPT="Read all the text." MAX_TOKENS=512 ./scripts/infer.sh
CKPT=/path/to/local/VisionPsy2-850M ./scripts/infer.sh
SAMPLE=1 ./scripts/infer.sh                            # temp 0.7 / top_p 0.8 / top_k 20 / presence_penalty 1.5
```

`infer.sh` wraps `infer.py`, which can also be called directly (`python infer.py --help`).

## OpenAI-compatible server

```bash
./scripts/serve.sh                                     # 127.0.0.1:8000, served as "VisionPsy2-850M"
python client.py --model VisionPsy2-850M --image ../assets/demo.jpg --prompt "Describe the image."
```

`serve.sh` options: `HOST` (127.0.0.1), `PORT` (8000), `API_KEY` (none), `MAX_MODEL_LEN` (131072),
`GPU_MEM_UTIL` (0.90), `LIMIT_MM_IMAGE` (images per request, 4; empty for no limit), `SERVE_ARGS`
(extra `vllm serve` arguments).

The server listens on localhost only by default. To reach it from another machine, set
`HOST=0.0.0.0` and an `API_KEY`, and pass the same key to the client (`--api-key` or
`OPENAI_API_KEY`).

Any OpenAI client works. Send the image first and disable thinking:

```python
resp = client.chat.completions.create(
    model="VisionPsy2-850M",
    messages=[{"role": "user", "content": [
        {"type": "image_url", "image_url": {"url": "data:image/jpeg;base64,..."}},
        {"type": "text", "text": "Describe this image."},
    ]}],
    max_tokens=256,
    temperature=0,
    extra_body={"chat_template_kwargs": {"enable_thinking": False}},
)
```

The same client works with the llama.cpp server (`../llama-cpp-inference/scripts/serve.sh`):
`python client.py --base-url http://localhost:8080/v1`.
