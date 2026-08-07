# Chinese Documentation Anti-AI Patterns

Patterns observed in this user's competition project documentation. These supplement the general `humanizer` patterns with Chinese-context specifics.

## Words/phrases that scream "AI wrote this"

### 浮夸修饰词 (Puffery modifiers)
Cut these on sight — they add zero information and make the project sound like ad copy:

| AI wording | Replace with |
|-----------|-------------|
| 智能诊断 | 诊断 |
| 全方位 | (delete) |
| 一键运行 | (delete) |
| 深度分析 | 分析 |
| 自动化分析 | 分析 |
| 核心创新 | (delete entire section) |
| 多步推理引擎 | 推理 or just describe what it does |
| 全API调用 | API调用 |
| 三级告警 | 告警分级 |
| 完整数据基础 | (delete) |
| 专业诊断报告 | 诊断报告 |
| 知识图谱增强 | 知识查询 |
| 大模型能力 | 大模型 |

### 宣传句式 (Promotional sentence patterns)
```
❌ "XXX 智能诊断分析器 (SDK增强版)"
✅ "XXX 诊断分析器 (SDK版)"

❌ "核心创新：1. 全API调用... 2. 多步推理引擎... 3. 智能风险评分..."
✅ "调用 BIC-QA SDK 接口获取知识库信息，结合大模型进行诊断推理分析。"

❌ "采集 KES 数据库全方位的诊断数据，覆盖 13 个维度，为后续规则引擎分析和 SDK 智能分析提供完整数据基础。"
✅ "连接 KES 数据库，采集诊断所需的各维度数据，输出标准 SECTION 格式数据包供分析脚本使用。"

❌ "用于大赛现场演示，一键运行完整诊断流程"
✅ "采集 → 规则分析 → SDK分析 → HTML报告"
```

### 注释标记 (Comment markers)
```
❌ "# 新增：活跃会话快照分析（四步法 STEP1）"
✅ "# 活跃会话快照分析（锁排查STEP1）"

❌ "# 核心创新"
✅ "# 诊断推理引擎"
```

## Domain terms that ARE fine to keep

These come from Kingbase training materials and are legitimate technical vocabulary:
- 四步法 (from 运维实践.pdf)
- 时间模型 / DB Time (from 性能调优.pdf)
- KWR / KSH / KDDM (Kingbase product names)
- 知识图谱 (BIC-QA feature description)
- 等待事件 (standard database term)
- 阻塞链 / 锁冲突 (standard DBA terminology)
- 流复制 / 主备 (standard cluster terms)

## Rule of thumb

If you can remove a word or phrase and the meaning doesn't change, remove it. If a heading or description makes the project sound more impressive than the code actually is, rewrite it to be factual. The judges are DBAs and engineers — they value precision over polish.
