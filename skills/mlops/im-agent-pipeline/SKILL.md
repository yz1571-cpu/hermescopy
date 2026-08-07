---
name: im-agent-pipeline
description: "Build agent pipelines for IM data extraction — Feishu API, WeChat/QQ local data assessment, LoRA fine-tuning 7B-32B models, LangChain tool-calling agent loops."
version: 1.0.0
author: agent
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [Feishu, Lark, WeChat, QQ, LoRA, Fine-tuning, LangChain, Agent, IM, Data Extraction, Qwen, DeepSeek]
---

# IM Agent Pipeline

Build end-to-end agent systems that extract structured information from IM platforms (Feishu, WeChat, QQ), optionally fine-tune a local model for extraction tasks, and wire it into a LangChain tool-calling loop.

## When to Use

- User wants to extract tasks/decisions/action items from scattered IM conversations
- User wants to connect Feishu/Lark API to an agent
- User wants to assess whether local WeChat/QQ data is accessible
- User wants to LoRA fine-tune a 7B-32B model for domain-specific extraction
- User wants to build a LangChain agent that loops through tools (search → extract → notify)

## Platform Data Access Status

### Feishu/Lark (飞书) — API available, recommended starting point

Authentication:
```bash
# Get tenant_access_token (valid 2h)
curl -X POST 'https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal' \
  -H 'Content-Type: application/json' \
  -d '{"app_id":"<APP_ID>","app_secret":"<APP_SECRET>"}'
```

Key APIs:
- `GET /open-apis/im/v1/chats` — list groups the bot is in
- `GET /open-apis/im/v1/messages?container_id_type=chat&container_id=<chat_id>` — fetch messages
- Requires app to be added to target group chat, and `im:message:readonly` permission

Pitfalls:
- Empty chat list (`items: []`) means the bot hasn't been added to any group yet
- App must have correct scopes enabled in Feishu Open Platform console
- Rate limits apply; paginate with `page_token`

### WeChat 4.x — encrypted, no legal decryption path

- Data location: `C:\Users\<user>\xwechat_files\<wxid>\db_storage\`
- `message_0.db`, `contact.db`, `session.db` all use SQLCipher encryption
- **PyWxDump is OFF-LIMITS** — user explicitly abandoned due to legal risk. Do not suggest it or search for old WeChat versions.
- WeChatFerry only supports WeChat 3.9.x specific versions; WeChat 4.x (Flutter rewrite) is incompatible
- Manual backup via WeChat PC (Settings → General → Backup) produces encrypted proprietary format
- Practical approach: copy `xwechat_files` for archival, use Feishu API for active extraction

### QQ (NT/legacy) — mostly encrypted

- `C:\Users\<user>\AppData\Roaming\Tencent\QQ\`
- `storage.db` and `http_cache.db` are unencrypted standard SQLite but contain only config/cache, not messages
- `config.db` has modified SQLite header → encrypted
- Chat messages not accessible without hooking/injection (same legal risk as WeChat)

## LoRA Fine-tuning for Extraction (7B-32B)

### Cloud GPU — AutoDL (autodl.com)

**Cost optimization**: prepare data locally first (docx/txt → JSONL), only boot cloud GPU when ready to train.

Key pitfalls:
- **RTX 5090 (Blackwell) requires CUDA 12.8+** — do NOT select CUDA 12.4 images, will fail to launch
- RTX 4090 (24GB, ~¥2.18/hr) is best value for 7B LoRA
- RTX 5090 (32GB, ~¥2.88/hr) needs image: PyTorch 2.8.0 / 3.12 / CUDA 12.8
- Shutdown instance after training to stop billing; data persists 15 days

Recommended image selection order:
1. Match GPU architecture → required CUDA version
2. Pick latest PyTorch that supports that CUDA
3. Python 3.10-3.12 all work

Workflow: rent instance → upload JSONL data → install LLaMA-Factory → train → download LoRA adapter → shutdown

### Data Preparation (local, before renting GPU)

For value-alignment fine-tuning from documents:
1. Read source documents (docx, pdf, notes)
2. Extract key claims, arguments, and positions
3. Generate Q&A pairs in sharegpt JSONL format:
```jsonl
{"messages": [{"role": "user", "content": "问题"}, {"role": "assistant", "content": "体现你价值观的回答"}]}
```
4. Aim for 500-2000 high-quality pairs for first pass; quality > quantity
5. Cover topic breadth: same topic from multiple angles prevents overfitting

### Hardware requirements

| Model size | Inference (4bit) | LoRA fine-tune (4bit) |
|-----------|-------------------|----------------------|
| 7B | 6GB VRAM | 12GB VRAM |
| 14B | 10GB VRAM | 20GB VRAM |
| 32B | 20GB VRAM | 24GB+ VRAM (cloud GPU recommended) |

### Data preparation

Format: Alpaca-style instruction/input/output
```json
{
  "instruction": "从以下聊天记录中提取待办事项",
  "input": "张三: 下周三之前把报告交了\n李四: 收到，我周二给你初稿",
  "output": "1. 李四需在周二前提供报告初稿\n2. 张三需在周三前提交报告"
}
```

Pipeline: raw messages → dedupe/noise removal → conversation segmentation → GPT-4 assisted labeling → 500-1000 examples minimum

### Training stack — LLaMA-Factory (preferred for SFT/LoRA)

```bash
git clone https://github.com/hiyouga/LLaMA-Factory.git
cd LLaMA-Factory
pip install -e ".[torch,metrics]"
```

Register custom dataset in `data/dataset_info.json`:
```json
"my_dataset": {
  "file_name": "my_data.jsonl",
  "formatting": "sharegpt",
  "columns": {"messages": "messages"}
}
```

Train with one command:
```bash
llamafactory-cli train \
  --stage sft \
  --model_name_or_path Qwen/Qwen2.5-7B-Instruct \
  --dataset my_dataset \
  --finetuning_type lora \
  --lora_rank 16 \
  --output_dir /root/output \
  --per_device_train_batch_size 2 \
  --gradient_accumulation_steps 8 \
  --learning_rate 1e-4 \
  --num_train_epochs 3 \
  --save_steps 200 \
  --overwrite_output_dir
```

Resume after disconnect:
```bash
llamafactory-cli train --resume_from_checkpoint output/checkpoint-200 ...
```

Alternative raw PEFT stack (when you need more control):
```bash
pip install transformers peft accelerate bitsandbytes
```

### Deployment

Use vLLM for inference serving (OpenAI-compatible API):
```bash
pip install vllm
vllm serve ./merged-model --port 8000
```

### Cloud GPU — AutoDL (autodl.com)

See **[references/autodl-setup.md](references/autodl-setup.md)** for full rental workflow, pricing, CUDA version pitfalls, and deployment scripts.

Key facts:
- RTX 4090 (24GB): ~¥2.18/hr — best value for 7B LoRA (1-2 hours to train)
- RTX 5090 (32GB): ~¥2.88/hr — Blackwell architecture, **requires CUDA 12.8+**
- Use `screen -S train` + `nohup` to survive SSH disconnects
- **关机 (shutdown) when not training** — only storage fees accrue when off
- Data format: sharegpt JSONL with `messages` array (role/content pairs)

## LangChain Agent Loop Architecture

```
User query → Agent(LLM) → choose tool → execute → observe → reason → repeat → done
```

```python
from langchain.agents import AgentExecutor, create_tool_calling_agent
from langchain_openai import ChatOpenAI

llm = ChatOpenAI(base_url="http://localhost:8000/v1", model="finetuned-model")

@tool
def search_feishu(query: str, chat_id: str) -> str:
    """Search Feishu group messages"""
    ...

@tool
def extract_action_items(messages: str) -> str:
    """Extract action items from message text"""
    ...

agent = create_tool_calling_agent(llm, tools=[search_feishu, extract_action_items], prompt=prompt)
executor = AgentExecutor(agent=agent, tools=tools, verbose=True)
```

## Recommended Execution Order

1. Feishu API: connect, list groups, pull historical messages (1-2 days)
2. Label 500-1000 extraction examples with GPT-4 assistance (2-3 days)
3. LoRA fine-tune Qwen2.5-32B-Instruct (1 day, use cloud GPU if needed)
4. vLLM deploy inference service (half day)
5. LangChain agent + tool chain integration (2-3 days)

## References

- **[feishu-api.md](references/feishu-api.md)** — Feishu/Lark Open API quick reference, endpoints, auth flow, permission scopes
