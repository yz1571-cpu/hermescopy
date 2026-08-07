#!/bin/bash
# Gradio Web Chat 部署模板
# 训练完成后运行: bash /root/web_chat.sh

cd /root
pip install -q gradio 2>/dev/null

cat > /root/web_chat.py << 'PYEOF'
import torch
import gradio as gr
from transformers import AutoModelForCausalLM, AutoTokenizer
from peft import PeftModel

MODEL_NAME = "Qwen/Qwen2.5-7B-Instruct"
LORA_PATH = "/root/output/lora_model"

# 修改为你的领域系统提示词
SYSTEM_PROMPT = """你是一位专业的领域专家。只回答相关问题。
如果问题不相关，回复："抱歉，我只讨论X领域的问题。"
"""

# 修改为你的领域关键词
ALLOWED_TOPICS = ["关键词1", "关键词2", "关键词3"]

print("加载模型...")
tokenizer = AutoTokenizer.from_pretrained(MODEL_NAME, trust_remote_code=True)
base_model = AutoModelForCausalLM.from_pretrained(
    MODEL_NAME, torch_dtype=torch.bfloat16, device_map="auto", trust_remote_code=True
)
model = PeftModel.from_pretrained(base_model, LORA_PATH)
model.eval()
print("模型加载完成！")

def is_relevant(question):
    q = question.lower()
    if len(q) < 5:
        return True
    for topic in ALLOWED_TOPICS:
        if topic in q:
            return True
    if any(kw in q for kw in ["怎么", "如何", "为什么", "什么", "是不是"]):
        return True
    return False

def chat(message, history):
    if not is_relevant(message):
        return "抱歉，我只讨论相关问题。"

    messages = [{"role": "system", "content": SYSTEM_PROMPT}]
    for h_msg, h_reply in history:
        messages.append({"role": "user", "content": h_msg})
        messages.append({"role": "assistant", "content": h_reply})
    messages.append({"role": "user", "content": message})

    text = tokenizer.apply_chat_template(messages, tokenize=False, add_generation_prompt=True)
    inputs = tokenizer([text], return_tensors="pt").to(model.device)

    with torch.no_grad():
        outputs = model.generate(
            **inputs, max_new_tokens=1024, temperature=0.7,
            top_p=0.9, repetition_penalty=1.15, do_sample=True
        )

    new_tokens = outputs[0][inputs["input_ids"].shape[1]:]
    return tokenizer.decode(new_tokens, skip_special_tokens=True)

with gr.Blocks(title="领域问答", theme=gr.themes.Soft()) as demo:
    gr.Markdown("# 📚 领域问答系统")
    gr.ChatInterface(fn=chat, examples=["示例问题1", "示例问题2"])

demo.launch(server_name="0.0.0.0", server_port=7860, share=False)
PYEOF

echo "=== 启动网页对话 ==="
echo "访问: AutoDL实例页面 → 自定义服务"
python3 /root/web_chat.py
