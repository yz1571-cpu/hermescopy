User speaks Chinese. Android phone running Termux + PRoot-Distro (Ubuntu). Key: PRoot uses overlay FS so files written inside PRoot are NOT visible from native Termux — must use TCP/HTTP network bridge for PRoot↔native Termux communication. User's native Termux lacks `base64` cmd. Long single-line commands get mangled by Termux terminal line-wrapping; use short-line heredoc (`cat << 'EOF'`) to write scripts. User is working on controlling phone via termux-api through a bridge pattern.
§
Environment: Android + Termux + PRoot-Distro (Ubuntu). PRoot overlay means files written inside PRoot are NOT visible to native Termux. TCP localhost networking works between PRoot and native Termux. Native Termux has Python 3.14. `base64` CLI not available on native Termux. Long paste commands get broken by Termux terminal line-wrapping — keep each line short (<40 chars). For bridge scripts, use heredoc with short lines or have user run a short command. Termux:API Android app已安装。Bridge在8765端口运行。IMPORTANT: 用户多次强调要用bridge自己执行命令，不要让用户手动跑。
§
SOS应急系统已部署在Termux手机端(~/sos.py)。联系人: +8613612083136, +8615302098010, 110(中国报警), 911(美国报警)。用户发SOS时通过bridge执行 python3 ~/sos.py，脚本会自动GPS定位+匹配缓存地标+发短信。离线队列~/sos_queue.json，有信号时用 python3 ~/sos.py flush 重发。地标缓存179条(美国/世界/中国使领馆/大学)，存在~/loc_history.json。
§
Termux:API app已安装。曾通过手机热点远程连接控制Windows电脑。
§
Bridge在native Termux端口8765，用curl -X POST发命令。PRoot里看不到热点网卡，必须通过bridge操作。用户多次提醒要主动用bridge控制Termux，不要让用户手动跑命令。
§
Hermes CLI chat非交互模式: `hermes chat -q "消息" -Q`（-q指定query，-Q安静模式只输出结果）。服务端SSE流式可用Popen+readline实现，前端用fetch+ReadableStream消费。
§
Hermes Studio 项目已完成（2026-07-24）：手机端 Android Studio 风格 UI 设计器，通过 WebView + Python 后端连接 Hermes AI。APK 位于 /root/hermes-studio-app/build/hermes-studio.apk (8.5KB)，后端服务在 /root/hermes-ui/studio_server.py (端口 8766)。前端设计器在 /root/hermes-ui/frontend/index.html。支持拖拽组件、实时预览、XML 代码生成、AI 辅助布局设计。
§
Win设备hostname=zhangyangyi, user=china, pass=200311170710。SSH已装好运行(RUNNING), PasswordAuthentication=yes, 防火墙22放行。热点子网会变(上次10.136.50.x, 这次10.182.188.1)。SSH连接被拒(Permission denied)，密码可能与Windows登录密码不同(PIN vs MS账户)。用户想SSH部署hermes到Win，对Minecraft自动化有兴趣。Tailscale已装手机，电脑还没装。