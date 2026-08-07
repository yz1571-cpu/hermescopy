# Risk Scoring Engine Pattern

Multi-dimensional diagnostic scoring for database health analysis. Total 0-1000.

## Dimension Weights

| Dimension | Max Score | Rationale |
|-----------|-----------|-----------|
| Transaction ID freeze | 400 | Wraparound is irreversible, highest priority |
| Lock contention | 150 | Blocks all concurrent operations |
| Long transactions | 100 | Root cause of lock + freeze issues |
| VACUUM / dead tuples | 80 | Table bloat degrades everything |
| WAL / checkpoint | 80 | Write bottleneck |
| Connection pool | 80 | Denial of service risk |
| Memory / cache | 60 | Hit ratio affects all queries |
| I/O | 50 | Disk saturation |

## Scoring Formula Per Dimension

### Transaction ID Freeze
```
XID age > 1.9B  → 400  (CRITICAL)
XID age > 1.8B  → 350
XID age > 1.5B  → 280
XID age > 1.0B  → 180
XID age > 500M  → 80
else            → 20
```

### Lock Contention
```
score = min(150, max_wait_seconds * 0.5 + deadlock_count * 20)
```

### Long Transactions
```
txn_score = min(100, max_duration_seconds / 60 + txn_count * 10)
idle_score = min(100, max_idle_seconds / 120 + idle_count * 15)
score = max(txn_score, idle_score)
```

## Risk Levels
```
800-1000: 🔴 CRITICAL
600-799:  🟠 DANGER
400-599:  🟡 WARNING
200-399:  🔵 WATCH
0-199:    🟢 HEALTHY
```

## Progress Bar Rendering
```python
pct = score_val / max_score * 100
bar = '█' * int(pct / 5) + '░' * (20 - int(pct / 5))
```
