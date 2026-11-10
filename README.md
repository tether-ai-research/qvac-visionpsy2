<p align="center">
  <img src="https://img.shields.io/badge/Model-VisionPsy2-blue?style=for-the-badge"/>
  <img src="https://img.shields.io/badge/Params-490M%20%7C%20850M-green?style=for-the-badge"/>
  <img src="https://img.shields.io/badge/Runtimes-Transformers%20%7C%20vLLM%20%7C%20llama.cpp-orange?style=for-the-badge"/>
  <img src="https://img.shields.io/badge/License-Apache%202.0-purple?style=for-the-badge"/>
</p>

<h1 align="center">VisionPsy2</h1>

<div align="center">
  <b>Small vision-language models (490M and 850M) built on Qwen3.5 for on-device use</b><br>
  <b>Read documents, understand scenes, reason over figures, follow instructions</b>
</div>

<p align="center">
  <a href="#-what-can-it-do">Capabilities</a> •
  <a href="#-models">Models</a> •
  <a href="#-benchmarks">Benchmarks</a> •
  <a href="#-quick-start">Quick Start</a> •
  <a href="#-model-details">Model Details</a> •
  <a href="#-repository-structure">Repository Structure</a> •
  <a href="#-usage-examples">Usage Examples</a> •
  <a href="#-requirements-at-a-glance">Requirements</a> •
  <a href="#-troubleshooting">Troubleshooting</a> •
  <a href="#-license">License</a>
</p>

<p align="center">
  <img src="assets/frontier.gif" alt="VisionPsy2 sets a new size-vs-score frontier for edge VLMs" width="900"/>
</p>

---

## 🎯 What Can It Do?

VisionPsy2 takes one or more images and a text prompt and answers in text. The 850M model has the
best score in its weight class in every capability area below. The 490M model is about half the
size of its Qwen3.5-0.8B base and scores higher than it in every capability area.

### 📄 Document Understanding & OCR

Reads printed text, forms, receipts, tables, charts and infographics, and answers questions about
them. VisionPsy2-850M reaches 95.6 on DocVQA and 87.5 on OCRBench.

> **Practical uses:** extracting totals and fields from receipts or invoices, reading signs and
> labels, answering questions about a chart or a scanned page.

### 👁️ Visual Perception

Describes scenes, recognizes objects and attributes, counts, and understands spatial layout in
real-world photos. It scores 76.6 on MMBench and 71.0 on RealWorldQA (850M).

> **Practical uses:** image captioning, accessibility descriptions, photo search and tagging,
> visual checks in camera apps.

### 🧠 Reasoning & Knowledge

Solves visual math problems, reads science diagrams and compares several images in one prompt. It
scores 68.7 on MathVista, 79.3 on AI2D and 68.4 on the multi-image MUIRBench (850M).

> **Practical uses:** homework and diagram help, comparing product photos, answering questions
> that need both the image and general knowledge.

### ✅ Instruction Following & Reliability

Follows output-format constraints and avoids describing objects that are not in the image. It
scores 58.4 on MM-IFEval and 88.1 on the POPE hallucination benchmark (850M).

> **Practical uses:** structured answers for apps (lists, short fields), on-device assistants
> that should say only what the image shows.

---

## 📦 Models

The model weights are released on the Hugging Face Hub:

| Model | What it's for | Weights | GGUF (llama.cpp) |
|-------|---------------|---------|------------------|
| **VisionPsy2-490M** | Smallest and fastest: pruned layers, FFN and vocabulary | [qvac/VisionPsy2-490M](https://huggingface.co/qvac/VisionPsy2-490M) (BF16) | [qvac/VisionPsy2-490M-GGUF](https://huggingface.co/qvac/VisionPsy2-490M-GGUF) |
| **VisionPsy2-850M** | Best quality | [qvac/VisionPsy2-850M](https://huggingface.co/qvac/VisionPsy2-850M) (BF16) | [qvac/VisionPsy2-850M-GGUF](https://huggingface.co/qvac/VisionPsy2-850M-GGUF) |

Both are fine-tuned from [Qwen/Qwen3.5-0.8B](https://huggingface.co/Qwen/Qwen3.5-0.8B) and keep its
architecture (`Qwen3_5ForConditionalGeneration`). They run on **stock** transformers, vLLM and
llama.cpp, with no custom modeling code, plugins or patches.
The GGUF repos ship the language model in several quantizations (`q4_0` by default in the scripts, plus
`q4_k_m-imat`, `iq4_xs-imat`, `q5_k_m`, `q8_0`, `bf16`, ...) and a Q8 vision projector (mmproj).

---

## 📊 Benchmarks

Every model below runs through the same [VLMEvalKit](https://github.com/open-compass/VLMEvalKit)
harness in non-thinking mode, and the LLM judge is Qwen3.6-27B.
The OCR and document benchmarks (TextVQA, DocVQA, InfoVQA, ChartQA, OCRBench) are scored with
the LLM judge rather than exact string matching.
The evaluation covers **26 public benchmarks** (MME is split into perception, MME-P, and
cognition, MME-C). Each benchmark's subtasks map to 19 capabilities in four areas, and every
benchmark has equal weight within a capability. Capabilities are averaged within an area,
and **Overall** is the mean of the four areas.

<p align="center">
  <img src="assets/850m_capabilities.png" alt="VisionPsy2-850M capability scores against similar-size VLMs" width="850"/>
</p>

<p align="center">
  <img src="assets/490m_capabilities.png" alt="VisionPsy2-490M capability scores against similar-size VLMs" width="850"/>
</p>

| Capability area | VisionPsy2-490M | VisionPsy2-850M | Qwen3.5-0.8B | VisionPsy-Nano-460M | LFM2.5-VL-450M | InternVL3.5-1B |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| 👁️ Visual Perception | 61.5 | **65.3** | 55.0 | 48.2 | 49.6 | 55.8 |
| 📄 Document Understanding & OCR | 68.1 | **74.9** | 64.4 | 58.6 | 57.7 | 61.7 |
| 🧠 Reasoning & Knowledge | 51.9 | **56.7** | 47.6 | 44.8 | 42.2 | 46.5 |
| ✅ Instruction Following & Reliability | 67.6 | **67.8** | 54.9 | 65.8 | 64.6 | 58.4 |
| **Overall** | 62.3 | **66.2** | 55.5 | 54.4 | 53.5 | 55.6 |
| Parameters | 0.49B | 0.85B | 0.85B | 0.46B | 0.45B | 1.06B |

VisionPsy2-850M has the best score in every area and overall, ahead of the 1B InternVL3.5.
VisionPsy2-490M is about half the size of its Qwen3.5-0.8B base and scores higher than it in every
area. It also leads the other models in the 0.45-0.5B class on every capability.

<details>
<summary>Per-benchmark scores (0-100, higher is better)</summary>

| Benchmark | VisionPsy2-490M | VisionPsy2-850M | Qwen3.5-0.8B | VisionPsy-Nano-460M | LFM2.5-VL-450M | InternVL3.5-1B |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| MMStar | 54.40 | **62.27** | 52.47 | 47.67 | 42.73 | 50.67 |
| MMBench_DEV_EN_V11 | 71.36 | **76.55** | 60.45 | 62.15 | 56.81 | 68.81 |
| MME-P | 70.24 | **79.69** | 66.91 | 62.64 | 59.78 | 68.61 |
| MME-C | 56.03 | **89.20** | 60.09 | 35.94 | 32.23 | 64.87 |
| SEEDBench_IMG | 74.17 | **75.09** | 71.11 | 69.18 | 67.50 | 72.46 |
| MMMU_DEV_VAL | 32.33 | **46.67** | 43.44 | 31.44 | 30.67 | 40.11 |
| AI2D_TEST | 74.68 | **79.27** | 66.71 | 66.45 | 62.21 | 70.66 |
| ScienceQA_TEST | 86.47 | **88.89** | 73.38 | 86.42 | 77.74 | 83.74 |
| BLINK | 49.50 | **58.55** | 47.19 | 41.45 | 43.35 | 43.82 |
| MathVista_MINI | 58.00 | **68.70** | 61.60 | 48.90 | 42.20 | 54.20 |
| MMVet | 40.14 | **57.71** | 42.61 | 32.16 | 36.28 | 47.89 |
| MM-IFEval | 47.14 | **58.35** | 38.11 | 43.61 | 42.56 | 37.13 |
| POPE | 88.05 | **88.07** | 87.29 | 88.01 | 86.55 | 86.32 |
| RealWorldQA | 68.63 | **70.98** | 61.96 | 60.00 | 58.95 | 58.30 |
| TextVQA_VAL | 84.30 | **85.90** | 78.14 | 79.32 | 78.60 | 79.52 |
| DocVQA_VAL | 92.26 | **95.55** | 92.28 | 85.74 | 82.73 | 88.11 |
| InfoVQA_VAL | 67.44 | **75.19** | 67.33 | 49.91 | 48.84 | 65.69 |
| ChartQA_TEST | 78.60 | **81.20** | 72.88 | 78.64 | 76.64 | 79.00 |
| OCRBench | 80.00 | **87.50** | 80.70 | 76.20 | 70.80 | 80.20 |
| OCRBench_v2 | 42.45 | **49.43** | 41.39 | 27.23 | 27.87 | 39.39 |
| OmniDocBench | 51.40 | **70.80** | 59.20 | 35.10 | 45.00 | 52.80 |
| MME-RealWorld | **59.79** | 56.72 | 52.48 | 39.22 | 40.73 | 44.72 |
| MUIRBench | 55.81 | **68.42** | 56.00 | 25.04 | 33.04 | 42.58 |
| CCOCR | 48.72 | **76.67** | 68.63 | 36.64 | 31.25 | 61.38 |
| MMIU | 42.36 | **53.95** | 46.09 | 26.17 | 36.44 | 47.12 |
| BabyVision | 13.40 | **15.72** | 7.47 | 9.28 | 13.40 | 11.08 |

- **MME-P**: MME perception, raw 0-2000 divided by 20
- **MME-C**: MME cognition, raw 0-800 divided by 8
- **OCRBench**: raw 0-1000 divided by 10
- **OmniDocBench**: 100 x (1 - EN edit distance)
- **OCRBench_v2**: English overall
- **CCOCR**: mean over 39 subsets
- **MME-RealWorld**: English split, 23,609 questions

</details>

### Speed on a phone

<p align="center">
  <img src="assets/speed_vs_score.gif" alt="Average score vs time to a 128-token answer on a Galaxy S26+" width="850"/>
</p>

Average score over the 26 benchmarks against the time to a 128-token answer for a 512×512
image on a Galaxy S26+ (llama.cpp). VisionPsy2-850M answers 2.5× faster than Qwen3.5-2B, the next
most accurate model.

---

## 🚀 Quick Start

This repository shows how to **run inference** with VisionPsy2 in three runtimes:

| Runtime | Best for | Format | Directory |
|---------|----------|--------|-----------|
| 🤗 **Transformers** | Reference results, research, easy hacking | `safetensors` (HF Hub) | [`hf-inference/`](hf-inference/) |
| ⚡ **vLLM** | High-throughput serving, OpenAI-compatible API | `safetensors` (HF Hub) | [`vllm-inference/`](vllm-inference/) |
| 🪶 **llama.cpp** | On-device / edge, minimal deps, quantized GGUF | `GGUF` | [`llama-cpp-inference/`](llama-cpp-inference/) |

```bash
git clone https://github.com/tether-ai-research/qvac-visionpsy2.git
cd qvac-visionpsy2
```

Every runtime defaults to **VisionPsy2-490M** and the demo image [`assets/demo.jpg`](assets/demo.jpg).
Select the larger model with `--model 850M` (Transformers) or `MODEL=850M` (vLLM / llama.cpp scripts).

<details open>
<summary><b>🤗 Transformers (reference, easiest)</b></summary>

Requires Python ≥ 3.10 and transformers ≥ 5.9.

```bash
cd hf-inference
pip install -r requirements.txt

python usage_inference.py                       # VisionPsy2-490M
python usage_inference.py --model 850M --image my.jpg --prompt "What does the sign say?"
```

Or use the standard Transformers API directly (run from `hf-inference/`):

```python
import torch
from transformers import AutoModelForImageTextToText, AutoProcessor

model_id = "qvac/VisionPsy2-490M"  # or qvac/VisionPsy2-850M
processor = AutoProcessor.from_pretrained(model_id)
model = AutoModelForImageTextToText.from_pretrained(model_id, dtype=torch.bfloat16, device_map="auto")

messages = [{"role": "user", "content": [
    {"type": "image", "url": "../assets/demo.jpg"},
    {"type": "text", "text": "Describe this image."},
]}]
inputs = processor.apply_chat_template(
    messages, add_generation_prompt=True, tokenize=True, return_dict=True,
    return_tensors="pt", enable_thinking=False,
).to(model.device)

out = model.generate(**inputs, max_new_tokens=256, do_sample=False)
print(processor.decode(out[0, inputs["input_ids"].shape[1]:], skip_special_tokens=True))
```

**📖 [Full Transformers guide](./hf-inference/README.md)**

</details>

<details>
<summary><b>⚡ vLLM (fast serving)</b></summary>

```bash
cd vllm-inference
./scripts/setup.sh && source .venv/bin/activate   # venv with vllm==0.25.1

./scripts/infer.sh                                # one-shot, VisionPsy2-490M
MODEL=850M ./scripts/infer.sh

MODEL=850M ./scripts/serve.sh                     # OpenAI-compatible server on 127.0.0.1:8000
python client.py --model VisionPsy2-850M          # query it
```

**📖 [Full vLLM guide](./vllm-inference/README.md)**

</details>

<details>
<summary><b>🪶 llama.cpp (on-device, GGUF)</b></summary>

```bash
cd llama-cpp-inference
./scripts/build.sh                    # clones upstream llama.cpp (pinned tag) and builds it; CUDA_ARCH=90 by default
./scripts/download.sh                 # GGUF pair for VisionPsy2-490M -> models/490M/
./scripts/infer.sh                    # one-shot image + prompt

MODEL=850M ./scripts/download.sh && MODEL=850M ./scripts/infer.sh
BACKEND=cpu ./scripts/build.sh && BACKEND=cpu ./scripts/infer.sh   # CPU only
```

**📖 [Full llama.cpp guide](./llama-cpp-inference/README.md)**

</details>

---

## 🧠 Model Details

| | Qwen3.5-0.8B (base) | VisionPsy2-490M | VisionPsy2-850M |
|---|---|---|---|
| Total params | ~853M | ~488M | ~853M |
| LM layers | 24 | 16 | 24 |
| LM attention | hybrid linear / full | hybrid linear / full | hybrid linear / full |
| LM hidden / FFN size | 1024 / 3584 | 1024 / 1828 | 1024 / 3584 |
| Vocabulary | 248,320 | 144,256 | 248,320 |
| Vision encoder | 12 layers, 768 hidden, patch 16 | unchanged | unchanged |

- **490M** is structurally pruned from Qwen3.5-0.8B (layers, FFN width and vocabulary), then fine-tuned.
- **850M** keeps the full Qwen3.5-0.8B architecture and is fine-tuned.
- **Chat template.** Qwen-style (`<|im_start|>`). The models are used in **non-thinking** mode. This is
  the template default; the examples also pass `enable_thinking=False` (transformers) or
  `chat_template_kwargs={"enable_thinking": false}` (vLLM / llama-server) to be explicit.
- **Prompt layout.** Put the image **before** the text in the user message.
- **Decoding.** The examples and the benchmark numbers use greedy decoding (`temperature 0`, no
  presence penalty). The scripts can also sample with the Qwen3.5 recommended non-thinking settings
  (`--sample` / `SAMPLE=1`: `temperature 0.7, top_p 0.8, top_k 20`; the vLLM script also applies
  `presence_penalty 1.5`, which transformers `generate` does not support).

---

## 📁 Repository Structure

```
qvac-visionpsy2/
├── README.md
├── LICENSE
├── assets/
│   ├── demo.jpg                 # demo image used by all runtimes
│   ├── frontier.gif             # size vs score figure (top of this README)
│   ├── 850m_capabilities.png    # capability scores, VisionPsy2-850M vs similar-size VLMs
│   ├── 490m_capabilities.png    # capability scores, VisionPsy2-490M vs similar-size VLMs
│   └── speed_vs_score.gif       # on-phone speed vs score (animated)
├── hf-inference/
│   ├── README.md
│   ├── usage_inference.py       # transformers inference
│   └── requirements.txt
├── vllm-inference/
│   ├── README.md
│   ├── infer.py                 # offline vLLM engine, one-shot
│   ├── client.py                # OpenAI client for serve.sh / llama-server
│   └── scripts/                 # setup.sh, infer.sh, serve.sh, config.sh
└── llama-cpp-inference/
    ├── README.md
    ├── models/                  # GGUF weights land here (git-ignored)
    └── scripts/                 # build.sh, download.sh, infer.sh, serve.sh, config.sh
```

---

## 🔧 Usage Examples

**Use a local checkpoint**

```bash
python hf-inference/usage_inference.py --model /path/to/VisionPsy2-850M
CKPT=/path/to/VisionPsy2-850M ./vllm-inference/scripts/infer.sh
LM=/path/to/model.gguf MMPROJ=/path/to/mmproj.gguf ./llama-cpp-inference/scripts/infer.sh
```

**Use your own image and prompt**

```bash
python hf-inference/usage_inference.py --model 850M \
  --image https://example.com/receipt.jpg --prompt "What is the total amount?"
MODEL=850M IMAGE=my.jpg PROMPT="Read all the text." MAX_TOKENS=512 ./vllm-inference/scripts/infer.sh
```

**Query the server from another machine**

Both `serve.sh` scripts listen on `127.0.0.1` by default. To expose one on your network, set
`HOST` and an `API_KEY`, and pass the same key to the client:

```bash
HOST=0.0.0.0 API_KEY=my-secret MODEL=850M ./vllm-inference/scripts/serve.sh
python vllm-inference/client.py --base-url http://<server>:8000/v1 --api-key my-secret \
  --model VisionPsy2-850M --image my.jpg --prompt "Describe the image."
```

---

## 📦 Requirements at a Glance

| Runtime | Python | Hardware | Key dependencies |
|---------|--------|----------|------------------|
| Transformers | ≥ 3.10 | CUDA GPU (CPU works, slower) | `transformers>=5.9`, `torch` |
| vLLM | ≥ 3.10 | CUDA GPU | `vllm==0.25.1` (any release with Qwen3.5 support) |
| llama.cpp | — | CUDA GPU + `nvcc`, or CPU | upstream llama.cpp `b11938` |

> For older CUDA drivers with vLLM, override the wheel: `VLLM_PACKAGE=<cu129 wheel URL> ./scripts/setup.sh`.

---

## 🐛 Troubleshooting

- **`Unrecognized model type qwen3_5` / missing architecture.** Upgrade transformers (≥ 5.9) or vLLM
  to a release with Qwen3.5 support.
- **Output starts with `<think>` or rambles before answering.** Thinking mode was switched on; pass
  `enable_thinking=False` / `chat_template_kwargs`, and use `--jinja` with llama.cpp.
- **`vllm not found` / `vllm not importable`.** Run `./scripts/setup.sh` and
  `source .venv/bin/activate` in `vllm-inference/`.
- **`llama-mtmd-cli not found`.** Run `./scripts/build.sh` in `llama-cpp-inference/` first. On A100,
  use `CUDA_ARCH=80`.
- **Connection refused from another machine.** The servers bind to `127.0.0.1` by default; set
  `HOST=0.0.0.0` (and an `API_KEY`).
- **401 from the server.** The server was started with `API_KEY`; pass the same key with
  `--api-key` or `OPENAI_API_KEY`.
- **401 / 404 from the Hub.** Run `hf auth login` with a token that can read the `qvac/` repos.

---

## 📄 License

VisionPsy2 is released under the **Apache 2.0** license by Tether AI Research. It is a fine-tuned
derivative of [Qwen/Qwen3.5-0.8B](https://huggingface.co/Qwen/Qwen3.5-0.8B) (Apache 2.0). See the
model cards for details, and the upstream projects
([transformers](https://github.com/huggingface/transformers),
[vLLM](https://github.com/vllm-project/vllm)
and [llama.cpp](https://github.com/ggml-org/llama.cpp)) for their licenses.
