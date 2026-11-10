#!/usr/bin/env python
"""Query a running VisionPsy2 vLLM server (scripts/serve.sh) through the OpenAI API.

    python client.py --model VisionPsy2-490M --image ../assets/demo.jpg --prompt "Describe the image."
"""
import argparse
import os
import os.path as osp

from openai import OpenAI

from infer import image_url

ROOT = osp.dirname(osp.abspath(__file__))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base-url", default="http://localhost:8000/v1")
    ap.add_argument("--model", default="VisionPsy2-490M", help="served model name")
    ap.add_argument("--image", default=osp.join(ROOT, "..", "assets", "demo.jpg"))
    ap.add_argument("--prompt", default="Please describe the image.")
    ap.add_argument("--max-tokens", type=int, default=256)
    ap.add_argument("--api-key", default=os.environ.get("OPENAI_API_KEY", "EMPTY"),
                    help="must match API_KEY given to serve.sh (default: $OPENAI_API_KEY or EMPTY)")
    args = ap.parse_args()

    client = OpenAI(base_url=args.base_url, api_key=args.api_key)
    resp = client.chat.completions.create(
        model=args.model,
        messages=[{"role": "user", "content": [
            {"type": "image_url", "image_url": {"url": image_url(args.image)}},
            {"type": "text", "text": args.prompt},
        ]}],
        max_tokens=args.max_tokens,
        temperature=0,
        extra_body={"chat_template_kwargs": {"enable_thinking": False}},
    )
    print(resp.choices[0].message.content)


if __name__ == "__main__":
    main()
