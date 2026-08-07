---
name: token-optimization
description: "Minimize token cost and API spend across sessions. Model routing, file processing without LLM, session hygiene."
version: 1.0.0
tags: [efficiency, cost, ollama, batching]
---

# Token Optimization

User is cost-sensitive. Every session should minimize token burn. These rules override default verbosity.

## Model Routing

| Task complexity | Route | Why |
|----------------|-------|-----|
| Simple (summarize, classify, extract, translate) | Ollama local (DeepSeek-R1:7B) | Zero token cost |
| Medium (file ops, web scrape, generate docs) | Current API model (qwen3.7-max) | Cheap per-token |
| Complex (multi-step reasoning, code review) | Current API + delegate_task if parallel | Worth the spend |

**Ollama usage**: `curl -s http://localhost:11434/api/generate -d '{"model":"deepseek-r1:7b","prompt":"...","stream":false}'`
Check `ollama list` first — model may not be downloaded. Download is ~4.7GB, ~8min.

## File Processing (user explicit instruction: "记住这个")

1. **Pure mechanical ops** (rename, move, convert, decompress) → Python/bash script, zero tokens
2. **Search/filter only** → search_files + read_file with offset/limit, never dump full files
3. **Need understanding** → execute_code with loop processing N files in one API call (not N calls)
4. **Need LLM reasoning** → delegate_task with small/cheap model, isolated context

## Session Hygiene

- Long sessions (>50 turns) should split with `/new` — context compounds, cost multiplies
- Don't write verification scripts for simple outputs (waste of a round-trip)
- Don't use delegate_task for single-link/single-file tasks — just do it directly
- Browser automation is expensive (each snapshot = thousands of chars of DOM) — prefer curl/API when possible

## Delegation Model Routing (Zero-Token Subtasks)

Hermes has no built-in auto-routing by task complexity. The practical workaround:
**Set delegation to local Ollama** so all `delegate_task` subtasks run on local models (zero API cost),
while the main conversation stays on the cloud model.

Config commands (one-time setup):
```bash
hermes config set delegation.model "qwen2.5:7b"
hermes config set delegation.provider "ollama"
hermes config set delegation.base_url "http://localhost:11434/v1"
hermes config set delegation.api_key "ollama"
```

After this, any `delegate_task(goal=...)` call uses local Qwen2.5:7b (~8s per task) instead of burning cloud tokens.
Main conversation continues using the session's primary model/provider unchanged.

Trade-off: local Qwen2.5:7b is weaker than cloud models for complex reasoning. Use for mechanical/parallel subtasks (file listing, browsing, extraction), not for tasks requiring deep analysis.

## Pitfalls

- `ollama run` in foreground will block if model isn't downloaded yet (tries to pull 4.7GB)
- Always check `ollama list` before attempting local inference
- User's machine has NO NVIDIA GPU — only AMD integrated (Radeon 680M). No CUDA. Cannot train models locally. Can only do CPU inference via Ollama.
- User hardware: Ryzen 7 6800H, 14GB RAM, no discrete GPU
