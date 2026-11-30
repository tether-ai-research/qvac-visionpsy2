#!/usr/bin/env python
"""VisionPsy2 - one-shot image + prompt inference with the vLLM offline engine.

    python infer.py                                       # VisionPsy2-490M, demo image
    python infer.py --ckpt qvac/VisionPsy2-850M --image my.jpg --prompt "Read the text."
    python infer.py --sample                              # Qwen3.5 non-thinking sampling
"""
import argparse
import base64
import mimetypes
import os.path as osp

ROOT = osp.dirname(osp.abspath(__file__))


def image_url(path):
    if path.startswith(("http://", "https://")):
        return path
    mime = mimetypes.guess_type(path)[0] or "image/jpeg"
    with open(path, "rb") as f:
        return f"data:{mime};base64,{base64.b64encode(f.read()).decode()}"


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--ckpt", default="qvac/VisionPsy2-490M", help="Hub repo id or local folder")
    ap.add_argument("--image", default=osp.join(ROOT, "..", "assets", "demo.jpg"),
                    help="local path or http(s) URL")
    ap.add_argument("--prompt", default="Please describe the image.")
    ap.add_argument("--max-tokens", type=int, default=256)
    ap.add_argument("--max-model-len", type=int, default=131072)
    ap.add_argument("--gpu-memory-utilization", type=float, default=0.5)
    ap.add_argument("--sample", action="store_true",
                    help="temperature 0.7 / top_p 0.8 / top_k 20 / presence_penalty 1.5 instead of greedy")
    args = ap.parse_args()

    from vllm import LLM, SamplingParams

    llm = LLM(
        model=args.ckpt,
        max_model_len=args.max_model_len,
        gpu_memory_utilization=args.gpu_memory_utilization,
        limit_mm_per_prompt={"image": 4, "video": 0},
    )
    if args.sample:
        params = SamplingParams(temperature=0.7, top_p=0.8, top_k=20, presence_penalty=1.5,
                                max_tokens=args.max_tokens)
    else:
        params = SamplingParams(temperature=0.0, max_tokens=args.max_tokens)

    # Image first, then the question; non-thinking mode.
    messages = [{"role": "user", "content": [
        {"type": "image_url", "image_url": {"url": image_url(args.image)}},
        {"type": "text", "text": args.prompt},
    ]}]
    out = llm.chat(messages, params, chat_template_kwargs={"enable_thinking": False})
    text = out[0].outputs[0].text.strip()

    print()
    print("---- model output ----")
    print(text)
    print("----------------------")


if __name__ == "__main__":
    main()
