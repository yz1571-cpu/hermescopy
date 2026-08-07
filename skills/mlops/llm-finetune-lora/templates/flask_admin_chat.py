"""
Flask Web Chat with Admin Correction Loop
- Ollama backend for local inference
- Admin mode: correct wrong answers, auto-save as training data
- Export corrections for LoRA retraining on AutoDL

Usage:
  pip install flask
  python flask_admin_chat.py
  # Open http://localhost:5000
  # Admin password: change ADMIN_PASSWORD below
"""
import os, json, time, hashlib, urllib.request
from datetime import datetime
from flask import Flask, render_template, request, jsonify

app = Flask(__name__)

# === Config ===
ADMIN_PASSWORD = "your_password_here"
OLLAMA_URL = "http://localhost:11434"
MODEL_NAME = "your_model"  # Ollama model name

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_DIR = os.path.join(BASE_DIR, "data")
CORRECTIONS_FILE = os.path.join(DATA_DIR, "corrections.jsonl")
ORIGINAL_DATA_FILE = os.path.join(DATA_DIR, "original_train.jsonl")
EXPORT_DIR = os.path.join(DATA_DIR, "export")
os.makedirs(EXPORT_DIR, exist_ok=True)

admin_sessions = set()

SYSTEM_PROMPT = """You are a domain expert. Answer questions about [YOUR DOMAIN].
Be precise, cite sources when possible. If off-topic, say so honestly."""


def gen_token(password):
    ts = str(int(time.time()) // 3600)
    return hashlib.sha256(f"{password}:{ts}".encode()).hexdigest()[:16]


def is_admin(token):
    return token in admin_sessions


def call_ollama(question):
    payload = json.dumps({
        "model": MODEL_NAME,
        "messages": [
            {"role": "system", "content": SYSTEM_PROMPT},
            {"role": "user", "content": question}
        ],
        "stream": False,
        "options": {"temperature": 0.7, "top_p": 0.9, "num_predict": 1024}
    }).encode("utf-8")
    req = urllib.request.Request(
        f"{OLLAMA_URL}/api/chat",
        data=payload,
        headers={"Content-Type": "application/json"}
    )
    try:
        with urllib.request.urlopen(req, timeout=120) as resp:
            return json.loads(resp.read().decode("utf-8"))["message"]["content"]
    except Exception as e:
        return f"[Inference error: {e}]"


def save_correction(question, original, corrected, ctype):
    entry = {
        "messages": [
            {"role": "user", "content": question},
            {"role": "assistant", "content": corrected}
        ],
        "meta": {
            "original_answer": original,
            "correction_type": ctype,
            "timestamp": datetime.now().isoformat()
        }
    }
    with open(CORRECTIONS_FILE, "a", encoding="utf-8") as f:
        f.write(json.dumps(entry, ensure_ascii=False) + "\n")
    return entry


def merge_and_export():
    """Merge original + corrections into one training JSONL."""
    lines = []
    for path in [ORIGINAL_DATA_FILE, CORRECTIONS_FILE]:
        if not os.path.exists(path):
            continue
        with open(path, "r", encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if not line:
                    continue
                entry = json.loads(line)
                lines.append(json.dumps({"messages": entry["messages"]}, ensure_ascii=False))
    if not lines:
        return None, 0
    ts = datetime.now().strftime("%Y%m%d_%H%M%S")
    out = os.path.join(EXPORT_DIR, f"train_{ts}.jsonl")
    with open(out, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    return out, len(lines)


# === Routes ===

@app.route("/")
def index():
    # Inline HTML — replace with render_template("index.html") if you have one
    return INDEX_HTML


@app.route("/api/chat", methods=["POST"])
def chat():
    q = request.json.get("question", "").strip()
    if not q:
        return jsonify({"error": "empty"}), 400
    return jsonify({"answer": call_ollama(q), "question": q})


@app.route("/api/admin/login", methods=["POST"])
def login():
    pw = request.json.get("password", "")
    if pw != ADMIN_PASSWORD:
        return jsonify({"success": False}), 401
    token = gen_token(pw)
    admin_sessions.add(token)
    return jsonify({"success": True, "token": token})


@app.route("/api/admin/correct", methods=["POST"])
def correct():
    token = request.headers.get("X-Admin-Token", "")
    if not is_admin(token):
        return jsonify({"error": "unauthorized"}), 401
    d = request.json
    save_correction(d["question"], d.get("original_answer", ""), d["corrected_answer"], d.get("type", "fix"))
    count = sum(1 for _ in open(CORRECTIONS_FILE, encoding="utf-8")) if os.path.exists(CORRECTIONS_FILE) else 0
    return jsonify({"success": True, "total_corrections": count})


@app.route("/api/admin/export", methods=["POST"])
def export():
    token = request.headers.get("X-Admin-Token", "")
    if not is_admin(token):
        return jsonify({"error": "unauthorized"}), 401
    path, n = merge_and_export()
    if not path:
        return jsonify({"error": "no data"}), 400
    return jsonify({"success": True, "file": path, "total_samples": n})


# === Inline HTML (replace with template file if preferred) ===
INDEX_HTML = """<!DOCTYPE html>
<html><head><meta charset="UTF-8"><title>Chat</title>
<style>
body{font-family:sans-serif;background:#1a1a2e;color:#e0e0e0;margin:0;height:100vh;display:flex;flex-direction:column}
.hdr{background:#16213e;padding:12px 24px;display:flex;justify-content:space-between;border-bottom:1px solid #0f3460}
.hdr h1{font-size:18px;color:#e94560;margin:0}
.chat{flex:1;overflow-y:auto;padding:20px}
.msg{max-width:80%;padding:12px 16px;border-radius:12px;margin:8px 0;line-height:1.6;white-space:pre-wrap}
.msg.u{margin-left:auto;background:#0f3460;border-bottom-right-radius:4px}
.msg.b{background:#16213e;border:1px solid #0f3460;border-bottom-left-radius:4px}
.inp{padding:16px;background:#16213e;display:flex;gap:10px;border-top:1px solid #0f3460}
.inp input{flex:1;background:#1a1a2e;color:#e0e0e0;border:1px solid #0f3460;border-radius:8px;padding:12px}
.inp button{background:#e94560;color:#fff;border:none;padding:12px 24px;border-radius:8px;cursor:pointer}
</style></head><body>
<div class="hdr"><h1>Domain Chat</h1></div>
<div class="chat" id="c"></div>
<div class="inp">
<input id="q" placeholder="Ask..." onkeydown="if(event.key==='Enter')send()">
<button onclick="send()">Send</button>
</div>
<script>
function addMsg(t,cls){const d=document.createElement('div');d.className='msg '+cls;d.textContent=t;document.getElementById('c').appendChild(d);d.scrollIntoView();return d}
async function send(){
  const q=document.getElementById('q').value.trim();if(!q)return;
  document.getElementById('q').value='';addMsg(q,'u');
  const t=addMsg('Thinking...','b');
  const r=await fetch('/api/chat',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({question:q})});
  const d=await r.json();t.remove();addMsg(d.answer,'b');
}
</script></body></html>"""


if __name__ == "__main__":
    print(f"Starting on http://localhost:5000")
    print(f"Admin password: {ADMIN_PASSWORD}")
    app.run(host="0.0.0.0", port=5000, debug=True)
