---
name: llm-finetuning
description: "SFT + LoRA fine-tuning workflow: data prep from docs, cloud GPU (AutoDL), LLaMA-Factory training, Gradio web deployment."
triggers:
  - fine-tune / finetune / 微调
  - LoRA / SFT / supervised fine-tuning
  - LLaMA-Factory / llamafactory
  - value implantation / 价值观植入
  - cloud GPU rental / AutoDL / 租GPU
---

# LLM Fine-Tuning (SFT + LoRA)

## When to Use
- User wants to implant specific values/knowledge into an LLM
- User wants to train a domain-specific model from documents
- User asks about LoRA, SFT, or fine-tuning workflows

## Architecture
```
Documents → JSONL dataset (sharegpt format) → LLaMA-Factory → LoRA weights → Gradio web UI
```

## Phase 1: Data Preparation

### Format: ShareGPT JSONL
```jsonl
{"messages": [{"role": "user", "content": "问题"}, {"role": "assistant", "content": "回答"}]}
```

### Extraction Strategy (multi-pass)
1. Read source documents (docx, pdf, txt)
2. First pass: extract core concepts → 50-60 Q&A pairs
3. Second pass: dig deeper details → 40-50 more pairs
4. Third pass: edge cases, comparisons → 40-50 more pairs
5. Target: 200-300 pairs minimum for stable results

### Quality Rules
- Each answer must be self-contained (no "如上所述")
- Same topic from multiple angles (different question phrasings)
- Answers 100-200 chars ideal (too short = underfit, too long = overfit)
- Remove emoji/slang if targeting formal output

### What Fine-Tuning CAN Do
- Answer domain questions using your framework
- Trigger specific viewpoints on keywords
- Reproduce your reasoning patterns

### What Fine-Tuning CANNOT Do
- Make the model truly "believe" the values (pattern matching only)
- Handle questions far outside training distribution
- 213 pairs → tends to parrot training data verbatim (overfit)
- Needs 500+ pairs for flexible reasoning

## Phase 2: Cloud GPU (AutoDL)

### GPU Selection
| GPU | Price/hr | VRAM | Notes |
|-----|----------|------|-------|
| RTX 4090 | ¥2.18 | 24GB | 7B LoRA ~2hr, best value |
| RTX 5090 | ¥2.88 | 32GB | 7B LoRA ~1hr, needs CUDA 12.8+ |
| vGPU-32GB | ¥1.58 | 32GB | Budget option |

### Critical: CUDA Version Match
- **Blackwell GPUs (50-series) REQUIRE CUDA 12.8+**
- PyTorch 2.8.0 + CUDA 12.8 for RTX 5090
- PyTorch 2.5.1 + CUDA 12.4 for RTX 4090/3090
- Always check GPU architecture before selecting image

### Budget Planning
- 5 yuan = ~2.3hr on 4090 or ~1.7hr on 5090
- 7B LoRA training: 1-2 hours on 4090/5090
- Always shut down after training (storage fee only when off)

### Pitfalls
- `git clone` often fails with HTTP/2 → fix: `git config --global http.version HTTP/1.1`
- Use Gitee mirror if GitHub fails: `https://gitee.com/mirrors/LLaMA-Factory.git`
- Use `screen -S train` for long runs (SSH disconnect won't kill training)

## Phase 3: Training (LLaMA-Factory)

### Install
```bash
git config --global http.version HTTP/1.1
git clone --depth 1 https://github.com/hiyouga/LLaMA-Factory.git
cd LLaMA-Factory
pip install -e ".[torch,metrics]"
```

### Register Dataset
Edit `data/dataset_info.json`, add:
```json
"my_dataset": {
  "file_name": "my_data.jsonl",
  "formatting": "sharegpt",
  "columns": {"messages": "messages"}
}
```

### Train Command
```bash
llamafactory-cli train \
    --stage sft --do_train true \
    --model_name_or_path Qwen/Qwen2.5-7B-Instruct \
    --dataset my_dataset --template qwen \
    --finetuning_type lora \
    --lora_target q_proj,v_proj,k_proj,o_proj,gate_proj,up_proj,down_proj \
    --lora_rank 16 --lora_alpha 32 --lora_dropout 0.05 \
    --output_dir /root/output/lora_model \
    --per_device_train_batch_size 2 \
    --gradient_accumulation_steps 8 \
    --learning_rate 1.0e-4 \
    --num_train_epochs 3 \
    --lr_scheduler_type cosine --warmup_ratio 0.1 \
    --logging_steps 10 --save_steps 100 --save_total_limit 3 \
    --bf16 --overwrite_output_dir
```

### Key Hyperparameters
- `lora_rank`: 16 (good for 200-500 samples, use 64 for 1000+)
- `learning_rate`: 1e-4 (standard for LoRA)
- `epochs`: 3 (2-5 range, more = overfit on small data)
- `batch_size * grad_accum`: effective batch = 16

## Phase 4: Web Deployment (Gradio)

### Architecture
```python
base_model + PeftModel(lora_weights) + system_prompt + keyword_filter → Gradio ChatInterface
```

### Topic Restriction (dual-layer)
1. **System prompt**: instruct model to only answer domain questions
2. **Keyword filter**: check user input against allowed topics list before sending to model
3. **Fallback response**: polite rejection for off-topic questions

### Launch
```python
demo.launch(server_name="0.0.0.0", server_port=7860)
# Access via AutoDL "自定义服务" button
```

## Model Base Recommendations
| Use Case | Base Model | Template |
|----------|-----------|----------|
| Chinese domain | Qwen2.5-7B-Instruct | qwen |
| English domain | Llama-3.1-8B-Instruct | llama3 |
| Bilingual | Qwen2.5-7B-Instruct | qwen |

## Cost Summary
- Data prep: 0 (your time)
- GPU rental: ¥3-8 per training run
- Model storage: ¥0.1/day when instance off
- Total: under ¥10 for a complete fine-tune + test cycle
