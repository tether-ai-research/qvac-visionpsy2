# 🤗 VisionPsy2 - Transformers inference

VisionPsy2 is a stock `Qwen3_5ForConditionalGeneration` checkpoint, so plain
`AutoModelForImageTextToText` loads it. No `trust_remote_code` is needed.

## Setup

```bash
pip install -r requirements.txt      # transformers >= 5.9 (Qwen3.5 support)
```

## Run

```bash
python usage_inference.py                                    # VisionPsy2-850M, ../assets/demo.jpg
python usage_inference.py --model 490M
python usage_inference.py --image https://example.com/receipt.jpg --prompt "What is the total?"
python usage_inference.py --model /path/to/local/VisionPsy2-850M --max-new-tokens 512
```

| Flag | Default | Meaning |
|------|---------|---------|
| `--model` | `850M` | `850M`, `490M`, a Hub repo id, or a local folder |
| `--image` | `../assets/demo.jpg` | local path or http(s) URL |
| `--prompt` | `Please describe the image.` | user question |
| `--max-new-tokens` | `256` | generation budget |
| `--sample` | off | sample with `temperature 0.7, top_p 0.8, top_k 20` instead of greedy |
| `--dtype` | `bfloat16` | `bfloat16`, `float16` or `float32` |

`usage_inference.py` also exposes `load_model()` and `generate()` for reuse (the benchmark
evaluation in [`eval/`](../eval/README.md) runs the transformers backend through them).

## Using the API directly

```python
import torch
from transformers import AutoModelForImageTextToText, AutoProcessor

model_id = "qvac/VisionPsy2-850M"  # or qvac/VisionPsy2-490M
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

Tips:

- Put the image **before** the text. Several images can go in one message.
- Keep `enable_thinking=False` (also the template default) to get direct answers.
- Both models are stored in BF16 on the Hub. Pass `dtype=torch.bfloat16` (the script default) to load them
  at their stored precision.
