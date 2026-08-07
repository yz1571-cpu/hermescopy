---
name: llm-finetune-lora
description: "SFT fine-tuning with LoRA on cloud GPUs — data prep, training, and deployment."
version: 1.0.0
created: 2026-07-22
---

# LLM Fine-Tuning with LoRA

End-to-end workflow for supervised fine-tuning (SFT) with LoRA on cloud GPUs to inject domain-specific knowledge or values into a base model.

## When to Use
- User wants to fine-tune a model on specific topics/values/perspectives
- Training data is domain-specific (historical, ethical, political, domain expertise)
- Budget is limited (cloud GPU rental, not owned hardware)

## Pipeline Overview
1. **Data Preparation** → sharegpt JSONL format
2. **Cloud GPU Setup** → AutoDL (or similar)
3. **Training** → LLaMA-Factory + LoRA
4. **Deployment** → Gradio web interface

## Step 1: Data Preparation

### Format: sharegpt JSONL
```jsonl
{"messages": [{"role": "user", "content": "Question"}, {"role": "assistant", "content": "Answer with desired values/knowledge"}]}
```

### Data Quality Rules
- **Minimum 200 pairs** for visible effect, 500+ for stable results
- **Same topic, multiple angles**: "你怎么看民主" / "民主好不好" / "一人一票有什么问题" — teach the model to answer from different entry points
- **Answer length**: 100-200 chars per answer (not too short, not essay-length)
- **Write like a real person**, not templated responses
- **Cover breadth**: don't just do one subtopic, cover the full domain

### Pitfalls
- 60 pairs is too few — model memorizes rather than internalizes
- Over-fitting risk with <200 pairs: model outputs training data verbatim
- Multi-turn dialogue data improves flexibility (Q → A → follow-up → deeper A)
- Open-ended analysis questions ("分析宋朝灭亡原因") teach framework application, not just recall

### Reading Source Documents
- Read large documents **in one pass** (or 2 passes max) to save tokens
- Extract core arguments and convert to Q&A pairs
- Don't re-read sections — batch extraction in execute_code

## Step 2: Cloud GPU (AutoDL)

### Machine Selection
| GPU | Price/hr | Time for 7B LoRA | Best For |
|-----|----------|-------------------|----------|
| RTX 4090 24GB | ¥2.18 | ~1.5-2hr | Budget option |
| RTX 5090 32GB | ¥2.88 | ~1-1.5hr | Faster, more VRAM |

### CUDA Version Gotcha
- **RTX 5090 (Blackwell) requires CUDA 12.8+**
- RTX 4090 works with CUDA 12.4
- Always match image CUDA version to GPU architecture
- PyTorch image selection: pick latest PyTorch + matching CUDA

### Cost Management
- **Shut down immediately when not training** — storage fee is negligible, GPU fee burns
- 5 yuan is enough for one 7B LoRA training run
- Shut down after testing is done
- Instance auto-releases after 15 days of shutdown

## Step 3: Training

### Environment Setup (on AutoDL)

**Option A: pip install (simpler, but data dir is relative to cwd)**
```bash
pip install llamafactory[torch,metrics]
```
- `data/dataset_info.json` and data files must be in **current working directory** (e.g. `/root/data/`)
- Must `cd /root` before running `llamafactory-cli train`

**Option B: git clone (data dir is inside the repo)**
```bash
pip install -q gradio peft bitsandbytes
git clone --depth 1 https://github.com/hiyouga/LLaMA-Factory.git
cd LLaMA-Factory && pip install -q -e ".[torch,metrics]"
```
- `data/dataset_info.json` lives inside `LLaMA-Factory/data/`

### LLaMA-Factory Training Command

**v0.9.5+ IMPORTANT: YAML config files are NO LONGER supported as positional args.**
`llamafactory-cli train /root/train_config.yaml` will silently ignore the YAML and fail with `ValueError: Please provide model_name_or_path`. There is no `--config` flag either. **You MUST pass all parameters as CLI arguments.**

**CLI args (required for v0.9.5+):**
```bash
export HF_ENDPOINT=https://hf-mirror.com && export HF_HUB_DISABLE_XET=1 && cd /root && \
llamafactory-cli train \
    --model_name_or_path Qwen/Qwen2.5-7B-Instruct \
    --stage sft --do_train true \
    --finetuning_type lora \
    --lora_target all \
    --lora_rank 16 --lora_alpha 32 --lora_dropout 0.05 \
    --dataset confucian_governance \
    --template qwen \
    --cutoff_len 2048 \
    --preprocessing_num_workers 16 \
    --output_dir /root/autodl-tmp/output \
    --logging_steps 10 --save_steps 500 \
    --plot_loss true --overwrite_output_dir true \
    --per_device_train_batch_size 2 \
    --gradient_accumulation_steps 8 \
    --learning_rate 1.0e-4 \
    --num_train_epochs 3.0 \
    --lr_scheduler_type cosine \
    --warmup_ratio 0.1 \
    --bf16 true \
    --ddp_timeout 180000000 \
    --val_size 0.1 --per_device_eval_batch_size 2 \
    --eval_strategy steps --eval_steps 100
```

Use `--lora_target all` instead of listing individual projections — cleaner and equivalent for Qwen2.5.

Wrap in screen for background training:
```bash
screen -dmS train bash -c '<above command> > /root/autodl-tmp/train.log 2>&1'
```

### Model Download

**Primary: hf-mirror**
```bash
export HF_ENDPOINT=https://hf-mirror.com && export HF_HUB_DISABLE_XET=1
```
This is set inline with the training command. If download stalls at 0% or fails, use ModelScope fallback.

**Fallback: ModelScope (domestic CDN, more reliable from China)**
```bash
pip install modelscope -q
python -c "from modelscope import snapshot_download; snapshot_download('Qwen/Qwen2.5-7B-Instruct', local_dir='/root/autodl-tmp/Qwen2.5-7B-Instruct')"
```
Then use `--model_name_or_path /root/autodl-tmp/Qwen2.5-7B-Instruct` (local path instead of HF ID).
~15GB takes ~15 min on AutoDL. Use `screen -dmS download` for background download.

### Dataset Registration

**For pip-installed LLaMA-Factory:**
```bash
mkdir -p /root/data
cp /root/my_train.jsonl /root/data/
```
Then create `/root/data/dataset_info.json`:
```json
{
  "my_dataset": {
    "file_name": "my_train.jsonl",
    "formatting": "sharegpt",
    "columns": {"messages": "messages"}
  }
}
```

### Interpreting Training Results

**Benchmark (Qwen2.5-7B-Instruct, LoRA rank 16, 213 pairs, lr=1e-4):**
- 3 epochs → train_loss ~3.5, eval_loss ~3.5 = **underfitting** (model barely learned)
- Training completed in ~53 seconds = too fast, not enough iterations
- Loss 3.5 is near random prediction level for a 7B model

**Epoch guidelines for small datasets:**
| Pairs | Epochs | Expected Loss | Notes |
|-------|--------|---------------|-------|
| 200-300 | 10-20 | 1.0-2.0 | Need more repetitions to learn |
| 500-1000 | 5-10 | 1.0-1.5 | Sweet spot |
| 1000+ | 3-5 | 0.8-1.5 | Standard, 3 epochs works |

**Learning rate for small data:** Try 5e-4 or 1e-3 with 10+ epochs (1e-4 is too conservative for <500 pairs).

**Overfit vs underfit signals:**
- train_loss << eval_loss → overfitting (too many epochs or too few pairs)
- train_loss ≈ eval_loss ≈ high → underfitting (too few epochs or low lr)
- train_loss ≈ eval_loss ≈ low → good fit

### Pitfalls
- Use `screen` or `tmux` for long training — SSH disconnect won't kill training
- `--save_steps 100` enables checkpoint resume if interrupted
- `--overwrite_output_dir` prevents "directory exists" errors on re-run
- **hf-mirror.com + xet storage 401 error**: huggingface_hub v1.x uses xet storage by default, which fails with 401 on hf-mirror. **Fix: `export HF_HUB_DISABLE_XET=1`** before training. Without this, model weight download fails with `CAS Client Error: 401 Unauthorized`.
- **warmup_ratio deprecated** in newer transformers — use `warmup_steps` instead (or ignore the warning, it still works).
- **screen with complex bash -c** can silently fail — for debugging, run foreground first to see real errors.
- **AutoDL reboot clears all processes** but `/root/autodl-tmp/` data persists. After reboot: re-download model if needed, restart training.
- **Chained automation pattern**: write a monitor script that polls for download completion, then auto-launches training in a new screen. Example: `while ! grep -q "DONE" download.log; do sleep 30; done; screen -dmS train bash run_train.sh`

## Step 4: Deployment

### Gradio Web Interface
- Load base model + LoRA adapter with PeftModel
- Use system prompt to restrict topic scope
- Add keyword filter as first-line defense for off-topic questions
- Launch on port 7860 — AutoDL auto-maps this to custom service URL

### Topic Restriction (Two Layers)
1. **System prompt**: Tell model to only answer domain questions
2. **Keyword filter**: Check user input against allowed topics list before sending to model

### What Fine-Tuning Actually Achieves
- ✅ Model answers using your framework/perspective on covered topics
- ✅ Can articulate your arguments clearly when prompted
- ❌ Does not truly "believe" — pattern matching, not conviction
- ❌ Uncovered questions revert to base model values
- ❌ 213 pairs causes some rigidity — model parrots training data rather than reasoning flexibly

### Improving Results
- Add 500+ pairs for flexibility
- Include adversarial questions ("反驳你的观点") with strong rebuttals
- Add comparative questions ("X和Y哪个更好") to teach relative judgment
- Include follow-up dialogue to teach depth
