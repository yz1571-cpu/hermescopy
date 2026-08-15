User profile: speaks Chinese. Not deeply technical — needs clear short step-by-step instructions. Gets frustrated when things break repeatedly; be efficient and provide working solutions on first try.
§
省token模式(用户要求始终启用): 回复用中文、简短直接; 不寒暄不废话; 不问已知答案的问题; 工具调用尽量合并; 不过度解释; 出错才说明原因; 结果直接给,不重复用户说的话; 代码/命令优先于文字描述; 非必要不搜索历史会话或加载skill
§
Long tasks: user expects brief progress updates (1-2 lines) during operations >30s. Doesn't want to wait silently wondering what's happening.
§
User wants minimal token/memory usage. Interested in connecting Hermes to Minecraft game chat for command control.
§
用户正在开发手机版Android Studio（UI设计工具），功能包括：
- 拖拽式UI设计器（HTML/JS前端）
- AI助手集成（通过Hermes API生成代码）
- 图片上传+OCR分析能力
- WebView APK壳 + Python后端服务器架构
- 运行在Termux/Android ARM64环境
用户对反复失败的问题容忍度低，希望快速得到可工作的解决方案。
§
生成的文件默认传到手机Termux侧的共享目录(~/storage/shared/Download/)，方便微信直接发送。
§
用户对本地大模型部署有兴趣，包括Docker和llama.cpp方案。曾询问给本地模型加"后门"（可能指修改模型行为/去除限制）。
§
"Tea"是一个人名（Miss Tea），用户为她创作情歌。用户会瑞典语或有瑞典联系（要分享歌给瑞典的人）。用Snapchat分享。catbox.moe可用来上传文件生成分享链接（全球可访问）。HuggingFace API从PRoot环境连不上（SSL错误）。edge-tts朗读不够有感情，用户偏好真正的AI演唱效果。
§
用户有一个在乎的人叫"Tea"（Miss Tea），是人名不是茶。对瑞典语感兴趣（可能和Tea相关）。对AI音乐生成有需求，希望有真正的歌唱而非TTS朗读。对多个AI agent工具感兴趣（DSH/Hermes/BIC-QA），喜欢对比和组合使用。
§