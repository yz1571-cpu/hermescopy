# Root Cause Chain Analysis

Automatically trace causal relationships between database issues.

## Causal Model

```
long_txn / idle_txn → lock_waits → dead_tuples → vacuum_fail → xid_age_growth → freeze_risk
    ↑                      ↑
  App BUG              ALTER TABLE / DDL
```

## Detection Logic

1. **Has freeze?** → `re.findall(r'XID年龄:\s*([\d,]+)', tx_text)` (XID age found)
2. **Has locks?** → `'当前无锁等待' not in lock_text` (not the "no locks" message)
3. **Has long txns?** → `'当前无长事务' not in txn_text` (not the "no long txns" message)
4. **Has idle txns?** → `'idle' in txn_text.lower()` and not all idle=0
5. **Has dead tuples?** → `re.search(r'死元组比例:\s*([\d.]+)%', vac_text)`
6. **No autovacuum?** → `'最后AUTOVACUUM: None' in vac_text`

## Chain Types

### Chain 1: Long Transaction → Freeze
```
[根因] 长时间未提交事务 (idle in transaction / 慢查询)
  ↓   持有行锁/表锁不释放
  ↓   阻塞其他会话 (锁等待)
  ├─ 最长事务: 1800s
  ├─ 最长空闲事务: 1800s
  └─ 最长锁等待: 143s
  ↓   UPDATE/DELETE 产生的死元组无法被 VACUUM 清理
  └─ 最高死元组比例: 37.6%
  ↓   autovacuum 被阻塞或未运行
  ↓   事务ID持续增长
  └─🚨 XID年龄: 1,850,000,000 (距回卷仅剩 297,483,647)
```

### Chain 2: DDL at Peak → Business Blockage
```
[根因] 在业务高峰期执行 DDL (ALTER TABLE / VACUUM FULL / CREATE INDEX)
  ↓   DDL 获取 AccessExclusiveLock (最高级别表锁)
  ↓   阻塞所有对该表的读写操作
  └─ 最长等待: 143s → 业务雪崩
```

## Triggers
- Trigger Chain 1 when `has_long_txn` is true
- Trigger Chain 2 when lock_text contains `ALTER TABLE|VACUUM FULL|CREATE INDEX`

## Output Format
Render as markdown code blocks with ASCII arrows for maximum terminal compatibility.
