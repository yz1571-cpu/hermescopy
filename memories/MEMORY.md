用户Windows电脑登录密码: 200311170710。当需要sudo/UAC/解锁等操作时使用。
§
乔治城: NetID yz1571, 邮箱 yz1571@georgetown.edu, 密码 SmileLilacRevealElmEngine, Duo 2FA. 已注册Fall 2026: COSC 5200, COSC 5580, MSFS 6588. Advisor: Jeremy Fineman jf474@georgetown.edu. QQ邮箱 2936745@qq.com, 密码 Zhangyangyi2003. DNS劫持(198.18.x.x), IMAP/SMTP不可用, 邮件用Edge CDP.
§
Chrome CDP爬虫: 关所有chrome → "C:/Program Files/Google/Chrome/Application/chrome.exe" --remote-debugging-port=9222 --remote-allow-origins=* --user-data-dir="C:/Users/china/chrome-hermes" --no-first-run --no-default-browser-check。已登录georgetown(yz1571)。邮件用Edge CDP。
§
patch tool on Windows: avoid `/c/Users/...` paths — they resolve to `C:\c\Users\...` (double drive letter). Use `C:\Users\...` absolute Windows paths instead. write_file doesn't have this issue. Also: regex backslashes in patch old_string need quadruple escaping (`\\\\d` for `\d`) because the tool processes them twice.
§
Miniconda: C:\Users\china\miniconda3 (conda 26.3.2, Python 3.13, pip 26.0.1)。Gradle 8.13: C:\Users\china\gradle\gradle-8.13\bin 已入PATH。JDK21: C:\Program Files\Java\jdk-21。Git 2.45.1。Choco 2.4.3(需管理员)。gsudo: C:\Users\china\gsudo\x64\gsudo.exe(单条提权用)。Win加PATH: [Environment]::SetEnvironmentVariable。
§
Feishu自建应用: app_id=cli_aac76185f3785cbb, app_secret=[REDACTED]。硬件: R7-6800H/14GB/无独显。Ollama本地: Qwen2.5:7b(首选,8s)+R1:7B(67s太慢,思考链冗长)。
§
AutoDL: autodl.com, 550机RTX5090. LLaMA-Factory+LoRA微调儒政。桌papers/有儒政论文。对儒政项目考虑过RAG(检索增强)方案，还没决定。
§
Mac Mini (Apple Silicon arm64): SSH 192.168.68.46(会变!), user toujueshiaiagent1, pwd [REDACTED], pubkey免密失效需用paramiko密码连。
§
灵狐AI渗透: API=zkapp.linghu-ai.com/api/auth/login, 字段username(非account)+明文密码+terminal=1。协和体验号(XHCYC1)无权限(permissions=[],isRoot=0),拿不到知识库。需更高权限账号。
§
对3D建模/网络安全都感兴趣想自学,先玩玩。无独显倾向网页端工具。渗透工具已装:nmap,sqlmap,dirsearch,pymysql。
§
iPhone照片备份到U盘(E:): E:\iPhone_Photos\<year>\。MTP单通道,iPhone需亮屏。脚本:C:\Users\china\ip_2025_complete.ps1,ip_2024_older.ps1。Skip: C:\Users\china\skip_2025.json。
§
手机Hermes跑在proot-distro Ubuntu里。配置路径: /data/data/com.termux/files/usr/var/lib/proot-distro/containers/ubuntu/rootfs/root/.hermes/config.yaml。改Termux的~/.hermes/无效。远程改配置用paramiko SFTP读写,不用sed。