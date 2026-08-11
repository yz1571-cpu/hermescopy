用户Windows电脑登录密码: [REDACTED]。当需要sudo/UAC/解锁等操作时使用。
§
乔治城: NetID yz1571, 邮箱 yz1571@georgetown.edu, 密码 [REDACTED], Duo 2FA. 已注册Fall 2026: COSC 5200, COSC 5580, MSFS 6588. Advisor: Jeremy Fineman jf474@georgetown.edu. QQ邮箱 2936745@qq.com, 密码 [REDACTED]. DNS劫持(198.18.x.x), IMAP/SMTP不可用, 邮件用Edge CDP.
§
Chrome CDP爬虫: 关所有chrome → "C:/Program Files/Google/Chrome/Application/chrome.exe" --remote-debugging-port=9222 --remote-allow-origins=* --user-data-dir="C:/Users/china/chrome-hermes" --no-first-run --no-default-browser-check。已登录georgetown(yz1571)。邮件用Edge CDP。
§
patch tool on Windows: avoid `/c/Users/...` paths — they resolve to `C:\c\Users\...` (double drive letter). Use `C:\Users\...` absolute Windows paths instead. write_file doesn't have this issue. Also: regex backslashes in patch old_string need quadruple escaping (`\\\\d` for `\d`) because the tool processes them twice.
§
Miniconda: C:\Users\china\miniconda3 (conda 26.3.2, Python 3.13, pip 26.0.1)。Gradle 8.13: C:\Users\china\gradle\gradle-8.13\bin 已入PATH。JDK21: C:\Program Files\Java\jdk-21。Git 2.45.1。Choco 2.4.3(需管理员)。gsudo: C:\Users\china\gsudo\x64\gsudo.exe(单条提权用)。Win加PATH: [Environment]::SetEnvironmentVariable。
§
硬件: R7-6800H/14GB/AMD集显2GB/2880x1800@90Hz。手机Xiaomi 2509FPN0BC。对VR眼镜感兴趣(需考虑集显限制)。
§
AutoDL: autodl.com, 550机RTX5090. LLaMA-Factory+LoRA微调儒政。桌papers/有儒政论文。对儒政项目考虑过RAG(检索增强)方案，还没决定。
§
Mac Mini (Apple Silicon arm64): SSH 192.168.68.46(会变!), user toujueshiaiagent1, pwd [REDACTED], pubkey免密失效需用paramiko密码连。
§
对3D建模/网络安全都感兴趣想自学,先玩玩。无独显倾向网页端工具。渗透工具已装:nmap,sqlmap,dirsearch,pymysql。
§
iPhone备份: D盘47842文件/70.2GB(2009-2026全量)。E盘U盘已废(硬件故障丢数据)。改用Seagate Basic 2TB移动硬盘(NTFS,F盘)。流程:iPhone->D(ip_d_only.ps1,MTP需亮屏2h)->robocopy D->F(20min)。
§
手机Hermes跑在proot-distro Ubuntu里。配置路径: /data/data/com.termux/files/usr/var/lib/proot-distro/containers/ubuntu/rootfs/root/.hermes/config.yaml。改Termux的~/.hermes/无效。远程改配置用paramiko SFTP读写,不用sed。
§
ngrok auth token: 3Hg9iOVYiNNtXG1LutYlSPQr6OT_6rvNdfY4MtS4iWs7RF5AA (免费账号，域名每次重启会变，免费版带宽低延迟高不稳定)