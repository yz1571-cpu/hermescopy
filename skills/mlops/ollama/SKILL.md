---
name: ollama
description: "Ollama local LLM inference: model selection, speed benchmarks, and usage patterns for CPU-only machines."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [windows, linux, macos]
metadata:
  hermes:
    tags: [Local-LLM, Ollama, Inference, CPU, Token-Saving]
    related_skills: [llama-cpp, hermes-agent]
---

# Ollama Local Inference

Run LLMs locally via Ollama. Zero token cost for simple tasks.

## When to Use

- Simple text tasks: summarization, classification, extraction, short Q&A
- Batch processing where API cost would add up
- Offline/no-network scenarios
- When user says "省token" or "用本地的"

## Hardware-Aware Model Selection

### CPU-only (no NVIDIA GPU) — User's machine: R7-6800H, 14GB RAM

| Model | Params | Size | Response Time | Notes |
|-------|--------|------|--------------|-------|
| **qwen2.5:7b** | 7B | 4.7GB | **~8s** | **Preferred.** Clean output, follows instructions |
| deepseek-r1:7b | 7B | 4.7GB | ~67s | Slow. Has mandatory thinking chain, outputs 400+ chars of "thinking" even for 1+1 |
| deepseek-coder:6.7b | 6.7B | 3.8GB | ~30s | Outdated (2023). Use qwen2.5-coder instead |
| qwen2.5-coder:7b | 7B | 4.7GB | ~10s | Better for code tasks |

**Rule: on CPU-only machines, always pick qwen2.5:7b for general tasks.** DeepSeek-R1's thinking chain makes it 8x slower with no accuracy gain on simple tasks.

### With NVIDIA GPU (RTX 3060 12GB+)

Can run 13B-34B models comfortably. 70B models need 48GB+ VRAM or multi-GPU.

## Usage Patterns

### From terminal (one-shot)
```bash
ollama run qwen2.5:7b "your prompt here"
```

### From execute_code (batch processing)
```python
from hermes_tools import terminal
import json

prompt = "Classify each item as positive/negative..."
result = terminal(f'ollama run qwen2.5:7b "{prompt}"', timeout=30)
print(result["output"])
```

### From Python via API (streaming)
```python
import urllib.request, json

data = json.dumps({"model": "qwen2.5:7b", "prompt": "your prompt", "stream": False}).encode()
req = urllib.request.Request("http://localhost:11434/api/generate", data=data,
                             headers={"Content-Type": "application/json"})
resp = json.loads(urllib.request.urlopen(req, timeout=60).read())
print(resp["response"])
```

## Pitfalls

1. **Model not found after install** — `ollama list` may show empty if the model was deleted or the pull was interrupted. Re-pull: `ollama pull qwen2.5:7b`

2. **Download speed collapse** — Ollama pulls can slow from 10MB/s to KB/s near the end (99%). Fix: kill the pull and restart — it resumes from where it left off, often at full speed.

3. **DeepSeek-R1 thinking chain** — R1 models always output `<think>...</think>` blocks before answering. On CPU this dominates runtime. Suppress with system prompt: `"You are a concise assistant. Do not show your thinking process."` — but it still thinks internally, just hides it. Better to just use qwen2.5.

4. **Port conflict** — Ollama serves on `localhost:11434`. If another service binds this port, `ollama serve` fails silently. Check: `curl -s http://localhost:11434/api/tags`

5. **Memory pressure** — 7B Q4 model uses ~5GB RAM. On 14GB machines, close browser/other apps before running. If OOM, use `qwen2.5:3b` (1.9GB) instead.

## Installed Models (User's Machine)

- `qwen2.5:7b` — general tasks (preferred)
- `deepseek-r1:7b` — installed but rarely used (too slow on CPU)
- `ruzheng` — qwen2.5:7b + domain system prompt via Modelfile

## Creating Named Models with Modelfile

Create a reusable named model wrapping a base model with a custom system prompt and parameters:

```
# Modelfile
FROM qwen2.5:7b
SYSTEM """You are a domain expert in [X]. Answer precisely, cite sources."""
PARAMETER temperature 0.7
PARAMETER top_p 0.9
PARAMETER num_predict 1024
```

```bash
ollama create mymodel -f Modelfile
ollama run mymodel "your question"
```

Named models show in `ollama list` and are callable via API (`"model": "mymodel"`).

**Limitation**: Modelfile sets system prompt + params only. It does NOT merge LoRA adapters. To use fine-tuned weights in Ollama: merge adapter into base with transformers/peft, convert merged model to GGUF via llama.cpp, then `ollama create` from the GGUF file.
