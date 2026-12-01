#!/usr/bin/env python
"""VisionPsy2 - image + prompt inference with Hugging Face transformers.

    python usage_inference.py                                  # VisionPsy2-850M, demo image
    python usage_inference.py --model 490M --image my.jpg --prompt "What does the sign say?"
    python usage_inference.py --model /path/to/local/checkpoint --sample

`--model` accepts a size shortcut (850M / 490M), a Hub repo id, or a local folder.
"""
import argparse
import os.path as osp

import torch
from transformers import AutoModelForImageTextToText, AutoProcessor

ROOT = osp.dirname(osp.abspath(__file__))
MODELS = {"490M": "qvac/VisionPsy2-490M", "850M": "qvac/VisionPsy2-850M"}
# Optional --sample settings: the Qwen3.5 recommended non-thinking settings.
# The default (and the reported benchmark numbers) use greedy decoding.
# Qwen3.5 also recommends presence_penalty=1.5, which transformers' generate()
# does not support; use vLLM or llama.cpp for that.
SAMPLING = dict(do_sample=True, temperature=0.7, top_p=0.8, top_k=20)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--model", default="850M", help="850M | 490M | Hub repo id | local folder")
    ap.add_argument("--image", default=osp.join(ROOT, "..", "assets", "demo.jpg"),
                    help="local path or http(s) URL")
    ap.add_argument("--prompt", default="Please describe the image.")
    ap.add_argument("--max-new-tokens", type=int, default=256)
    ap.add_argument("--sample", action="store_true",
                    help="sample with temperature 0.7 / top_p 0.8 / top_k 20 instead of greedy decoding")
    ap.add_argument("--dtype", default="bfloat16", choices=["bfloat16", "float16", "float32"])
    args = ap.parse_args()

    model_id = MODELS.get(args.model.upper(), args.model)
    processor = AutoProcessor.from_pretrained(model_id)
    model = AutoModelForImageTextToText.from_pretrained(
        model_id, dtype=getattr(torch, args.dtype), device_map="auto",
    ).eval()

    # Image first, then the question. enable_thinking=False keeps the model in
    # non-thinking mode (also the template default; passed here to be explicit).
    image = args.image if args.image.startswith(("http://", "https://")) else osp.abspath(args.image)
    messages = [{"role": "user", "content": [
        {"type": "image", "url": image},
        {"type": "text", "text": args.prompt},
    ]}]
    inputs = processor.apply_chat_template(
        messages, add_generation_prompt=True, tokenize=True, return_dict=True,
        return_tensors="pt", enable_thinking=False,
    ).to(model.device)

    gen = SAMPLING if args.sample else dict(do_sample=False)
    with torch.inference_mode():
        out = model.generate(**inputs, max_new_tokens=args.max_new_tokens, **gen)
    text = processor.decode(out[0, inputs["input_ids"].shape[1]:], skip_special_tokens=True)

    print(f"==== VisionPsy2 - transformers ({model_id}) ====")
    print("---- model output ----")
    print(text.strip())
    print("----------------------")


if __name__ == "__main__":
    main()
