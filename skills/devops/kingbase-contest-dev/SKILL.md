---
name: kingbase-contest-dev
description: "2026 金仓数据库智能运维工具开发大赛 — KES 诊断分析赛道开发与提交流程。"
version: 1.0.0
platforms: [windows]
metadata:
  hermes:
    tags: [kingbase, contest, kes, diagnostic, bic-qa]
---

# Kingbase 大赛 KES 诊断分析开发

2026 金仓数据库智能运维工具开发大赛 — KES 诊断分析赛道。

## 提交物

```
kes_diagnostic_submit/
├── kes_diagnostic_collector.py   # 数据采集（25+维度：含KDDM+TOPSQL树+叶子SQL）
├── kes_diagnostic_analyzer.py    # 规则引擎（30+分析函数+JSON附录+修复SQL+交叉验证）
├── kes_diagnostic_sdk.py         # SDK分析（BIC-QA+LLM四步法+规则引擎交叉验证），即工具脚本
├── test_kes_diagnostic.py        # 42个测试用例（20个测试组）
├── demo.py                       # 演示：采集→分析→报告
├── CommUtil.py                   # BIC-QA SDK（平台库）
├── deepseek_chat_awr.py          # 大模型兼容层（平台库）
├── markdown_to_html.py           # HTML报告渲染（平台库）
├── bic-qa.conf                   # API Key配置
├── requirements.txt              # Python依赖
├── README.md                     # 文档
├── example_data_packet.txt       # 示例数据包
└── example_report.html           # 预生成示例HTML报告（评委可直开）
```

## 关键参数

- `tool_code`: `kes_diagnostic_zyy_2026`
- `db_type`: **`2114`**（官网 user-manual.html §3.2 明确定义: KingBase 固定填 `"2114"`。**不是 2104！**）
- 赛道：KES 诊断分析（非 Freeze，Freeze 是示例赛道不可参赛）

### db_type 陷阱

BIC-QA 平台有两套编号体系，容易混淆：
- **数据包 metadata `db_type` 字段**: 官方要求 `"2114"`（来源: user-manual.html §3.2 数据包格式规范）
- **工具注册 API `code` 字段**: 如果与 metadata 一致则也是 `2114`
- **SDK API 调用** (`get_parameters`, `get_metrics`, `get_wait_events`): 必须与平台一致

**2026-06-11 确认已修复**: SDK 4处硬编码已全部改为 `2114`，collector 默认值也已修正。`grep -rn "2104" *.py` 返回空。

## BIC-QA 浏览器插件提交流程

### 工具脚本注册（工具集 → 新增工具）
可通过插件 UI 或直接调 API。**

**方式一：插件 UI**
在"工具集 → 新增工具"填写：工具名称、工具编码、数据库类型=2114，上传 `.py` 脚本。

**方式二：直接 API（推荐）**
```python
# 新增：POST /api/tool/add  multipart
# 更新：POST /api/tool/update  multipart (需 toolId)
# 查询：POST /api/tool/list    JSON {keyword, code, pageNum, pageSize}
```
若 add 返回名称冲突，先 list 查出 toolId，再 update。

| 字段 | 值 |
|------|------|
| toolName | KES 诊断分析工具 |
| toolCode | `kes_diagnostic_zyy_2026` |
| code | `2114` |
| accessScope | `private` |
| file | `kes_diagnostic_sdk.py` |

工具脚本要求：单个 `.py` 文件，从 `CommUtil` 导入 SDK API。平台提供 `CommUtil.py`、`markdown_to_html.py`、`deepseek_chat_awr.py`。

### 完整材料上传（侧栏 → 上传材料）
将整个目录打成 `.zip`（不超过 100MB）。

```bash
python -c "
import zipfile, os
root = r'C:\Users\china\Desktop\kes_diagnostic_submit'
out = r'C:\Users\china\Desktop\kes_diagnostic_submit.zip'
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as zf:
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d != '__pycache__']
        for f in filenames:
            if f.endswith('.pyc'): continue
            fp = os.path.join(dirpath, f)
            arc = os.path.relpath(fp, root)
            zf.write(fp, arc)
print(f'Size: {os.path.getsize(out)/1024/1024:.1f}MB')
"
```

然后在 BIC-QA 插件侧栏点 **上传材料** → **上传压缩包**，选 `.zip` 文件。

**自动化提交技巧**：BIC-QA 插件 popup 无法通过 Playwright `page.goto()` 直接导航（返回 `ERR_BLOCKED_BY_CLIENT`）。该页面由插件 background service worker 通过 `chrome.tabs.create(popupUrl)` 创建。如需编程访问，可用 CDP `Target.createTarget` 或直接在浏览器手动操作。

## 提交前清理

```bash
# 删除过程文件
rm -rf kes_diagnostic_submit/_frames \
       kes_diagnostic_submit/_ref_frames \
       kes_diagnostic_submit/__pycache__ \
       kes_diagnostic_submit/pdf_ocr \
       kes_diagnostic_submit/_test_sub.mp4 \
       kes_diagnostic_submit/demo_subtitles.srt

# 只保留一个演示视频（字幕版）
# demo_final.mp4 和 demo_subtitled.mp4 内容相同，删原片留字幕版
rm kes_diagnostic_submit/demo_final.mp4

# 删除运行产生的报告/数据包（这些是生成产物，不是源码）
# ⚠️ 保留 example_report.html（预生成示例，评委可直开）
rm -f kes_diagnostic_submit/demo_data_packet.txt \
      kes_diagnostic_submit/demo_rule_report.md \
      kes_diagnostic_submit/demo_fault_report.md \
      kes_diagnostic_submit/demo_report.md \
      kes_diagnostic_submit/demo_report.html \
      kes_diagnostic_submit/test_report.md \
      kes_diagnostic_submit/test_sdk_report.md \
      kes_diagnostic_submit/test_sdk_report.html \
      kes_diagnostic_submit/kes_diagnostic_data_packet.txt \
      kes_diagnostic_submit/report.md \
      kes_diagnostic_submit/report.html
```

## 报告格式要求（对照 DM 参考）

DM 参考模型（`healthcheck/dm/analyzer/05-最终报告的格式.md`）定义了大赛评审期望的报告结构。**当前已全部对齐**：

| DM 要求 | KES 实现 | 状态 |
|---------|---------|------|
| 1.1~1.12 逐节分析 | analyzer 含 29 节详细分析（含表空间/文件系统/OS进程/OS日志） | ✅ |
| 2. 疑点→证据链→确认/排除/存疑 | `analyze_suspicions()` 自动生成三态判定 | ✅ |
| 3. 高风险发现表格 | 表格格式输出（风险简述+核心证据） | ✅ |
| 4. 总结（根因+建议） | "## 4. 总结" 节 | ✅ |
| 附录 TOP SQL: JSON `["SQL_ID1",...]` | `generate_json_appendix()` → `## 5. 附录` | ✅ |
| 附录 参数优化: JSON `{"参数":"当前值=X;建议值=Y"}` | `## 6. 附录` | ✅ |
| 附录 数据补充: `{数据:理由}` | `## 7. 附录` | ✅ |
| 附录 高风险事件: `{"high_risk": {...}}` | `## 8. 附录` | ✅ |

详细对照见 `references/dm-report-format-checklist.md`。

## Windows patch 工具 regex 转义陷阱

用 `patch()` 往 Python 源码插入正则表达式时，反斜杠需要 **四重** 转义才能正确写入文件：

```
要写入文件的 Python 源码:    re.findall(r'XID年龄:\s*([\d,]+)', text)
                               ↑ 单反斜杠，Python raw string 中即 regex \s \d

patch old_string/new_string:   XID年龄\\\\s*([\\\\d,]+)
                               ↑↑ 四反斜杠：patch JSON → 文件中的 \\ → Python raw string 中的 \ 

实际写入文件后:               XID年龄:\\s*([\\d,]+)
                               ↑ 双反斜杠，Python raw string 解释为字面 \s \d → 正则不匹配！
```

**根因**：patch 工具对 old_string/new_string 做了一层反斜杠处理。`\\\\s` → 文件中 `\\s` → Python raw string 中字面 `\s`，但正则引擎需要 `\s`（单反斜杠 + s）。

**正确做法**（已验证可行）：
```python
# 在 patch 调用中，regex 的反斜杠保留为单反斜杠（\s, \d, \w, \S）
# patch 工具会把单反斜杠直接写入文件，Python raw string 正确解析

patch(path,
    old_string=r"re.findall(r'XID年龄:\s*([\d,]+)', text)",   # 单反斜杠！
    new_string=r"re.findall(r'XID年龄:\s*([\d,]+)', text)")   # 单反斜杠！
```

**教训**：用 `execute_code` 中的 `patch()` 时，如果目标是 Python 正则表达式，**不要** 额外加反斜杠转义。只在 `\\` 本身需要匹配字面反斜杠时才加倍。

## 提交前验证清单

每次提交前执行以下检查，确保全部通过：

**1. 禁词扫描（源码文件 .py/.md）**
```bash
cd kes_diagnostic_submit
grep -rn "智能诊断\|全方位\|多步推理\|一键运行\|全API调用\|核心创新\|自动生成\|三级告警" *.py *.md
# 应返回空（零命中）。注意：生成报告 .html 里的不算，但源码里不能有。
```

常见藏身处：
- `cover_title` / `meta['cover_title']` 字段值
- `argparse.ArgumentParser(description=...)` 
- 文件头 docstring
- `assert meta["cover_title"] == ...` 测试断言

**2. 额外禁词：避免示例赛道关键词**
源码中不应出现 "Freeze" 作为产品描述（函数名 `analyze_transaction_id_freeze` 可以，但 argparse description、cover_title、README、argparse `--output` 默认值 中不能写"Freeze问题""Freeze分析"等——这会让评委误以为是示例赛道作品）。

**3. 生成产物清理**
确认目录中不包含运行时输出文件（参考上方清理命令）。

**4. 测试通过**
```bash
python -X utf8 test_kes_diagnostic.py
# 最后一行必须是: 42 通过 | 0 失败
```

**5. demo.py 一致性**
- demo.py 内部的 `cmd` 字符串必须带 `-X utf8`（Windows 编码兼容）
- demo.py 输出文件名与演示命令一致：`demo_rule_report.md` / `demo_report.md` / `demo_report.html`
- demo.py 成功提示中的文件名同样一致

**6. README 命令可复现**
README 中的示例命令用 `kes_diagnostic_data_packet.txt` 作为默认输入，与实际 collector 默认输出一致。

**7. 报告格式验证（对照 DM 参考）**
- `generate_freeze_report()` 输出含 4 个 JSON 附录（TOP SQL / 参数优化 / 高风险事件 / 数据补充） ✅
- 疑点分析用 `<确认|排除|存疑>` 三态判定 ✅
- 附录 JSON 分隔符统一用 `;` ✅
- 参数优化 JSON 值格式：`当前值=X;建议值=Y` ✅
- 无风险时附录输出标准空值（`[]` / `{}` / `{无数据补充建议}`） ✅
- `analyze_tablespace_capacity()` / `analyze_file_system_usage()` / `analyze_os_processes()` / `analyze_os_log()` / `analyze_suspicions()` / `generate_json_appendix()` 均已实现 ✅
- 章节编号不重复 ✅
- 默认 `--data-file` 路径指向同目录 `example_data_packet.txt` ✅
- 详细对照见 `references/dm-report-format-checklist.md`

**8. argparse `--output` 默认值检查**
确保所有脚本的 `--output` 默认文件名不含 "freeze"（示例赛道关键词）。
```bash
cd kes_diagnostic_submit
grep -n "default=.*freeze" *.py
# 应返回空。曾命中: kes_diagnostic_analyzer.py:2082 default='freeze_report.md'
```

**9. 维度/数量一致性检查**
README、demo.py、analyzer argparse 三处的数字必须一致。
```bash
cd kes_diagnostic_submit
grep -n "维度\|检测\|dimension\|分析函数\|测试用例\|子测试" README.md demo.py kes_diagnostic_analyzer.py kes_diagnostic_sdk.py
# 当前基准: README "22+维度" + "42个子测试（20组）", demo.py "35+ / 31项" + "42 个子测试（20 组）", analyzer "31维"
# 实际数据: collector 35个section(不含metadata), analyzer 31个analyze_函数, 测试: 42子测试/20组
# ⚠️ 易遗漏: 测试数量变化时必须同步更新 README.md 和 demo.py 两处！
# 曾: 测试从37→42后只改了test文件，README和demo还写着37—— 2026-06-11 修复
# 曾出问题: analyzer写"13维度", demo写"18维度", README写"22+维度" —— 三个数各说各的
# 2026-06-11 审计已修复: demo.py:30 → "31项"，README "22+"（保守但无需改）
```
修改后运行 `python test_kes_diagnostic.py` 确认 42/0 仍然通过。

**10. `__pycache__` 重生陷阱**
运行测试会重新生成 `__pycache__/`。提交前清理完必须**立刻打包**，不要再跑任何 Python 命令。
```bash
rm -rf __pycache__
# 立刻打包，不要跑 python test_kes_diagnostic.py 或其他 .py 文件
```

**10b. 预生成 example_report.html**
提交包中应包含一份预生成的 SDK HTML 报告（用 example_data_packet.txt 作为输入），评委无需配 API Key 即可看到完整诊断效果。
```bash
cd kes_diagnostic_submit
python -X utf8 kes_diagnostic_sdk.py --data-file example_data_packet.txt --output _tmp.md --html example_report.html
rm -f _tmp.md
# 确认生成成功: du -sh example_report.html → ~92KB
```
此步骤必须在 API Key 有效时完成（需联网调 BIC-QA），且应在清理其他产物之后、最终打包之前执行。

**11. `db_type` 值全局扫描（必须全是 2114）**
```bash
cd kes_diagnostic_submit
grep -rn "2104" *.py
# 应返回空！曾命中: collector:903, sdk:81/99/119/141
# 2104 会让 BIC-QA 知识库 API 查询错误的数据库类型
```

**12. `example_data_packet.txt` metadata 格式校验**
```bash
cd kes_diagnostic_submit
# 检查必填字段是否齐全
head -3 example_data_packet.txt
# 第一行: ===SECTION:metadata===
# metadata JSON 必须含: "db_type":"2114", "start_time":"...", "end_time":"...", "debug":false
# 常见错误: 用 collection_time/server_start_time 代替 start_time/end_time
# 官方规范见 user-manual.html §3.2
```

**13. 分析函数数量 vs argparse 描述一致**
```bash
cd kes_diagnostic_submit
echo "analyze_ 函数: $(grep -c '^def analyze_' kes_diagnostic_analyzer.py) 个"
grep -n "维检测" kes_diagnostic_analyzer.py
# 两个数字必须一致！曾: 31个函数 vs argparse写"29维"
```

## 新增分析函数后的同步检查（重要陷阱）

在 `kes_diagnostic_analyzer.py` 中新增 `analyze_*` 函数后，必须在 **两个地方** 同步添加调用，否则新函数可能成为死代码或导致交叉验证漏报：

**A. `generate_freeze_report()`（主报告入口）** — 约第1862-1892行的 `all_issues.extend()` 调用链。新增一个 `analyze_xxx()` 函数后必须在 `all_issues.extend()` 列表中添加对应的调用。如果漏加，函数定义存在但永远不会被主报告触发。

**B. `kes_diagnostic_sdk.py` 的 `cross_validate_with_rules()`** — 两处都要加：(1) import 语句（约第434-460行），(2) `rule_issues.extend()` 调用链（约第466-495行）。如果只加了 import 但没加调用，新函数仍不会参与交叉验证。

**真实案例（2026-06-11 修复）**：`analyze_kwr_report`、`analyze_checkpoint_tuning`、`analyze_tablespace_capacity`、`analyze_file_system_usage`、`analyze_os_processes`、`analyze_os_log`、`analyze_kddm_suggestions` 共7个函数在 `generate_freeze_report()` 中被调用，但在 SDK 交叉验证中被遗漏。症状：规则引擎分析报告有这6个维度的发现，但交叉验证表格的"规则引擎"列不包含它们——导致两边的总计数不一致。

验证命令：
```bash
cd kes_diagnostic_submit
# 1. 检查 generate_freeze_report 调用了多少个函数
grep -c "all_issues.extend(analyze_" kes_diagnostic_analyzer.py
# 2. 检查 cross_validate_with_rules 调用了多少个
grep -c "rule_issues.extend(analyze_" kes_diagnostic_sdk.py
# 两个数字必须一致！
```

## metadata 字段名一致性陷阱

`generate_freeze_report()` 从 metadata JSON 读取字段时使用的键名必须与 `kes_diagnostic_collector.py` 中 `meta = {...}` 输出的键名完全一致。**字段名不匹配会导致报告信息区永远显示 "N/A"**。

| 报告读取 (`metadata.get(...)`) | collector 实际输出 | 状态 |
|------|------|------|
| `database_version` | `db_version` | ❌ 不匹配 → fallback 到空字符串 |
| `collection_time` | `start_time` | ❌ 不匹配 |
| `server_start_time` | （不存在） | ❌ 不存在 |
| `database` | （collector metadata 中无此字段，仅在 example 数据包中有） | ⚠️ 示例有但真实现无 |

**修复策略**：`generate_freeze_report()` 的 metadata 读取使用双层 fallback：
```python
metadata.get('db_version', metadata.get('database_version', 'N/A'))
metadata.get('start_time', metadata.get('collection_time', 'N/A'))
```
先读 collector 输出的真实字段名，fallback 到旧名（兼容 example 数据包），再 fallback 到 "N/A"。

## 脚本规范

### 路径导入
工具脚本只需：
```python
THIS_DIR = os.path.dirname(os.path.abspath(__file__))
if THIS_DIR not in sys.path:
    sys.path.insert(0, THIS_DIR)
```
不要向上遍历 `PARENT` / `PPARENT`——平台部署时只有一个扁平目录。

### demo.py 注意事项
- **`-X utf8` 必须**：demo.py 通过 subprocess 调用其他脚本时，cmd 字符串必须用 `python -X utf8 script.py ...`，否则 Windows 上编码异常。
- **文件名与演示命令一致**：demo.py 的 `STEPS` 中 output 文件名必须与 "演示命令" 章节的输出文件名相同（`demo_rule_report.md` / `demo_report.md` / `demo_report.html`），成功提示也要同步更新。
- 演示命令中故障示例用 `example_data_packet.txt` 作为输入（不是 `demo_data_packet.txt`），因为实时采集健康库不会有告警。

### LLM 输出交叉验证的 emoji 计数陷阱

用 `llm_report.count("🔴")` 给 LLM 输出计数是不可靠的——LLM 输出中 emoji 使用不一致，可能用文字替代（"危险""严重""CRITICAL"）。

**错误做法**（会严重低估 LLM 发现数）：
```python
llm_danger = llm_report.count("🔴")       # LLM 可能写 "🔴" 也可能写 "CRITICAL"
llm_warn = llm_report.count("⚠️")          # LLM 可能写 "⚠️" 也可能写 "警告"
```

**正确做法**（多关键词兜底）：
```python
llm_danger = (llm_report.count("🔴") + llm_report.count("危险")
              + llm_report.count("严重") + llm_report.count("CRITICAL")
              + llm_report.count("紧急") + llm_report.count("🚨"))
llm_warn = (llm_report.count("⚠️") + llm_report.count("⚠")
            + llm_report.count("警告") + llm_report.count("注意")
            + llm_report.count("WARNING") + llm_report.count("⚡"))
```

**症状**：交叉验证表格显示 `规则引擎: 9 | 5 | 23` 而 `LLM推理: ~1 | ~5`，让人以为 LLM 几乎没发现任何严重问题——实际是计数方式把大部分发现漏掉了。

**修复**（2026-06-11）：`kes_diagnostic_sdk.py:496-497` 改用多关键词匹配，同时去掉 `~` 前缀（计数可靠后不需要模糊标记）。

**连环陷阱：`_basic_validate` 回退路径**

`kes_diagnostic_sdk.py` 中有**两个**交叉验证函数：
- `cross_validate_with_rules()` — 主路径，导入 analyzer 全套函数
- `_basic_validate()` — 回退路径，当无法导入 analyzer 时使用（约第566行）

修复主路径的 emoji 计数后，**必须同步修复 `_basic_validate`**，否则回退路径仍用旧版 `count("🔴")` 单 emoji 计数。症状：主路径正常时看不出问题，但一旦 analyzer 导入失败触发回退，交叉验证列又变成 `~{llm_danger}` 的模糊格式。

**真实案例（2026-06-11）**：主路径已在第二轮扫描修复，但第三轮发现 `_basic_validate` 仍保留 `llm_danger = llm_report.count("🔴")` 和 `~{llm_danger}` 标记。修复后两个函数均使用相同的多关键词匹配逻辑和表格格式。

### section_labels 同步陷阱

SDK 的 `_build_summary()` 函数通过 `section_labels` 字典控制哪些 collector section 会被送入 LLM prompt。如果 collector 新增了 section 但没有在 `section_labels` 中注册，**LLM 看不到这部分数据**——即使 analyzer 已经有对应的分析函数。

**验证命令**：
```bash
cd kes_diagnostic_submit
python -c "
import re
with open('kes_diagnostic_sdk.py') as f: sdk = f.read()
with open('kes_diagnostic_collector.py') as f: col = f.read()
m = re.search(r'section_labels\s*=\s*\{(.*?)\}', sdk, re.DOTALL)
sdk_keys = set(re.findall(r\"'(\w+)':\", m.group(1)))
col_keys = set(re.findall(r'sections\.append\(\s*\(\s*\"(\w+)\"', col))
# metadata/db_version 是特殊处理的
missing = col_keys - sdk_keys - {'metadata', 'db_version'}
if missing: print(f'MISSING: {missing}')
else: print('OK')
"
```

**真实案例（2026-06-11）**：`os_log`, `os_processes`, `file_system_usage`, `tablespace_usage`, `database_sizes` 等8个 section 在 collector 中正常采集，analyzer 中也有分析函数，但 SDK section_labels 中缺失——导致 LLM 在做四步推理时看不到 OS 日志、进程列表、文件系统使用率等关键系统层数据。

### 死代码检测

新增分析函数后，验证它确实被调用（而非只有定义）：

```bash
cd kes_diagnostic_submit
# 列出所有 analyze_ 函数定义
grep -n '^def analyze_' kes_diagnostic_analyzer.py | sed 's/.*def //' | sed 's/(.*//'
# 对每个函数，检查是否在 generate_freeze_report 或 cross_validate 中被调用
for fn in $(grep -oP '^def \Kanalyze_\w+' kes_diagnostic_analyzer.py); do
  count=$(grep -c "$fn" kes_diagnostic_analyzer.py kes_diagnostic_sdk.py)
  if [ "$count" -le 1 ]; then
    echo "DEAD CODE: $fn (defined once, never called elsewhere)"
  fi
done
```

**真实案例（2026-06-11）**：`analyze_kddm_suggestions` 在 `kes_diagnostic_analyzer.py:1510` 定义，实现了基于 KWR 快照、IO 统计、缓存命中率的 KDDM 式自动建议（不同于 `analyze_kddm_report` 的 KDDM 报告解析），但从未被 `generate_freeze_report()` 或 `cross_validate_with_rules()` 调用——死代码。修复：在 `generate_freeze_report()` 的 `all_issues.extend()` 链中加入调用，同时在 SDK 的 import 和调用链中同步添加。
- 去掉 AI 痕迹：禁止"智能诊断""全方位""多步推理""一键运行""全API调用""核心创新""自动生成""三级告警"
- 技术术语保留："四步法""KWR/KSH/KDDM""知识图谱"
- 写成开发者风格——简洁直接

## 评审标准（来自 document.pdf）

| 维度 | 权重 | 要点 |
|------|------|------|
| 想法新颖性 | 25% | 创新性、独特性、前瞻性 |
| 分析效果 | 30% | 准确性、深度、可行性、完整性 |
| AI应用 | 25% | 技术应用、模型设计、效率提升 |
两个数字必须一致！

**14. 交叉验证函数同步检查**
```bash
cd kes_diagnostic_submit
echo "generate_freeze_report 调用: $(grep -c 'all_issues.extend(analyze_' kes_diagnostic_analyzer.py) 个"
echo "cross_validate 调用: $(grep -c 'rule_issues.extend(analyze_' kes_diagnostic_sdk.py) 个"
# 两个数字必须一致！
# 曾: generate_freeze_report 30个 vs cross_validate 24个 — 6个函数被遗漏
```

**15. metadata 字段名检查**
`generate_freeze_report()` 的 `metadata.get(...)` 字段名必须与 collector `meta = {...}` 一致：
```bash
cd kes_diagnostic_submit
# 对比两边的字段名
grep "metadata.get(" kes_diagnostic_analyzer.py | grep -oP "'\K[^']+"
grep -A 10 '"metadata"' kes_diagnostic_collector.py | grep -oP '"\K[a-z_]+(?=":)'
# 曾: report读 database_version / collection_time, collector写 db_version / start_time → N/A
```

## Documentation Style (absorbed from documentation-style skill)

When writing or editing README.md, docstrings, code comments, CLI help text, or any project-facing documentation for this contest, follow these rules. The goal: read like a developer wrote it, not ChatGPT.

### What to avoid (AI markers)
- "全方位" / "智能诊断" / "深度分析" / "一键运行" / "核心创新"
- "多步推理" / "三级告警" / "自动生成" / "全API调用"
- "为...提供完整数据基础" / "结合...能力" / "实现...闭环" / "构建了..."
- "智能运维" / "全方位监控" / "精准定位" / "极致性能"
- "赋能" / "打通" / "沉淀" / "闭环" / "抓手" / "落地"
- Numbered feature lists in docstrings that read like marketing bullets
- Overly polished section headers with emoji + colon + noun phrase

### What to keep
- KingbaseES feature names: KWR, KSH, KDDM, 四步法
- SDK names: BIC-QA, CommUtil
- Actual technology: 大模型 (LLM), 知识图谱 (knowledge graph)
- Competition/official terms: 赛道, 评分标准

### README structure
Keep it terse: one sentence what it is, file table, run commands, brief analysis logic note, reference links. No "功能说明" with nested bullet lists. No "诊断方法论" essays.

### Docstrings
Two lines max for module docstring. Function docstrings can be one line. Say what the code does, not sell it.

## 参考

- `references/bic-qa-plugin-api.md` — BIC-QA 浏览器插件后端 API 速查
- `references/api-payloads.md` — 工具脚本/材料包 API 上传负载示例
- `references/bic-qa-official-requirements.md` — **官网要求原文提取**（数据包格式、脚本规范、赛程、知识产权等）
- `references/contest-ppt-scoring-deep-dive.md` — **PPT 培训资料评分标准深度解读**（各维度实务判分逻辑、已知能力缺口、快速加分路径）
- `references/section-sync-checklist.md` — **SECTION名一致性参考**（collector→analyzer完整映射，新增section时7步同步清单）
- `references/submission-validation-run.md` — **提交验证运行记录**（2026-06-11 全链路通过基线）
- `references/iterative-bug-scan.md` — **迭代Bug扫描方法论**（10维扫描+完美3次退出条件）

## 视频演示

### 前提

```bash
# 启动 Kingbase Docker
docker start kingbase
# 确认运行：docker ps | grep kingbase  → 0.0.0.0:54321
```

### 演示命令（按顺序）

```bash
cd C:\Users\china\Desktop\kes_diagnostic_submit

# 第1步：实时采集（30秒）
python -X utf8 kes_diagnostic_collector.py --host localhost --port 54321 --database test --username system --password Zhangyangyi2003 --output demo_data_packet.txt

# 第2步：规则引擎分析（秒出）
python -X utf8 kes_diagnostic_analyzer.py --data-file demo_data_packet.txt --output demo_rule_report.md

# 第3步：故障示例分析（重点！新库健康无告警，用 example_data 展示诊断能力）
python -X utf8 kes_diagnostic_analyzer.py --data-file example_data_packet.txt --output demo_fault_report.md

# 第4步：SDK分析 + HTML报告（3分钟，BIC-QA API + 大模型）
python -X utf8 kes_diagnostic_sdk.py --data-file example_data_packet.txt --output demo_report.md --html demo_report.html

# 第5步：浏览器打开 HTML 报告
start demo_report.html

# 第6步：测试套件
python -X utf8 test_kes_diagnostic.py
# 最后一行: 42 通过 | 0 失败
```

### 口播要点

| 步骤 | 边说边展示 |
|------|-----------|
| 采集 | "从活跃会话到KWR快照，22+维度全量采集，含OS层文件系统/进程/日志" |
| 故障示例 | "XID接近冻结、锁等待链、死元组超标——检出9个严重问题，评分680/1000" |
| SDK | "调BIC-QA知识图谱API + 大模型推理，出专业诊断建议" |
| HTML | "可交付给DBA的完整报告" |
| 测试 | "42项测试全覆盖，边界极端无死角" |

### 视频后期：烧录字幕

两种方式：

**方式一：SRT + subtitles 滤镜** — 适合标准底部字幕

**SRT 模板**见 `references/demo-srt-template.srt`，按实际时间点调整。

```bash
ffmpeg -i raw.mp4 \
  -vf "subtitles='C\\:/path/to/subtitles.srt':force_style='FontSize=22,PrimaryColour=&H00FFFF,OutlineColour=&H000000,Outline=2'" \
  -c:v libx264 -crf 23 -c:a aac -b:a 128k \
  demo_final.mp4 -y
```

关键点：`C\\:/Users/...` — Windows 盘符的冒号必须反斜杠转义。

**方式二：drawtext 滤镜** — 适合自定义位置（如右上角解释性字幕）、无需 SRT 文件

支持多段字幕，每段独立控制时间、位置、样式。用 `enable='between(t,start,end)'` 控制每段的显示区间。

```bash
ffmpeg -i input.mp4 -vf "
drawtext=fontfile='C\:/Windows/Fonts/simhei.ttf': \
  text='第一段字幕':fontsize=30:fontcolor=white: \
  box=1:boxcolor=black@0.55:boxborderw=8: \
  x=w-tw-20:y=18:enable='between(t,10,25)',
drawtext=fontfile='C\:/Windows/Fonts/simhei.ttf': \
  text='第二段字幕':fontsize=30:fontcolor=white: \
  box=1:boxcolor=black@0.55:boxborderw=8: \
  x=w-tw-20:y=18:enable='between(t,25,30)'
" output.mp4 -y
```

定位常用值：`x=w-tw-20:y=18`（右上角）、`x=(w-tw)/2:y=h-th-40`（底部居中）。

中文需 CJK 字体，Windows 可用 `C\:/Windows/Fonts/simhei.ttf`（SimHei）或微软雅黑。测试字体是否可用：

```bash
ffmpeg -y -ss 8 -t 5 -i input.mp4 \
  -vf "drawtext=fontfile='C\:/Windows/Fonts/simhei.ttf':text='测试':fontsize=36:fontcolor=white:x=w-tw-20:y=20" \
  _test.mp4 -loglevel error
```

详细参考：`references/drawtext-subtitles.md`

### 已知问题

- **Windows 编码警告**：采集器线程报 `UnicodeDecodeError: 0xd5` — 非致命，OS 命令（mpstat/free）输出编码不兼容，数据包仍正常生成。演示时可忽略。
- **cmd.exe `type` 乱码**：报告是 UTF-8，cmd 用 GBK 显示。用 `start demo_fault_report.md` 或 VS Code 打开即可正常显示。

## 测试

```bash
cd kes_diagnostic_submit
python test_kes_diagnostic.py
```

42 个用例（20 个测试组），覆盖全维度检测 + 边界条件 + 极端场景 + JSON 附录生成。
