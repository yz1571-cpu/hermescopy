# AutoDL Cloud GPU Quick Reference

## Pricing (2026-07)

| GPU | VRAM | Price/hr | Notes |
|-----|------|----------|-------|
| vGPU-32GB | 32GB | ¥1.58 | Cheapest, shared GPU |
| RTX 4090 | 24GB | ¥2.18 | Best value for 7B LoRA |
| RTX 5090 | 32GB | ¥2.88 | Blackwell, needs CUDA 12.8+ |
| RTX PRO 6000 | 96GB | ¥5.98 | Overkill for 7B |

## CUDA Version Pitfalls

- **RTX 5090 (Blackwell)**: MUST use CUDA 12.8+ image. CUDA 12.4 will fail.
- **RTX 4090 (Ada Lovelace)**: CUDA 12.x works fine (12.4, 12.8 both OK)
- Always check GPU architecture before selecting image

## Image Selection

Pick PyTorch 2.x+ with matching CUDA:
- 5090: `PyTorch / 2.8.0 / 3.12 / 12.8`
- 4090: `PyTorch / 2.5.1 / 3.12 / 12.4` (or newer)

## Survival Workflow

```bash
# 1. Connect via SSH or JupyterLab terminal
ssh -p <port> root@<host>

# 2. Start a screen session (survives disconnect)
screen -S train

# 3. Install LLaMA-Factory
git clone https://github.com/hiyouga/LLaMA-Factory.git
cd LLaMA-Factory
pip install -e ".[torch,metrics]"

# 4. Upload data (via JupyterLab drag-drop or scp)
scp -P <port> data.jsonl root@<host>:/root/LLaMA-Factory/data/

# 5. Register dataset in data/dataset_info.json, then train
llamafactory-cli train \
  --stage sft \
  --model_name_or_path Qwen/Qwen2.5-7B-Instruct \
  --dataset my_data \
  --finetuning_type lora \
  --lora_rank 16 \
  --output_dir /root/output \
  --per_device_train_batch_size 2 \
  --gradient_accumulation_steps 8 \
  --learning_rate 1e-4 \
  --num_train_epochs 3 \
  --save_steps 200 \
  --overwrite_output_dir

# 6. Detach screen: Ctrl+A then D
# 7. Reconnect: screen -r train

# 8. Download trained model
tar czf /root/lora_model.tar.gz /root/output
scp -P <port> root@<host>:/root/lora_model.tar.gz ./

# 9. SHUTDOWN when done! (shutdown = only storage fee, not GPU fee)
```

## Cost Estimates for 7B LoRA

| Data size | Epochs | 4090 time | 5090 time | Cost (4090) |
|-----------|--------|-----------|-----------|-------------|
| 500 samples | 3 | ~30min | ~20min | ¥1.1 |
| 2000 samples | 3 | ~1.5hr | ~1hr | ¥3.3 |
| 5000 samples | 3 | ~3hr | ~2hr | ¥6.5 |

## Budget Tips

- ¥5 budget is enough for 7B LoRA with ≤2000 samples
- ¥10 budget handles 5000+ samples comfortably
- Shutdown immediately after training completes
- Instances auto-release after 15 days of continuous shutdown
