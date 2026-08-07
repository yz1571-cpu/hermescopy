---
name: llama-factory-autodl
description: LLaMA-Factory training on AutoDL cloud GPU — pitfalls and working commands.
tags: [llm, finetuning, lora, autodl, llama-factory]
---

# LLaMA-Factory on AutoDL

## Key Pitfalls

### v0.9.5 does NOT support YAML config files
`llamafactory-cli train /path/to/config.yaml` silently ignores the file and fails with "Please provide model_name_or_path". Must pass all args as CLI flags:
```bash
llamafactory-cli train --model_name_or_path ... --stage sft --do_train true ...
```

### Model download fails via hf-mirror (xet storage 401)
huggingface_hub 1.24+ uses xet storage by default. hf-mirror.com returns 401 for xet CAS endpoints. Fix:
```bash
export HF_HUB_DISABLE_XET=1
export HF_ENDPOINT=https://hf-mirror.com
```

### OOM during preprocessing (system RAM, not GPU)
`--preprocessing_num_workers 16` spawns 16 workers each loading the model into RAM → OOM kill. Fix:
```bash
--preprocessing_num_workers 1
```
213 samples × 2048 cutoff_len is fine with 1 worker.

## Working Command Template

```bash
export HF_ENDPOINT=https://hf-mirror.com
export HF_HUB_DISABLE_XET=1
cd /root

llamafactory-cli train \
  --model_name_or_path Qwen/Qwen2.5-7B-Instruct \
  --stage sft --do_train true --finetuning_type lora \
  --lora_target all --lora_rank 16 --lora_alpha 32 --lora_dropout 0.05 \
  --dataset confucian_governance --template qwen --cutoff_len 2048 \
  --preprocessing_num_workers 1 \
  --output_dir /root/autodl-tmp/output \
  --logging_steps 10 --save_steps 500 --plot_loss true --overwrite_output_dir true \
  --per_device_train_batch_size 2 --gradient_accumulation_steps 8 \
  --learning_rate 1.0e-4 --num_train_epochs 3.0 --lr_scheduler_type cosine \
  --warmup_ratio 0.1 --bf16 true --ddp_timeout 180000000 \
  --val_size 0.1 --per_device_eval_batch_size 2 --eval_strategy steps \
  --eval_steps 100
```

## Dataset Setup

data/dataset_info.json (relative to cwd, usually /root/):
```json
{
  "confucian_governance": {
    "file_name": "confucian_governance_train.jsonl",
    "formatting": "sharegpt",
    "columns": { "messages": "messages" },
    "tags": {
      "role_tag": "role",
      "content_tag": "content",
      "user_tag": "user",
      "assistant_tag": "assistant"
    }
  }
}
```

Data file goes in `/root/data/` (same dir as dataset_info.json).

## AutoDL Specifics
- Use `screen -dmS train bash -c '...'` for background training
- Model cache: `/root/.cache/huggingface/hub/`
- Logs to `/root/autodl-tmp/train.log` (persists across container restarts)
- Output to `/root/autodl-tmp/output` (persists)
