---
name: termux-phone-optimization
description: "Termux+PRoot手机端Hermes Agent极限优化方案"
version: 1.0.0
author: hermes-agent
license: MIT
platforms: [linux]
metadata:
  hermes:
    tags: [termux, android, mobile, optimization, bridge, tts, audio]
    related_skills: [hermes-agent]
---

# Termux手机端Hermes Agent极限优化

## 环境限制
- **无GPU**: 手机无NVIDIA显卡，不能跑本地大模型/图像生成
- **SSL问题**: PRoot环境HuggingFace等国外API SSL握手失败
- **网络受限**: 部分API需要代理或国内中转
- **内存有限**: 通常6-8GB，不能加载大模型

## 核心能力矩阵

### ✓ 可用能力
1. **TTS语音合成**: edge-tts（免费，多语言，expressive voices）
2. **音频处理**: ffmpeg混合、转换、剪辑
3. **文件传输**: bridge + HTTP服务器模式
4. **Web搜索**: Anysearch MCP
5. **浏览器自动化**: browser工具
6. **代码执行**: Python, shell, 数据处理
7. **API调用**: 国内API（DashScope, aiping等）

### ✗ 不可用能力
1. **本地大模型**: 无GPU，内存不足
2. **图像生成**: 需要GPU或付费API
3. **视频生成**: 需要GPU
4. **HuggingFace API**: SSL问题
5. **本地音乐生成**: HeartMuLa需要GPU

## 优化方案

### 1. 自动化工具脚本

**phone_bridge.py** - 手机命令执行
```bash
python3 /root/phone_bridge.py exec "ls -lh /sdcard/Download"
python3 /root/phone_bridge.py send /path/to/file.mp3
```

**tts_expressive.py** - 自然语音TTS
```bash
python3 /root/tts_expressive.py en "Hello world" output.mp3
python3 /root/tts_expressive.py zh "你好世界" output.mp3
python3 /root/tts_expressive.py sv "Hej världen" output.mp3
```
支持的语音：
- `en`: en-US-AvaNeural（自然女声）
- `zh`: zh-CN-XiaoyiNeural（年轻女声）
- `sv`: sv-SE-SofieNeural（瑞典女声）

**mix_audio.py** - 音频混合
```bash
python3 /root/mix_audio.py vocal.mp3 background.mp3 output.mp3
```

**upload.py** - 快速上传
```bash
python3 /root/upload.py /path/to/file.mp3
# 返回: https://files.catbox.moe/xxxxx.mp3
```

### 2. Bridge通信模式

PRoot ↔ Termux Native通过HTTP桥接：

```python
import subprocess, json

def termux_exec(cmd):
    """执行Termux命令"""
    result = subprocess.run(
        ["curl", "-s", "-X", "POST",
         "http://localhost:8765/exec", "-d", cmd],
        capture_output=True, text=True
    )
    return json.loads(result.stdout)

def send_to_phone(local_file):
    """发送文件到手机Download"""
    # 启动HTTP服务器
    subprocess.Popen(
        ["python3", "-m", "http.server", "9876",
         "--directory", "/root"]
    )
    # 通过bridge下载
    filename = os.path.basename(local_file)
    termux_exec(
        f"curl -s -o /storage/emulated/0/Download/{filename} "
        f"http://127.0.0.1:9876/{filename}"
    )
```

### 3. TTS最佳实践

**重要限制**: edge-tts是文字朗读（TTS），不是AI演唱。用户如需真正的AI唱歌，必须推荐Suno/Udio等在线服务。

**edge-tts参数调整**（不用SSML，会读XML标签）:
```python
communicate = edge_tts.Communicate(
    text,
    voice="en-US-AvaNeural",  # 或 zh-CN-XiaoyiNeural
    rate="-3%",      # 稍慢更自然
    pitch="+1Hz",    # 略高更柔和
    volume="+5%"     # 音量稍大
)
```

**诗歌/歌词生成流程**:
```bash
# 1. 生成TTS
python3 /root/tts_expressive.py en "lyrics text" vocal.mp3

# 2. 混合背景音乐
python3 /root/mix_audio.py vocal.mp3 bg_music.mp3 final.mp3

# 3. 上传分享
python3 /root/upload.py final.mp3
```

**文件分享工作流**:
1. 生成文件到 /root/
2. 启动HTTP服务器: `python3 -m http.server 9876 --directory /root`
3. 通过bridge下载到手机: `curl -s -o /storage/emulated/0/Download/文件名 http://127.0.0.1:9876/文件名`
4. 上传到catbox.moe: `python3 /root/upload.py /root/文件名`
5. 获取链接后分享到社交平台（全球可访问）

### 4. 模型选择建议

**当前配置**：qwen3.7-max（阿里云DashScope）
- 优点：中文能力强，响应快
- 缺点：创意/推理不如Claude/GPT-4

**推荐升级**（需要API key）：
- `claude-sonnet-4` - 平衡性能和价格
- `gpt-4o` - 综合能力强
- `deepseek-chat` - 国产便宜方案

切换方法：
```bash
hermes model
# 选择provider和model
```

### 5. 图像生成方案

由于无GPU，只能用API：

**方案1: DashScope（阿里云）**
```python
import dashscope
from dashscope import ImageSynthesis

# 需要DASHSCOPE_API_KEY
rsp = ImageSynthesis.call(
    model="wanx-v1",
    prompt="a cute cat",
    n=1
)
# 下载结果图片
```

**方案2: 免费API**
- Pollinations.ai: `https://image.pollinations.ai/prompt/your%20prompt`
- 无需API key，直接curl下载

**方案3: 付费API**
- OpenAI DALL-E
- Stability AI
- Midjourney API

### 6. 常见任务优化

**音乐生成（完整流程）**：
```bash
# 1. 写歌词
hermes chat -q "Write a love song about Miss Tea, 30 seconds"

# 2. 生成TTS
python3 /root/tts_expressive.py en "歌词内容" vocal.mp3

# 3. 混合背景
python3 /root/mix_audio.py vocal.mp3 bg.mp3 final.mp3

# 4. 上传分享
python3 /root/upload.py final.mp3
```

**文件批量传输**：
```bash
# 发送多个文件
for f in *.mp3; do
  python3 /root/phone_bridge.py send "$f"
done
```

### 7. 性能优化技巧

1. **并行执行**: 用`execute_code`批量调用工具
2. **缓存结果**: 长任务结果存文件，避免重复生成
3. **压缩传输**: 大文件先gzip再传输
4. **HTTP服务器复用**: 一个HTTP服务器服务多个文件

### 8. 故障排查

**Bridge连接失败**：
```bash
# 检查Termux bridge是否运行
curl -s http://localhost:8765/exec -d "echo test"

# 重启bridge（在Termux native执行）
pkill -f termux-bridge
# 重新运行bridge脚本
```

**TTS生成慢**：
```bash
# 使用更短的文本
# 或换用gtts（更快但质量低）
from gtts import gTTS
gTTS("text", lang="en").save("out.mp3")
```

**上传失败**：
```bash
# 重试或换用其他服务
# 0x0.st（已下线）
# transfer.sh（SSL问题）
# catbox.moe（推荐）
```

## 工具位置

所有脚本在 `/root/`：

**音频/语音**:
- `tts_expressive.py` - 多语言TTS（英/中/瑞典语）
- `mix_audio.py` - 音频混合（人声+背景）

**图像**:
- `img_gen.py` - AI图像生成（Pollinations.ai免费，全球可访问）
- `qr_gen.py` - 二维码生成（qrcode[pil]）
- `chart.py` - 数据图表生成（PIL，无需matplotlib）

**文档**:
- `pdf_tool.py` - PDF合并/提取（pypdf）
- `convert_file.py` - 格式转换（图片PIL/音频视频ffmpeg）
- `web_save.py` - 网页内容提取保存（bs4+lxml）

**手机通信**:
- `phone_bridge.py` - Termux bridge命令+文件传输
- `upload.py` - 上传到catbox.moe
- `batch_tool.py` - 批量文件操作

**工具**:
- `translate.py` - 多语言翻译（MyMemory API免费）
- `gen.py` - 密码/UUID/Token生成
- `monitor.py` - 系统资源监控（psutil，无root）

## 局限性承认

手机端Hermes Agent的物理限制：
1. **无法生成真正的AI音乐**: TTS只是朗读，不是唱歌。真正唱歌需要Suno/Udio等在线服务
2. **无法生成本地图像**: 需要付费API或在线服务
3. **复杂任务慢**: 手机CPU比桌面慢3-5倍
4. **存储空间有限**: 大文件及时清理

## 与桌面版对比

| 功能 | 手机版 | 桌面版 |
|------|--------|--------|
| TTS | ✓ edge-tts | ✓ + 更多选择 |
| 图像生成 | API only | ✓ 本地Stable Diffusion |
| 音乐生成 | ✗ TTS only | ✓ HeartMuLa/MusicGen |
| 代码执行 | ✓ | ✓ |
| 视频处理 | 基本 | ✓ 完整 |
| 本地大模型 | ✗ | ✓ (需GPU) |
| 浏览器 | ✓ | ✓ |
| 文件管理 | ✓ | ✓ |

## 未来优化方向

1. **Tailscale/ZeroTier**: 解决网络限制，访问更多API
2. **Termux:X11**: 图形界面支持
3. **Termux:Float**: 悬浮窗多任务
4. **更好的bridge**: WebSocket双向通信
5. **本地小模型**: Phi-3, Gemma等轻量模型（需量化）
