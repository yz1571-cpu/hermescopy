#!/bin/bash
# AutoDL 一键训练 + 部署脚本模板
# 使用方法：上传到 /root/ 并运行 bash /root/run_all.sh

set -e
cd /root

echo "=== [1/6] 安装依赖 ==="
pip install -q gradio peft bitsandbytes 2>/dev/null

echo "=== [2/6] 安装 LLaMA-Factory ==="
if [ ! -d "LLaMA-Factory" ]; then
    git clone --depth 1 https://github.com/hiyouga/LLaMA-Factory.git
    cd LLaMA-Factory
    pip install -q -e ".[torch,metrics]" 2>/dev/null
    cd /root
fi

echo "=== [3/6] 验证 GPU ==="
python3 -c "import torch; print(f'GPU: {torch.cuda.get_device_name(0)}')"

echo "=== [4/6] 注册数据集 ==="
python3 << 'PYEOF'
import json

info_path = "/root/LLaMA-Factory/data/dataset_info.json"
with open(info_path, "r") as f:
    info = json.load(f)

# 修改为你的数据集名称
info["my_dataset"] = {
    "file_name": "my_train.jsonl",
    "formatting": "sharegpt",
    "columns": {"messages": "messages"}
}

with open(info_path, "w") as f:
    json.dump(info, f, indent=2, ensure_ascii=False)
print("数据集注册完成")
PYEOF

# 检查数据集
DATA_FILE="/root/LLaMA-Factory/data/my_train.jsonl"
if [ ! -f "$DATA_FILE" ]; then
    echo ""
    echo "=========================================="
    echo "  请先上传数据集到: $DATA_FILE"
    echo "=========================================="
    exit 1
fi

echo "=== [5/6] 开始训练 ==="
cd /root/LLaMA-Factory

llamafactory-cli train \
    --stage sft --do_train true \
    --model_name_or_path Qwen/Qwen2.5-7B-Instruct \
    --dataset my_dataset \
    --template qwen \
    --finetuning_type lora \
    --lora_target q_proj,v_proj,k_proj,o_proj,gate_proj,up_proj,down_proj \
    --lora_rank 16 --lora_alpha 32 --lora_dropout 0.05 \
    --output_dir /root/output/lora_model \
    --overwrite_output_dir \
    --per_device_train_batch_size 2 \
    --gradient_accumulation_steps 8 \
    --learning_rate 1e-4 \
    --num_train_epochs 3 \
    --lr_scheduler_type cosine \
    --warmup_ratio 0.1 \
    --logging_steps 10 \
    --save_steps 100 \
    --save_total_limit 3 \
    --bf16

echo ""
echo "=== [6/6] 训练完成！==="
echo "下一步: 运行 bash /root/web_chat.sh 启动对话"
