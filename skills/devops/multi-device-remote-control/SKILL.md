---
name: multi-device-remote-control
description: "Android/Mac/Windows三端远程控制：SSH连接、网络发现、密钥免密、平台坑点、paramiko绕过DNS。"
tags: [ssh, termux, mac, windows, remote, paramiko, lan, key-auth]
trigger: 远程控制 | SSH连接 | Termux | Mac Mini | 手机控制 | 多设备 | 局域网 | 免密登录
---

# 多设备远程控制

## 设备清单

| 设备 | 平台 | SSH端口 | 用户 | 密码 | IP特征 |
|------|------|---------|------|------|--------|
| Windows PC | Windows 10 | 22 | china | 200311170710 | 本机 |
| Mac Mini | macOS arm64 | 22 | toujueshiaiagent1 | 12345 | DHCP动态（.42/.46都见过） |
| Android手机 | Termux | 8022 | u0_a380 | 12345 | 随网络变 |

## 通用连接方式

### 直连SSH（网络正常时）
```bash
ssh -o StrictHostKeyChecking=no user@host "command"
ssh -p 8022 u0_a380@PHONE_IP  # Android Termux
```

### paramiko（DNS劫持/需要编程控制时）

**Windows execute_code环境注意**：需要用 `python -m pip install paramiko` 而不是 `pip install`，否则模块找不到。

```python
import paramiko
ssh = paramiko.SSHClient()
ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
ssh.connect(host, port=port, username=user, password=pwd, timeout=10)
stdin, stdout, stderr = ssh.exec_command('command', timeout=15)
print(stdout.read().decode())
ssh.close()
```

### paramiko SFTP传文件
```python
sftp = ssh.open_sftp()
sftp.put('local.txt', '/remote/path.txt')
sftp.get('/remote/file.txt', r'C:\local\file.txt')
sftp.close()
```

---

## Android (Termux)

### 环境搭建（用户端3行命令）
```bash
pkg install python openssh -y
pip install hermes-agent   # 或其他pip包
sshd                       # 启动SSH服务，默认端口8022
```

### 连接
```python
ssh.connect('PHONE_IP', port=8022, username='u0_a380', password='12345')
```

### 坑点
- **IP随网络变**：每次换WiFi/热点IP都不同
- **获取IP**：手机Termux里跑 `ip addr show wlan0 | grep inet` 或 `ifconfig`
- **无root**：pkg装不了系统级包，pip装的Python包可能缺编译依赖
- **后台进程**：Termux切到后台可能被系统杀，用 `termux-wake-lock` 保活
- **存储访问**：`termux-setup-storage` 授权后才能访问 `/sdcard/`
- **端口是8022不是22**：Termux非root用户不能用低端口

### 热点方案（手机开热点给电脑连）
1. 手机开热点
2. 电脑连热点
3. Termux里 `ifconfig` 查IP
4. 电脑 `ssh -p 8022 u0_a380@IP`

---

## Mac Mini (Apple Silicon arm64)

### 连接
```python
ssh.connect('MAC_IP', username='toujueshiaiagent1', password='12345')
# IP会变，先确认当前IP再连
```

### 坑点

#### Homebrew不可用（需Xcode CLT下载失败）
```bash
# 替代方案：用Miniconda
curl -O https://repo.anaconda.com/miniconda/Miniconda3-latest-MacOSX-arm64.sh
bash Miniconda3-latest-MacOSX-arm64.sh -b -p ~/miniconda3
source ~/miniconda3/bin/activate
```

#### sudo需要密码交互
```python
# paramiko PTY模式注入密码
transport = ssh.get_transport()
channel = transport.open_session()
channel.get_pty()
channel.exec_command('sudo apt-get install xxx')
time.sleep(1)
channel.send('12345\n')
```

#### 让命令直接可用（不加conda activate前缀）
```bash
echo 'source ~/miniconda3/bin/activate' >> ~/.zshrc
```

#### pubkey免密可能失效
即使之前配好了双向免密（id_ed25519），macOS更新、权限变更、或authorized_keys损坏都可能导致pubkey被拒：
```
Permission denied (publickey,password,keyboard-interactive)
```
**对策**：始终准备好paramiko密码登录作为fallback。不要依赖pubkey一定可用。
```python
# 可靠连接：先试pubkey，失败走密码
ssh.connect(host, username=user, password=pwd, timeout=10)  # paramiko自动fallback
```

#### Mac Mini IP会变（DHCP）
Mac Mini没有固定IP，换网络/重启后IP可能变。发现方式：
1. 先ping旧IP，不通就扫局域网
2. 让用户在Mac上跑 `ifconfig | grep "inet "` 确认
3. 或用 `nmap -sn 192.168.68.0/24` 扫
4. **实际案例**：同一个Mac Mini，.42和.46都连过，IP确实会变

#### VPN干扰IP判断
- Windows开了VPN后ping所有IP都返回TTL=128（伪装成Windows）
- **用TTL区分系统**：macOS=64, Linux=64, Windows=128
- 但如果VPN劫持，所有ping都是128，需要关VPN或用SSH试探
- **Windows git-bash的ping用`-n`不是`-c`**：`ping -n 2 192.168.68.46`
- **解决流程**：ping不通 → 问用户是否开了VPN → 让用户关VPN → 再试

#### 远程修改Hermes配置（paramiko + sed）
```python
import paramiko
ssh = paramiko.SSHClient()
ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
ssh.connect(host, username=user, password=pwd, timeout=10)

# macOS的sed -i需要空字符串参数（和Linux不同）
cmds = [
    "sed -i '' 's|old_value|new_value|' ~/.hermes/config.yaml",
]
for cmd in cmds:
    stdin, stdout, stderr = ssh.exec_command(cmd)
    print(stderr.read().decode())  # 检查错误

# 验证
stdin, stdout, stderr = ssh.exec_command('head -6 ~/.hermes/config.yaml')
print(stdout.read().decode())
ssh.close()
```
改完后需要重启远程Hermes才生效。

#### VPN干扰IP判断
- Windows开了VPN后ping所有IP都返回TTL=128（伪装成Windows）
- **用TTL区分系统**：macOS=64, Linux=64, Windows=128
- 但如果VPN劫持，所有ping都是128，需要关VPN或用SSH试探
- **Windows git-bash的ping用`-n`不是`-c`**：`ping -n 2 192.168.68.46`

#### 应用安装
- 没有App Store密码 → 用brew/curl装CLI工具
- DMG需要手动双击安装（curl下载后 `hdiutil attach xxx.dmg`）
- 百度云等App下载链接是JS动态生成，curl抓不到

---

## Windows (本机)

### 本机SSH服务
- 已开启OpenSSH Server，端口22
- 管理员操作需要gsudo提权

### gsudo单条提权
```bash
/c/Users/china/gsudo/x64/gsudo.exe powershell -Command "xxx"
```

### 坑点
- **UAC弹窗**：自动化脚本不能弹UAC，用gsudo或预授权
- **路径问题**：patch tool用Windows路径 `C:\Users\...`，不用 `/c/Users/...`
- **Shell是git-bash**：POSIX语法（ls, $HOME, &&），不用PowerShell语法
- **文件占用**：Word/Excel打开时python-docx/openpyxl写入报PermissionError
- **Chrome CDP**：需先杀所有chrome再带参数重启

### Chrome CDP远程控制
```bash
# 杀所有chrome
taskkill /F /IM chrome.exe 2>/dev/null
# 重启带CDP
start "" "C:/Program Files/Google/Chrome/Application/chrome.exe" \
  --remote-debugging-port=9222 \
  --remote-allow-origins=* \
  --user-data-dir="C:/Users/china/chrome-hermes" \
  --no-first-run --no-default-browser-check
# 验证
curl -s http://127.0.0.1:9222/json/version
```

---

## 双向免密配置

### 生成密钥（如果还没有）
```bash
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -N ""
```

### 推送到远程设备
```bash
# 推送到Mac
ssh-copy-id -i ~/.ssh/id_ed25519.pub toujueshiaiagent1@192.168.68.42

# 推送到Android
cat ~/.ssh/id_ed25519.pub | ssh -p 8022 u0_a380@PHONE_IP \
  "mkdir -p ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"

# 推送到Windows(从其他设备)
# Windows的authorized_keys在 C:\ProgramData\ssh\administrators_authorized_keys
# 需要管理员权限设置ACL
```

### Windows接收密钥（管理员）
```powershell
$key = Get-Content "C:\Users\china\.ssh\id_ed25519.pub"
$key | Set-Content "C:\ProgramData\ssh\administrators_authorized_keys" -Encoding UTF8
icacls "C:\ProgramData\ssh\administrators_authorized_keys" /inheritance:r /grant "SYSTEM:F" /grant "BUILTIN\Administrators:F"
Restart-Service sshd
```

---

## 网络发现（找设备IP）

### 扫描局域网
```bash
# 找macOS/Linux设备（TTL=64）
for i in $(seq 1 254); do ping -c1 -W1 192.168.68.$i 2>/dev/null | grep "ttl=64" && echo "FOUND: 192.168.68.$i"; done

# 找Windows设备（TTL=128）
for i in $(seq 1 254); do ping -c1 -W1 192.168.68.$i 2>/dev/null | grep "ttl=128" && echo "FOUND: 192.168.68.$i"; done
```

### 注意VPN干扰
如果Windows开了VPN，所有ping可能都返回TTL=128。
解决：临时关VPN，或用SSH直接试探（连得上就是对的）。

---

## 跨设备文件传输汇总

| 方向 | 方式 |
|------|------|
| Win→Mac | `scp file user@mac_ip:~/` 或 paramiko SFTP |
| Win→Android | `scp -P 8022 file user@phone_ip:~/` 或 paramiko SFTP |
| Mac→Win | `scp file china@win_ip:C:/Users/china/Desktop/` |
| 任意→任意 | paramiko SFTP最稳（不受DNS影响） |

## 远程执行长时间任务
```python
# 用screen/tmux让任务脱离SSH会话
ssh.exec_command("screen -dmS mytask bash -c 'long_command > log.txt 2>&1'")
# 查看进度
ssh.exec_command("tail -20 ~/log.txt")
# 杀掉任务
ssh.exec_command("screen -S mytask -X quit")
```
