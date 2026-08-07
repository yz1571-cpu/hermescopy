# SECTION 名一致性参考

`kes_diagnostic_collector.py` 输出 38 个 SECTION，`kes_diagnostic_analyzer.py` 读取其中 33 个（5 个是死数据——采集了但从未分析）。

## Collector 输出 → Analyzer 读取映射

| Collector SECTION | Analyzer 读取 | 对应分析函数 |
|------|------|------|
| metadata | `parse_metadata()` | 报告头信息（不产生 issues） |
| db_version | ❌ 未读取 | — |
| active_session_snapshot | ✅ | `analyze_active_session_snapshot()` |
| transaction_id_freeze | ✅ | `analyze_transaction_id_freeze()` |
| table_freeze_risk | ❌ 未单独读取（内容合并到 transaction_id_freeze 的采集输出中） | — |
| lock_waits | ✅ | `analyze_lock_waits()` |
| blocking_tree | ✅ | `analyze_blocking_tree()` |
| long_transactions | ✅ | `analyze_long_transactions()` |
| time_model | ✅ | `analyze_time_model()` |
| top_sql | ✅ | `analyze_top_sql()` |
| topsql_tree | ✅ | `analyze_topsql_tree()` |
| topsql_leaf | ✅ | `analyze_topsql_tree()` |
| wal_config | ✅ | `analyze_param_rationality()` / `analyze_io_cost_params()` / `analyze_checkpoint_tuning()` |
| wal_status | ✅ | `analyze_wal_status()` |
| connection_pool | ✅ | `analyze_connections()` |
| memory_config | ✅ | `analyze_param_rationality()` / `analyze_io_cost_params()` |
| memory_usage | ✅ | `analyze_memory()` |
| io_stats | ✅ | `analyze_io()` |
| vacuum_status | ✅ | `analyze_vacuum()` |
| wait_events | ✅ | `analyze_wait_events()` |
| wait_summary | ✅ | `analyze_wait_summary()` |
| kwr_config | ✅ | `analyze_kwr_report()` |
| kwr_snapshots | ✅ | `analyze_kwr_report()` / `analyze_kwr_diff()` |
| kwr_diff | ✅ | `analyze_kwr_diff()` |
| ksh_history | ✅ | `analyze_ksh_history()` |
| kddm_report | ✅ | `analyze_kddm_report()` |
| cluster_status | ✅ | `analyze_cluster_health()` |
| replication_status | ✅ | `analyze_cluster_health()` |
| replication_slots | ✅ | `analyze_cluster_health()` |
| table_bloat | ✅ | `analyze_table_bloat()` |
| large_tables | ❌ 未读取 | — |
| tablespace_usage | ✅ | `analyze_tablespace_capacity()` |
| database_sizes | ❌ 未读取 | — |
| file_system_usage | ✅ | `analyze_file_system_usage()` |
| os_kernel_params | ✅ | `analyze_os_kernel_params()` |
| os_resource_snapshot | ✅ | `analyze_os_resource()` |
| os_processes | ✅ | `analyze_os_processes()` |
| os_log | ✅ | `analyze_os_log()` |

## Dead sections（采集了但从未分析）

- `db_version` — 版本信息应在 metadata 中，不应作为独立 section
- `database_sizes` — 无对应分析函数
- `large_tables` — 无对应分析函数
- `table_freeze_risk` — 内容已合并到 `transaction_id_freeze` 的输出中

**建议**：要么删除这些 section 的采集代码（减少数据库查询），要么添加对应的 `analyze_*` 函数。

## Example data packet section coverage

`example_data_packet.txt` 仅包含 13 个 section（不足以触发全部分析函数）。用 example 数据包测试时，约 20 个分析函数因 section 为空而静默返回。这是设计权衡——示例只展示最关键的故障维度。

## 新增 section 时的同步清单

1. Collector: 写采集 SQL + `sections.append(("new_section", data))`
2. Analyzer: 写 `analyze_new_section(sections)` 函数
3. Analyzer `generate_freeze_report()`: 加入 `all_issues.extend()`
4. SDK `_build_summary()`: 加入 `section_labels` 字典
5. SDK `cross_validate_with_rules()`: import + `rule_issues.extend()`
6. Example data packet: 如需测试覆盖，加入对应 SECTION
7. 测试文件: 添加对应测试用例
