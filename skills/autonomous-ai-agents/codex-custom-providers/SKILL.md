---
name: codex-custom-providers
description: "Configure Codex CLI for third-party API providers (DashScope, Together, Groq, etc.) — version constraints, wire_api pitfalls, and working configs."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [Codex, DashScope, OpenAI-Compatible, Provider-Config]
    related_skills: [codex, claude-code]
---

# Codex CLI — Third-Party Provider Configuration

Configure OpenAI Codex CLI to use non-OpenAI backends (阿里云百炼/DashScope, Together AI, Groq, etc.).

## When to use

- User wants Codex CLI to use a third-party LLM API instead of OpenAI
- Setting up Codex with DashScope (阿里云百炼) or other OpenAI-compatible providers
- Debugging Codex provider connection issues

## Critical Version Constraint

**Codex ≥ 0.144.0 forces `wire_api = "responses"`** — OpenAI's new Responses API format.
Most third-party providers only support standard Chat Completions (`wire_api = "chat"`).

### Solution: Install Codex 0.139.0

```
npm install -g @openai/codex@0.139.0
```

- 0.139.0 is the last version supporting `wire_api = "chat"`
- Versions 0.1.x (pre-0.2.0) do NOT support Windows
- Versions ≥ 0.144.0 hard-reject `wire_api = "chat"` with: `"chat" is no longer supported`

## Config: DashScope (阿里云百炼)

Config file: `~/.codex/config.toml`

```toml
model_provider = "Model_Studio"
model = "qwen-max"
model_reasoning_effort = "medium"

[model_providers.Model_Studio]
name = "Model_Studio"
base_url = "https://dashscope.aliyuncs.com/compatible-mode/v1"
env_key = "OPENAI_API_KEY"
wire_api = "chat"
```

Set the API key:
```
# Windows (requires terminal restart after)
setx OPENAI_API_KEY "sk-..."

# Linux/macOS (add to shell profile)
export OPENAI_API_KEY="sk-..."
```

## Config: Generic OpenAI-Compatible Provider

```toml
model_provider = "CustomProvider"
model = "<model-name>"

[model_providers.CustomProvider]
name = "CustomProvider"
base_url = "https://<provider>/v1"
env_key = "OPENAI_API_KEY"
wire_api = "chat"
```

Replace `base_url` and `model` with provider-specific values.

## Pitfalls

| Symptom | Cause | Fix |
|---------|-------|-----|
| `wire_api = "chat" is no longer supported` | Codex ≥ 0.144 | Downgrade: `npm install -g @openai/codex@0.139.0` |
| `stream closed before response.completed` | Provider doesn't support Responses API | Use `wire_api = "chat"` with Codex 0.139.0 |
| `Model metadata for <model> not found` | Codex doesn't know the model | Harmless warning, works fine |
| MCP client `codex_apps` failed | No ChatGPT plugin auth | Benign, ignore it |
| `Unsupported platform: win32` | Using pre-0.2.0 version | Use 0.139.0 instead |

## Post-Setup Verification

```
codex --version          # Should show 0.139.0
codex "hello world test" # Should connect and respond
```
