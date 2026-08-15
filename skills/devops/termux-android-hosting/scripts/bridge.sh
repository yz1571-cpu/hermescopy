#!/data/data/com.termux/files/usr/bin/bash
# Hermes Bridge v3 - HTTP 服务器版
# 在原生 Termux 中运行（不要在 PRoot 里运行）
#
# 用法: bash ~/bridge.sh
# 
# 首次运行会自动安装 termux-api（弹窗点允许）
# 启动后在端口 8765 监听 HTTP POST 请求，执行命令并返回 JSON 结果
#
# 重要：PRoot 使用 overlay 文件系统，PRoot 里的写操作对原生 Termux 不可见。
# 因此文件通信方案不可靠，必须用网络通信（HTTP over localhost）。

# 检查并安装 termux-api
if ! command -v termux-toast &>/dev/null; then
    echo "[Bridge] 正在安装 termux-api..."
    pkg install -y termux-api
fi

echo "========================================="
echo "  Hermes Bridge v3 (HTTP) 已启动"
echo "  监听端口: 8765"
echo "  等待 PRoot 中的 Hermes Agent 发送指令..."
echo "  按 Ctrl+C 停止"
echo "========================================="

python3 << 'PYEOF'
import http.server
import subprocess
import json
import sys

class BridgeHandler(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        content_length = int(self.headers.get('Content-Length', 0))
        cmd = self.rfile.read(content_length).decode('utf-8')
        
        print(f"[Bridge] 收到命令: {cmd}")
        sys.stdout.flush()
        
        try:
            result = subprocess.run(
                cmd, shell=True, capture_output=True, text=True, timeout=30
            )
            response = json.dumps({
                "stdout": result.stdout,
                "stderr": result.stderr,
                "exit_code": result.returncode
            })
            print(f"[Bridge] 完成 (exit={result.returncode})")
            sys.stdout.flush()
        except subprocess.TimeoutExpired:
            response = json.dumps({
                "stdout": "",
                "stderr": "Command timed out (30s)",
                "exit_code": -1
            })
            print("[Bridge] 超时!")
            sys.stdout.flush()
        except Exception as e:
            response = json.dumps({
                "stdout": "",
                "stderr": str(e),
                "exit_code": -1
            })
        
        self.send_response(200)
        self.send_header('Content-Type', 'application/json')
        self.end_headers()
        self.wfile.write(response.encode('utf-8'))
    
    def do_GET(self):
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b"Bridge is alive!")
    
    def log_message(self, format, *args):
        pass  # 静默 HTTP 日志

server = http.server.HTTPServer(('0.0.0.0', 8765), BridgeHandler)
print("[Bridge] HTTP 服务器启动在端口 8765")
sys.stdout.flush()
server.serve_forever()
PYEOF
