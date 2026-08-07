# KES 诊断分析器 — 新增函数速查

2026-06-11 补全 DM 参考格式对齐后新增的函数。

## analyze_tablespace_capacity(sections)
- 匹配 pattern: `used_pct=(\d+)`, `auto_extensible=(\w+)`
- 输出: 表空间使用率>90%→CRITICAL, >80%→WARNING; 未启用自动扩展→WARNING

## analyze_file_system_usage(sections)
- 匹配 pattern: `(\S+)\s+\S+\s+\S+\s+(\d+)\s+(\d+)%`（df 输出格式）
- 输出: 挂载点使用率>95%→CRITICAL, >85%→WARNING

## analyze_os_processes(sections)
- 匹配 CPU: `PID=(\d+).*?CPU=([\d.]+).*?CMD=(\S+)`
- 匹配 MEM: `PID=(\d+).*?MEM=([\d.]+).*?CMD=(\S+)`
- 输出: CPU>50%→CRITICAL; 非KES进程内存>50%→NOTICE; 僵尸进程>3→WARNING

## analyze_os_log(sections)
- 匹配: OOM / I/O error / filesystem error / kernel BUG|WARNING
- 输出: 命中→CRITICAL 或 WARNING

## analyze_suspicions(sections)
- 5个疑点自动推理：
  1. XID年龄>15亿 → 确认(>18亿)/存疑
  2. 长事务+锁等待 → 确认(>300s+>60s)/存疑
  3. autovacuum未运行+死元组 → 确认
  4. 缓存命中率<90% → 确认(<80%)/存疑
  5. 连接使用率>80% → 确认(>90%)/存疑
- 输出格式: `(N). 疑点N: 描述\n    证据链:\n      - ...\n    分析结论: ✅/❓/❌ <确认|存疑|排除>`
- 存疑项附带缺失证据说明

## generate_json_appendix(sections, all_issues)
- 附录5: TOP SQL IDs → JSON array `["SQL_ID1",...]`
- 附录6: 参数优化建议 → JSON object `{"参数":"当前值=X;建议值=Y"}`
- 附录7: 数据补充建议 → `{数据:理由}` 或 `{无数据补充建议}`
- 附录8: 高风险事件 → `{"high_risk":{"action":[...],"description":"..."}}` 或 `{"low_risk":{"action":"无","description":"无"}}`

## collector 新增采集维度

| section name | 数据来源 | 说明 |
|-------------|---------|------|
| tablespace_usage | `sys_tablespace` + `pg_tablespace_size()` | 表空间名、大小 |
| database_sizes | `sys_database` + `pg_database_size()` | 各数据库大小、data_directory |
| file_system_usage | `df -h` (Linux) 或 `GetDiskFreeSpaceExW` (Win) | 挂载点/盘符使用率 |
| os_processes | `ps aux` 或 `tasklist` | Top CPU/MEM 进程 |
| os_log | `dmesg -T` | OOM/磁盘错误/内核告警过滤 |
