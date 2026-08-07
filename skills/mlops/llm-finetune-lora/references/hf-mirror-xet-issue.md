# hf-mirror.com + xet Storage Authentication Failure

## Symptom
Model download fails with:
```
RuntimeError: Task error: File reconstruction error: CAS Client Error: 
Request error: HTTP status client error (401 Unauthorized), 
domain: https://cas-server.xethub.hf.co/v2/reconstructions/...
```

## Cause
- `huggingface_hub` v1.24+ uses **xet storage** by default for large model files
- xet storage requires authentication even for public models
- `hf-mirror.com` doesn't properly proxy xet authentication
- Small files (config.json, tokenizer) download fine from regular storage
- Large files (model-*.safetensors) fail because they're on xet storage

## Fix
Set environment variable to disable xet storage:
```bash
export HF_HUB_DISABLE_XET=1
```

This forces fallback to traditional blob storage, which hf-mirror handles correctly.

## Full Training Launch Command
```bash
screen -dmS train bash -c 'export PATH=/root/miniconda3/bin:$PATH && \
  export HF_ENDPOINT=https://hf-mirror.com && \
  export HF_HUB_DISABLE_XET=1 && \
  cd /root && \
  llamafactory-cli train /root/train_config.yaml > /root/train.log 2>&1'
```

## Verification
- Config/tokenizer files: ~1MB total (regular storage)
- Model weights: ~14GB for Qwen2.5-7B (xet storage without the fix)
- After fix: weights download via traditional blob URLs, no auth needed

## Version Info
- Observed with: huggingface_hub v1.24.0
- Likely affects all versions using xet storage (v1.20+)
- AutoDL images with recent PyTorch typically have this version