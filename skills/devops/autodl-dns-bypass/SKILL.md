---
name: autodl-dns-bypass
description: "DNS劫持下SSH连AutoDL云GPU：paramiko绕过、SFTP传文件、screen后台训练、adapter下载。"
tags: [autodl, ssh, paramiko, dns-bypass, gpu, training]
trigger: AutoDL | DNS劫持 | 198.18 | paramiko | 云GPU | ssh连不上
---

# AutoDL DNS劫持绕过

## 触发条件
用户DNS被劫持（ping返回198.18.x.x），ssh直连AutoDL超时。

## 判断DNS劫持
```bash
ping connect.bjb2.seetacloud.com
# 如果返回198.18.x.x → 被劫持，用paramiko
```

## 主要步骤

### 1. paramiko连接（绕过DNS）
```python
import paramiko
ssh = paramiko.SSHClient()
ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
ssh.connect('connect.bjb2.seetacloud.com', port=PORT, username='root', password='PWD', timeout=10)
```

### 2. 执行命令
```python
stdin, stdout, stderr = ssh.exec_command('nvidia-smi', timeout=15)
print(stdout.read().decode())
```

### 3. SFTP传文件
```python
# 上传
sftp = ssh.open_sftp()
sftp.put('local_file.txt', '/root/remote_file.txt')

# 下载
sftp.get('/root/output/adapter.tar.gz', r'C:\Users\china\Desktop\adapter.tar.gz')
sftp.close()
```

### 4. 后台训练（screen）
```python
cmd = """screen -dmS train bash -c '
export HF_ENDPOINT=https://hf-mirror.com
export HF_HUB_DISABLE_XET=1
cd /root
llamafactory-cli train config.yaml > /root/autodl-tmp/train.log 2>&1
echo TRAINDONE >> /root/autodl-tmp/train.log
'"""
ssh.exec_command(cmd)
```

### 5. 检查训练进度
```python
stdin, stdout, stderr = ssh.exec_command('tail -30 /root/autodl-tmp/train.log', timeout=10)
print(stdout.read().decode())
```

### 6. 下载训练结果
```python
# 先在服务器打包
ssh.exec_command('cd /root/autodl-tmp/output && tar czf /tmp/adapter.tar.gz adapter_model.safetensors adapter_config.json')
# 再SFTP下载
sftp.get('/tmp/adapter.tar.gz', r'C:\Users\china\Desktop\lora_adapter.tar.gz')
```

## 直连ssh能用的情况
```bash
# 先试直连，不超时就用这个（更快）
SSH_ASKPASS=~/askpass.sh SSH_ASKPASS_REQUIRE=force DISPLAY=none \
  ssh -o StrictHostKeyChecking=no -p PORT root@host "command"
```

## 坑点
- DNS劫持时ssh/scp都会失败，必须用paramiko（Python直连IP）
- AutoDL实例关机后数据保留但SSH不通，需要去autodl.com开机
- screen会话不依赖SSH连接，关掉电脑训练继续跑
- HF下载要设镜像：`export HF_ENDPOINT=https://hf-mirror.com`
- 训练完提醒用户去autodl.com关机省钱
- 容器重置后LLaMA-Factory可能丢失，需要重新pip install
- 密码里有特殊字符（如+号），paramiko直接传字符串没问题

## 典型连接信息
```
Host: connect.bjb2.seetacloud.com
Port: 每次开机可能变化，去autodl.com看
User: root
Password: 每次开机可能变化
GPU: RTX 5090 (按量计费)
```
