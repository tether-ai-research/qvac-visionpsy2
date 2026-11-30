# Model weights (GGUF)

`scripts/download.sh` places the GGUF pairs here (not committed to git):

```
models/
├── 490M/
│   ├── VisionPsy2-490M-q4_k_m-imat.gguf
│   └── mmproj-VisionPsy2-490M-q8.gguf
└── 850M/
    ├── VisionPsy2-850M-q4_k_m-imat.gguf
    └── mmproj-VisionPsy2-850M-q8.gguf
```

To use files from elsewhere, pass `LM=... MMPROJ=...` to `scripts/infer.sh` / `scripts/serve.sh`.
See the [llama.cpp README](../README.md).
