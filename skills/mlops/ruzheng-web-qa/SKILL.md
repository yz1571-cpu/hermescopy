---
name: ruzheng-web-qa
description: "LoRA微调模型本地Web部署：Ollama+Flask问答系统，管理员纠错+自动重训练流水线。"
tags: [ollama, flask, lora, web-qa, fine-tuning, deployment]
trigger: LoRA部署 | 微调模型上线 | 网页问答 | 儒政web | 管理员纠错
---

# 微调模型本地Web问答系统

## 触发条件
LoRA训练完成后，用户要把模型部署成本地可使用的网页问答系统。

## 架构
```
Flask后端 (app.py)
├── /chat API → Ollama推理
├── /admin 管理员模式 → 纠正回答 → 存训练数据
└── 单页面前端 (templates/index.html)

Ollama (本地推理)
├── 基座模型: qwen2.5:7b
└── Modelfile: system prompt定义角色
```

## 主要步骤

### 1. 创建Ollama模型
```dockerfile
# Modelfile
FROM qwen2.5:7b
SYSTEM """你是一个精通儒家政治哲学的学者..."""
PARAMETER temperature 0.7
PARAMETER top_p 0.9
PARAMETER num_predict 1024
```
```bash
ollama create ruzheng -f Modelfile
```

### 2. Flask后端骨架
```python
from flask import Flask, render_template, request, jsonify
import requests

app = Flask(__name__)
ADMIN_PASSWORD = "your_password"

@app.route('/')
def index():
    return render_template('index.html')

@app.route('/chat', methods=['POST'])
def chat():
    data = request.json
    question = data['question']
    resp = requests.post('http://localhost:11434/api/chat', json={
        'model': 'ruzheng',
        'messages': [{'role': 'user', 'content': question}],
        'stream': False
    })
    answer = resp.json()['message']['content']
    return jsonify({'answer': answer})

@app.route('/admin/correct', methods=['POST'])
def correct():
    """管理员纠正回答，自动存为训练数据"""
    data = request.json
    qa = {'instruction': data['question'], 'input': '', 'output': data['corrected_answer']}
    with open('data/corrections.json', 'a') as f:
        f.write(json.dumps(qa, ensure_ascii=False) + '\n')
    return jsonify({'status': 'saved'})
```

### 3. 训练数据格式（关键！）

**正确格式** — Alpaca Q&A对：
```json
{"instruction": "封建制和郡县制的根本区别是什么？", "input": "", "output": "封建制的核心是...（用你自己的口语化表达）"}
```

**错误格式** — 直接切论文段落：
```json
{"instruction": "制度精神", "input": "", "output": "【L4】制度精神与经权辩证 ── 伦理的延伸..."}
```
后者导致模型只会吐原文格式，不会"回答"问题。

### 4. 重训练打包上传
```bash
# 打包adapter
tar czf adapter.tar.gz output_dir/
# 上传AutoDL
scp -P port adapter.tar.gz root@host:/root/
# 远程启动训练
screen -dmS train bash -c 'llamafactory-cli train config.yaml > train.log 2>&1'
```

### 5. 启动服务
```bash
cd ruzheng_web && python app.py
# 访问 http://localhost:5000
```

## 坑点
- CPU跑7B模型首token加载8-15秒，不是bug
- 训练数据必须是真正的Q&A对，答案用口语化表达
- Ollama的Modelfile不支持直接挂载LoRA adapter（需要合并或转GGUF）
- Flask默认端口5000，如果被占用换5001
- 管理员纠错积累够50条以上再重训练

## 目录结构
```
ruzheng_web/
├── app.py
├── Modelfile
├── templates/
│   └── index.html
├── data/
│   ├── corrections.json    # 管理员纠错积累
│   └── train_data.json     # 合并后的训练集
└── static/
```
