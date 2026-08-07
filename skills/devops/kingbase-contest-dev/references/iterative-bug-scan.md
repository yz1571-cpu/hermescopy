# 迭代Bug扫描方法论

## 触发条件

用户说"再翻记录找bug，一直重复到完美"时执行。

## 流程

### 每轮扫描维度

1. **数字一致性**：README/demo/argparse 中所有声称的数字 vs 实际计数
2. **import-call 匹配**：cross_validate 的 import 列表 vs 实际 rule_issues.extend 调用
3. **section_labels 覆盖**：SDK section_labels 字典 vs collector 输出的所有 section 名
4. **死代码检测**：analyze_* 函数定义数 vs 被调用次数
5. **emoji/关键词计数（主路径 + 回退路径）**：`cross_validate_with_rules()` 和 `_basic_validate()` 都要检查。修复主路径后必须同步修复回退路径——否则 analyzer 导入失败时交叉验证退化到旧版单 emoji 计数。检查点：两个函数都不含 `count("🔴")`（无多关键词兜底版），都不含 `~{llm` 前缀。
6. **metadata 字段名**：report 的 metadata.get() 键 vs collector meta 字典的键
7. **argparse 默认值**：不含 freeze、不含 AI 禁词
8. **禁词扫描**：源码不含 AI 痕迹词
9. **Python 编译**：所有 .py 文件 py_compile 通过
10. **测试通过**：42/0

### 退出条件

连续 3 轮零新发现 → 报告"完美3次"，结束。用户多次强调"直到3回完美""一直重复到完美3次再告诉我"——不要在2轮时就提前报告。

### 每轮结束后

- 修复本轮发现的所有 bug
- 重新跑测试确认 42/0
- **不要**在此阶段打包上传（等所有轮次完成后再统一上传）
- 向用户报告本轮发现数和修复内容

### 关键命令

```bash
# 交叉验证同步检查
echo "generate_freeze_report: $(grep -c 'all_issues.extend(analyze_' kes_diagnostic_analyzer.py)"
echo "cross_validate: $(grep -c 'rule_issues.extend(analyze_' kes_diagnostic_sdk.py)"

# section_labels 覆盖
python -c "
import re
with open('kes_diagnostic_sdk.py') as f: sdk = f.read()
with open('kes_diagnostic_collector.py') as f: col = f.read()
m = re.search(r'section_labels\s*=\s*\{(.*?)\}', sdk, re.DOTALL)
sdk_keys = set(re.findall(r\"'(\w+)':\", m.group(1)))
col_keys = set(re.findall(r'sections\.append\(\s*\(\s*\"(\w+)\"', col))
missing = col_keys - sdk_keys - {'metadata', 'db_version'}
print(f'Missing: {missing}' if missing else 'OK')
"

# 死代码
for fn in $(grep -oP '^def \Kanalyze_\w+' kes_diagnostic_analyzer.py); do
  count=$(grep -c "$fn" kes_diagnostic_analyzer.py kes_diagnostic_sdk.py)
  [ "$count" -le 1 ] && echo "DEAD: $fn"
done

# emoji 计数残留
grep -n 'count("🔴")' kes_diagnostic_sdk.py || echo "clean"
grep -n '~{llm' kes_diagnostic_sdk.py || echo "clean"
```
