# VisionPsy2 evaluation

This folder reproduces the benchmark scores on the VisionPsy2 model cards:

| Model card | What it reports |
|---|---|
| [qvac/VisionPsy2-850M](https://huggingface.co/qvac/VisionPsy2-850M) | BF16 checkpoint, 25 benchmarks |
| [qvac/VisionPsy2-490M](https://huggingface.co/qvac/VisionPsy2-490M) | BF16 checkpoint, 25 benchmarks |
| [qvac/VisionPsy2-850M-GGUF](https://huggingface.co/qvac/VisionPsy2-850M-GGUF) | 8 GGUF quantizations, 25 benchmarks |
| [qvac/VisionPsy2-490M-GGUF](https://huggingface.co/qvac/VisionPsy2-490M-GGUF) | 9 GGUF quantizations, 25 benchmarks |

One command downloads the model and the benchmark data, runs the model, scores the answers with
an LLM judge and writes a score table next to the expected scores:

```bash
eval/run_eval.sh --model VisionPsy2-850M --backend vllm
```

The model is run by the inference code of this repository, the same code the
[top-level README](../README.md) describes: `vllm-inference/scripts/serve.sh` (vLLM),
`llama-cpp-inference/scripts/serve.sh` (GGUF with llama.cpp) and `hf-inference/usage_inference.py`
(transformers). The benchmarks, the LLM judge and the scoring come from the evaluation library
[VisionPsy2-EvalKit](https://github.com/cdpark92/VisionPsy2-EvalKit), a trimmed fork of
[VLMEvalKit](https://github.com/open-compass/VLMEvalKit). `pip install ".[eval]"` installs it at the
commit pinned in [`pyproject.toml`](../pyproject.toml), so every user runs the same evaluation code.

| File | Content |
|---|---|
| `run_eval.sh` | the entry point |
| `models.json` | the evaluated models: Hugging Face repos and revisions, GGUF quantizations |
| `expected_results.json` | the scores this setup produces (see [Expected results](#expected-results)) |
| `model_card_scores.json` | the scores on the model cards |

## Requirements

- Linux with NVIDIA GPUs. The expected results were measured on one node with 8x H100 80GB. A
  single GPU also works, it just takes longer.
- A GPU with at least 48 GB of memory for the LLM judge,
  [Qwen/Qwen3.6-27B-FP8](https://huggingface.co/Qwen/Qwen3.6-27B-FP8). With smaller GPUs, split
  the judge over two of them (`--judge-tp 2`) or point to a judge you already run (`--judge-url`).
- About 160 GB of disk for the benchmark data (MME-RealWorld alone is about 75 GB, MMIU about
  24 GB) and about 35 GB for the judge and model weights.
- Python 3.10 or newer.
- For GGUF models: the CUDA toolkit (`nvcc`) to build llama.cpp.

## Setup

All commands start from the repository root (`qvac-visionpsy2/`).

```bash
# 1. vLLM -> vllm-inference/.venv. It serves the model and the judge.
#    On machines with a CUDA 12 driver add CUDA=cu129 (vLLM and PyTorch builds for CUDA 12.9).
CUDA=cu129 bash vllm-inference/scripts/setup.sh

# 2. The evaluation library, into the same environment.
vllm-inference/.venv/bin/pip install ".[eval]"

# 3. Only for GGUF models: llama.cpp -> llama-cpp-inference/llama.cpp/build_cuda
#    CUDA_ARCH is 90 by default (H100); use 80 for A100, 89 for L40S / RTX 4090.
(cd llama-cpp-inference && BACKEND=cuda bash scripts/build.sh)
```

The transformers backend runs in the same environment and needs nothing else. If you set
`HF_TOKEN`, Hugging Face downloads are faster and less likely to hit rate limits; no gated model or
dataset is used.

## Run

```bash
# BF16 checkpoint served with vLLM (fastest)
eval/run_eval.sh --model VisionPsy2-850M --backend vllm

# the same checkpoint in-process with Hugging Face transformers
eval/run_eval.sh --model VisionPsy2-490M --backend transformers

# one GGUF quantization with llama.cpp
eval/run_eval.sh --model VisionPsy2-850M --backend llama.cpp --quant q4_k_m-imat

# a few benchmarks on two GPUs (a quick check of the setup)
eval/run_eval.sh --model VisionPsy2-490M --backend vllm --benchmarks MMStar POPE OCRBench --gpus 0,1
```

| Option | Meaning |
|---|---|
| `--model` | `VisionPsy2-850M` or `VisionPsy2-490M` (from `models.json`) |
| `--backend` | `vllm`, `transformers` or `llama.cpp` |
| `--quant` | GGUF file for `llama.cpp`: `bf16`, `q8_0`, `q5_k_m`, `q5_k_m-imat`, `q4_k_m-imat`, `iq4_xs-imat`, `iq4_nl-imat`, `q4_0` (and `fp32` for the 490M) |
| `--benchmarks` | any of the 25 benchmark names below (default: all) |
| `--gpus` | GPU ids to use (default: all visible GPUs) |
| `--work-dir` | where results go (default: `eval/results`) |
| `--data-dir` | where benchmark data is downloaded (default: `$LMUData` or `~/LMUData`) |
| `--stages` | run only some of `prepare infer score summary` |
| `--judge-url` | use running judge server(s) serving Qwen/Qwen3.6-27B-FP8 instead of starting one (comma-separated `http://host:port/v1/chat/completions` URLs) |
| `--judge-tp` | GPUs per judge server (default 1) |
| `--model-path` | evaluate a local checkpoint folder or GGUF file instead of the Hugging Face release |
| `--server-args` | extra arguments for the model servers |
| `--max-parallel`, `--api-nproc` | client processes at the same time (16) and requests in flight per process (64 for vLLM, 4 for llama.cpp) |
| `--port-base` | first port of the local servers (default 23300); change it to run two evaluations on one machine |

`eval/run_eval.sh --help` lists every option.

### What a run does

A run has four stages. Every stage resumes from what is already on disk, so to continue an
interrupted run, start the same command again.

1. **prepare** downloads every benchmark into `--data-dir`, from the VLMEvalKit data mirror or the
   benchmark authors' own releases. This repository does not redistribute any benchmark data.
2. **infer** runs the model on every benchmark. `vllm` and `llama.cpp` start one model server per
   GPU with the `serve.sh` scripts and send the benchmark requests to them. A watchdog restarts a
   server that crashes or stops answering, and its requests are retried. `transformers` runs the
   model in-process on all GPUs, one benchmark at a time.
3. **score** stops the model servers, starts one judge server per GPU and scores every benchmark.
4. **summary** writes `eval/results/<run>/scores.csv`.

Results of a run, for example `eval/results/VisionPsy2-850M_vllm/`:

```
scores.csv      # benchmark, score, expected, delta_expected, model_card, delta_model_card
MMStar/         # one folder per benchmark: predictions (.xlsx), judge outputs, score files
...
CCOCR/          # the 39 CC-OCR subsets
logs/           # model server, judge server, inference and scoring logs
```

Approximate time for all 25 benchmarks on 8x H100, after the data is downloaded: vLLM about
1.5 hours, llama.cpp about 2 hours, transformers 6 to 12 hours (it generates one sample at a
time per GPU). The first download is about 160 GB.

## Benchmarks

| Benchmark | Data | Metric (0-100) |
|---|---|---|
| MMStar | VLMEvalKit | accuracy |
| MMBench_DEV_EN_V11 | VLMEvalKit | accuracy (circular) |
| MME | VLMEvalKit | reported as MME-P (perception, raw 0-2000 / 20) and MME-C (cognition, raw 0-800 / 8) |
| SEEDBench_IMG | VLMEvalKit | accuracy |
| MMMU_DEV_VAL | VLMEvalKit | accuracy, validation split |
| AI2D_TEST | VLMEvalKit | accuracy |
| ScienceQA_TEST | VLMEvalKit | accuracy |
| BLINK | VLMEvalKit | accuracy, validation split (1,901 questions) |
| MathVista_MINI | VLMEvalKit | accuracy (testmini), LLM-judge answer extraction |
| MMVet | VLMEvalKit | LLM-judge score |
| MM-IFEval | VLMEvalKit | instruction-following accuracy |
| POPE | VLMEvalKit | F1 |
| RealWorldQA | VLMEvalKit | accuracy |
| TextVQA_VAL | VLMEvalKit | accuracy with LLM-judge rescoring |
| DocVQA_VAL | VLMEvalKit | ANLS with LLM-judge rescoring |
| InfoVQA_VAL | VLMEvalKit | ANLS with LLM-judge rescoring |
| ChartQA_TEST | VLMEvalKit | relaxed accuracy with LLM-judge rescoring |
| OCRBench | VLMEvalKit | raw 0-1000 / 10, with LLM-judge rescoring |
| OCRBench_v2 | authors' HF release | English overall |
| OmniDocBench | authors' HF release | 100 x (1 - English edit distance) |
| MME-RealWorld | authors' HF release | accuracy, full English set (23,609 questions) |
| MUIRBench | VLMEvalKit | accuracy, with labelled images (see below) |
| CCOCR | Qwen's ModelScope release | mean over the 39 subsets |
| MMIU | authors' HF release | accuracy (11,687 questions) |
| BabyVision | authors' HF release | LLM-judge accuracy, lenient (see below) |

## How the models are run

Every backend gets the same request:

- **Prompt**: the benchmark's own prompt, with no model-specific template, sent as one user turn
  with the images where the benchmark places them.
- **Images**: re-encoded as JPEG (quality 75, as VLMEvalKit's API clients do). Images whose
  shorter side is under 100 px are upscaled to 100 px.
- **Chat template**: the checkpoint's own template in non-thinking mode (`enable_thinking=False`).
- **Decoding**: greedy (temperature 0), at most 2,048 new tokens.
- **Judge**: Qwen/Qwen3.6-27B-FP8, served with the same vLLM, thinking off, greedy.

The model servers use the `serve.sh` defaults (vLLM 0.25.1 and llama.cpp b11938, both with a
131,072-token context). The evaluation adds a few arguments through `SERVE_ARGS`:

- vLLM: `--enforce-eager`, `--reasoning-parser qwen3`, and no per-request image limit (needed for
  the multi-image benchmarks).
- llama.cpp: 4 parallel slots that share one KV cache.

## What differs from VLMEvalKit

The scores use VLMEvalKit's prompts and scorers, except for the following:

- **LLM judge**: a local Qwen3.6-27B-FP8 instead of OpenAI GPT models, for every benchmark that
  uses a judge (answer extraction for multiple-choice benchmarks, MMVet, MathVista, MM-IFEval,
  BabyVision, and the rescoring below).
- **OCR / document VQA rescoring** (TextVQA, DocVQA, InfoVQA, ChartQA, OCRBench): the original
  strict metric runs first. The judge then re-checks the answers marked wrong for semantic
  equivalence (units, number formatting, extra words). The reported score is the rescored one.
- **MUIRBench**: every image is labelled ("Image-1: ...") and referred to by its label in the
  question and options, and the model is asked to reason before it gives "Final answer:
  <letter>". VLMEvalKit's default prompt places the images inline without labels and asks for the
  letter directly.
- **BabyVision** (ported from the [authors' evaluation code](https://github.com/UniPat-AI/BabyVision)):
  the authors' prompt, `\boxed{}` answer extraction and judge prompt. The authors count an answer
  without `\boxed{}` as wrong. The reported (lenient) score instead lets the judge read the end of
  such an answer. Both numbers are written: `*_BabyVision_acc.csv` (strict) and
  `*_BabyVision_diag.csv` (lenient).
- **MMIU** (not in VLMEvalKit): built from the authors' release and scored as a standard
  multiple-choice benchmark.
- **BLINK**: one in-context example was removed from the judge's answer-extraction prompt. It made
  the judge read some answers that chose (A) as (B).
- **CC-OCR table parsing**: whitespace is removed only outside HTML tags before the TEDS
  comparison. VLMEvalKit removes all spaces, which joins attributes to the tag name
  (`<table border="1">` becomes `<tableborder="1">`), so every table with attributes scored 0.
- Crash fixes only: malformed `colspan`/`rowspan` values and very long predictions in table
  scoring, malformed numbers in OCRBench_v2 counting, one failed judge call no longer stops the
  whole MM-IFEval benchmark, and parallel OCRBench_v2 scorers no longer share a scratch folder.
- If the judge cannot be reached, the benchmark stops with an error. VLMEvalKit would silently fall
  back to exact matching for some benchmarks.

## Reproducibility

- Decoding is greedy, but vLLM batches many requests together, and the batch shape changes the
  order of floating-point operations. A few near-tie tokens therefore change from run to run.
  Benchmarks with long answers (MMVet, MM-IFEval, OmniDocBench, MUIRBench) can move by 1-2 points
  between identical runs. Multiple-choice benchmarks move by a few tenths.
- transformers and llama.cpp compute differently from vLLM (kernels, and image preprocessing in
  llama.cpp), so their scores differ slightly from the vLLM ones.

## Expected results

`expected_results.json` holds the scores of every model with vLLM and with every GGUF
quantization, measured with this setup (the model revisions in `models.json`, the pinned evaluation
library, 8x H100 80GB). `scores.csv` lists them next to your scores (`expected`, `delta_expected`);
a run of your own should land within the run-to-run variation described above. The transformers
backend scores within a few tenths of a point of vLLM on average; compare it with the vLLM numbers.
The 25-benchmark averages (MME counted once, as (MME-P + MME-C) / 2):

| Model | vLLM | GGUF bf16 |
|---|---:|---:|
| VisionPsy2-850M | 68.96 | 68.91 |
| VisionPsy2-490M | 61.20 | 60.81 |

GGUF quantizations (`--backend llama.cpp`):

| Model | bf16 | fp32 | q8_0 | q5_k_m | q5_k_m-imat | q4_k_m-imat | iq4_xs-imat | iq4_nl-imat | q4_0 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| VisionPsy2-850M | 68.91 | - | 68.85 | 68.69 | 68.78 | 68.71 | 68.36 | 68.12 | 67.43 |
| VisionPsy2-490M | 60.81 | 60.78 | 60.85 | 60.82 | 60.94 | 60.33 | 60.57 | 60.66 | 60.41 |

## Troubleshooting

- **`The evaluation package is not installed`**: run step 2 of the setup.
- **vLLM fails at startup with a CUDA or driver error**: the default vLLM wheel targets CUDA 13
  drivers. Re-run step 1 with `CUDA=cu129`.
- **The judge runs out of memory**: use `--judge-tp 2`, or start the judge yourself on a larger
  GPU and pass its URL with `--judge-url`.
- **A llama-server crashes during a run** (rare, in image encoding): the watchdog restarts it and
  the requests are retried. Unanswered samples, if any, are retried when you rerun the command and
  are otherwise scored as wrong.
- **A download fails**: rerun the command; finished downloads are kept. One VLMEvalKit mirror has
  an expired TLS certificate. Files from it are downloaded without certificate checks and accepted
  only if their md5 matches.
- **Two evaluations on one machine**: give each a different `--port-base` and `--gpus`.

## License

Apache-2.0, see [LICENSE](../LICENSE). The evaluation library is derived from
[VLMEvalKit](https://github.com/open-compass/VLMEvalKit) (Copyright 2023 VLMEvalKit Authors). Benchmark
data is downloaded from its original sources and is subject to each benchmark's own license.
