---
name: audio-style-transfer
description: "音频风格转换：用Python+SciPy把一首歌改成另一首歌的音效风格（频谱重塑、变速、饱和、混响）"
tags: [audio, ffmpeg, scipy, wav, eq, style-transfer]
---

# 音频风格转换

## 触发条件
- 用户要求把一首歌改成另一首歌的风格
- 用户要求修改音频EQ/频谱/音效
- 用户要求音频风格化处理

## 工作流

### 1. 分析参考音频
```python
import numpy as np, wave
from scipy import signal
from scipy.fft import fft, fftfreq

with wave.open('reference.wav', 'rb') as wf:
    frames = wf.readframes(wf.getnframes())
    sr = wf.getframerate()
    audio = np.frombuffer(frames, dtype=np.int16).astype(np.float32) / 32768.0
```
- FFT分析频段能量分布（超低频20-60Hz, 低频60-250Hz, 中低250-500Hz, 中频500-2kHz, 中高频2k-4kHz, 高频4k+）
- BPM估算：低通滤波 → 自相关 → 峰值间距 → 60/周期
- 动态包络：分段RMS → dBFS

### 2. 风格转换步骤

#### 变速（匹配目标BPM）
```python
speed_factor = target_bpm / source_bpm
new_length = int(len(audio) / speed_factor)
indices = np.linspace(0, len(audio)-1, new_length)
audio = np.interp(indices, np.arange(len(audio)), audio)
```
注意：简单插值变速会同时改变音高。如需保持音高，需用rubberband或librosa的time_stretch。

#### 频谱重塑（EQ）
```python
nyquist = sr / 2
# 频段提取 + 增益
b, a = signal.butter(2, [low/nyquist, high/nyquist], btype='band')
band = signal.filtfilt(b, a, audio) * gain_factor
```
典型"重低音沉闷"风格：
- 超低频(20-60Hz): ×3.0
- 低频(60-250Hz): ×1.2
- 中低频(250-500Hz): ×0.8
- 中频(500-2kHz): ×0.4
- 高频(2kHz+): ×0.1

#### 饱和效果（模拟磁带/Lo-Fi）
```python
audio = np.tanh(audio * 1.5) / 1.5
```

#### 简单混响（延迟叠加）
```python
delay_ms = 80  # 毫秒
delay_samples = int(sr * delay_ms / 1000)
delay = np.zeros_like(audio)
delay[delay_samples:] = audio[:-delay_samples] * 0.3
audio = audio + delay
```

#### 归一化
```python
audio = audio / np.max(np.abs(audio)) * 0.9
```

### 3. 格式转换与传输
```bash
# WAV → M4A (AAC压缩，体积小10倍)
ffmpeg -i output.wav -c:a aac -b:a 128k output.m4a

# 传到手机（通过bridge HTTP）
cd /root && python3 -m http.server 8080 &
# bridge执行: curl -o ~/storage/shared/Download/output.m4a http://localhost:8080/output.m4a
```

## 陷阱

### 参考音频获取
- **必须从用户指定的视频直接提取**：用ffmpeg -i video.mp4 -vn -ar 44100 -ac 1 提取。绝对不要从其他来源找"类似"音频
- **B站短链接陷阱**：不同b23.tv短链接可能都解析到同一BV号视频。用ffprobe验证时长，用ffprobe -show_entries format=duration确认
- **B站合集陷阱**：yt-dlp --yes-playlist 可能只下到1P，因为B站API不返回完整anthology。用-F先检查可用格式和P数
- **B站未登录只有低码率音频**（通常66-90kbps m4a），20秒视频就只有20秒音频，不会更长

### 音频识曲（不推荐依赖）
- **audd.io对中文歌/短片段识别极不准确**：20秒片段返回null，68秒片段返回完全错误的英文歌。不要信任其结果
- **shazamio安装困难**：pip install在ARM64上常超时（>60s），依赖链复杂
- **音频识曲失败后不要浪费时间**：如果API返回null，不要转去搜索引擎猜歌名。直接问用户，或者接受只有短片段的事实
- 结论：目前没有可靠的免费API能识别20秒短视频BGM。如果用户不知道歌名，就只能用短片段

### 处理策略
- **对比分析可以截取等长片段**（方便A/B对比），但**最终输出必须处理完整歌曲**！不要只处理截取片段
- 工作流：截取等长 → 分析频谱差异 → 对完整歌曲应用相同变换参数
- **用户不要zip**：文件直接放Download目录，别打包

### EQ与效果
- **EQ变化必须极端才能听出区别**：×1.5增益几乎无感知，×3-5才能明显感知。中频需降到×0.15才能感觉"闷"
- **变速要激进**：0.92几乎无感，0.875微妙，0.75才能听出慢速感
- **混响要多层**：单个80ms延迟不够，用4层(50/120/200/350ms)才能产生空旷感
- scipy.signal.butter滤波器阶数太高会不稳定，用order=2-4
- 简单插值变速会改变音高，如果需要保持音高需用专业库

### 文件传输
- bridge传文件：base64方案对大文件不可行（>2MB就太大），用HTTP服务器方案
- **传输方式**：cd /root开HTTP 8080 → bridge执行curl下载多个文件，比zip+解压更直接
- WAV文件大（~23MB/分钟@44.1kHz mono），及时转AAC/M4A

### YouTube下载
- YouTube现在需要deno JS runtime才能下载（否则403 Forbidden）
- deno安装：curl -fsSL https://deno.land/install.sh | sh，但在ARM64 Termux上可能超时（>60s）
- 备选：apt install deno 或用 --js-runtimes node（如果node已装）

### 2.5. 自适应频谱匹配（正确方法）
不要盲目套用固定增益倍数。正确做法：
1. 分析参考音频的真实频谱分布（各频段占比）
2. 计算每个频段需要的增益：gain = sqrt(target_pct / source_pct)
3. 用带通滤波器提取各频段，乘以对应增益，叠加

```python
target_pcts = [7.5, 27.7, 8.6, 47.6, 5.3, 3.3]  # 从参考音频FFT得出
bands_def = [('超低频',20,60),('低频',60,250),('中低',250,500),('中频',500,2000),('中高',2000,4000),('高频',4000,nyquist)]
result = np.zeros_like(audio)
for i, (name, lo, hi) in enumerate(bands_def):
    b, a = signal.butter(3, [lo/nyquist, min(hi,nyquist-1)/nyquist], btype='band')
    band_audio = signal.filtfilt(b, a, audio)
    gain = np.sqrt(target_pcts[i] / orig_pcts[i]) if orig_pcts[i] > 0.1 else 1.0
    result += band_audio * gain
```

### 2.6. 激进风格转换配方（参考音频是重低音风格时用）
```
速度: x0.75 (比目标BPM更慢)
超低频(20-80Hz): x5.0
低频(80-300Hz): x1.5
中低频(300-800Hz): x0.5
中频(800-2kHz): x0.15
高频(2kHz+): x0.05
后处理低通: 1500Hz 4阶Butterworth
饱和: tanh(x*2.5)/1.2
混响: 4层延迟 50ms×0.4 + 120ms×0.3 + 200ms×0.2 + 350ms×0.15
```
**警告**：此配方仅适用于目标是"沉闷重低音"风格时。如果参考音频是中频主导（人声/乐器清晰），用自适应匹配(2.5)更合适。

## 工具链
- yt-dlp: 下载YouTube/B站音频视频
- ffmpeg: 格式转换、音视频分离合并
- Python scipy+numpy: DSP处理
- 手机播放: termux-open 或文件管理器直接播放
- 文件传输: HTTP服务器(8080) + bridge curl下载到Download目录

## 已验证案例
- 兰亭序 → 重低音时代回眸风格：用激进配方成功，频谱从超低频14%→65%
- 兰亭序 → 中频主导风格（正确BGM参考）：用自适应匹配(2.5)，中频25%→42.5%，高频1.3%→2.1%
