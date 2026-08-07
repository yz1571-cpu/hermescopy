---
name: postgres-freeze-remediation
description: Diagnose and fix transaction ID wraparound (freeze) in PostgreSQL / KingbaseES databases — VACUUM FREEZE, parameter tuning, and prevention.
tags: [postgresql, kingbase, freeze, vacuum, xid-wraparound, database-admin]
---

# PostgreSQL / KingbaseES Freeze Remediation

Fix transaction ID wraparound risk in PostgreSQL and KingbaseES (KES) databases. Covers the full lifecycle: diagnosis, emergency VACUUM FREEZE, parameter tuning, and verification.

## Trigger

Use when:
- User reports database "freeze" or "freeze risk" in PostgreSQL / KingbaseES
- A freeze report shows high XID age (>1 billion, especially approaching 2.1B)
- `age(datfrozenxid)` or `age(relfrozenxid)` is dangerously high
- User asks to "optimize" or "fix" a database freeze issue

## Workflow

### Step 1: Diagnose — check XID age

Always start by confirming the actual state before taking action.

```sql
-- Database-level XID age
SELECT datname, age(datfrozenxid) AS xid_age,
       2147483647 - age(datfrozenxid) AS xid_remaining
FROM sys_database   -- Kingbase: sys_database; PostgreSQL: pg_database
WHERE datname = '<target_db>';

-- Table-level: find high-risk tables
SELECT n.nspname || '.' || c.relname AS table_name,
       age(c.relfrozenxid) AS xid_age
FROM sys_class c   -- Kingbase: sys_class; PostgreSQL: pg_class
JOIN sys_namespace n ON n.oid = c.relnamespace   -- sys_namespace / pg_namespace
WHERE c.relkind IN ('r', 't', 'm')
  AND age(c.relfrozenxid) > 500000000
ORDER BY age(c.relfrozenxid) DESC;
```

Risk levels:
- `< 1B`: Normal
- `1B – 1.5B`: Schedule VACUUM
- `1.5B – 1.8B`: Emergency VACUUM this week
- `> 1.8B`: **CRITICAL** — immediate VACUUM FREEZE or database will shut down at 2.1B

### Step 2: Emergency fix — VACUUM FREEZE

Run on the most critical tables first, then the whole database.

```sql
-- Freeze the worst table first
VACUUM FREEZE ANALYZE <schema>.<table>;

-- Then freeze everything in the current database
VACUUM FREEZE ANALYZE;
```

`VACUUM FREEZE` marks all tuples as frozen, resetting their XID age to zero. The table remains readable/writable during this operation, but there may be a performance impact from I/O.

### Step 3: Prevent recurrence — tune autovacuum

```sql
-- Lower the freeze trigger threshold (default ~200M, target 100M)
ALTER SYSTEM SET autovacuum_freeze_max_age = 100000000;

-- Lower table-level freeze age
ALTER SYSTEM SET vacuum_freeze_table_age = 80000000;

-- Make vacuum more aggressive (0 = no delay between pages)
ALTER SYSTEM SET autovacuum_vacuum_cost_delay = 0;

-- Increase cost limit so vacuum processes more per cycle
ALTER SYSTEM SET autovacuum_vacuum_cost_limit = 2000;

-- Apply changes
SELECT sys_reload_conf();   -- Kingbase
-- PostgreSQL: SELECT pg_reload_conf();
```

### Step 4: Verify

```sql
-- Confirm XID age is now safe
SELECT datname, age(datfrozenxid) AS xid_age
FROM sys_database WHERE datname = '<target_db>';

-- Confirm autovacuum is enabled
SHOW autovacuum;
```

### Step 5: If XID age is STILL high after VACUUM

Blockers to check:

```sql
-- Long-running transactions block vacuum from cleaning up old XIDs
SELECT pid, usename, query, xact_start,
       EXTRACT(EPOCH FROM (now() - xact_start)) AS duration_sec
FROM sys_stat_activity   -- Kingbase: sys_stat_activity; PG: pg_stat_activity
WHERE xact_start < now() - interval '5 minutes'
ORDER BY xact_start;
```

If a long transaction is found, you may need to terminate it (`SELECT pg_terminate_backend(<pid>)`) before retrying VACUUM FREEZE.

## KingbaseES vs PostgreSQL naming

KingbaseES uses `sys_*` prefixes where PostgreSQL uses `pg_*`:

| PostgreSQL | KingbaseES |
|---|---|
| `pg_database` | `sys_database` |
| `pg_class` | `sys_class` |
| `pg_namespace` | `sys_namespace` |
| `pg_stat_activity` | `sys_stat_activity` |
| `pg_reload_conf()` | `sys_reload_conf()` |
| `psql` | `ksql` |

The SQL fix template (`templates/fix_freeze.sql`) uses Kingbase `sys_*` naming. For pure PostgreSQL, swap `sys_` → `pg_`.

## Pitfalls

- **WSL-hosted Kingbase**: Port 54321 may not forward to Windows. Connect from inside WSL with `wsl -d Ubuntu-22.04 -- ksql ...` or copy the SQL file into WSL and run it there.
- **ksycopg2 not available**: The Kingbase Python driver may not be installed. Standard `psycopg2-binary` works as a drop-in replacement because KingbaseES speaks the PostgreSQL wire protocol. Add a fallback import: `import psycopg2 as ksycopg2`. Install with `pip install psycopg2-binary`.
- **Docker Kingbase container has broken Python**: The official image (openEuler 21.03) ships with `/usr/lib64/python3.8/` empty — `python3` fails with `No module named 'encodings'`. Since `yum` is Python-based, it's a catch-22. Additionally, the container has **no internet access**, so RPMs/wheels must be downloaded on the WSL host and `docker cp`'d in. The container is **recreated on Docker Desktop restart**, losing all fixes. Best practice: install psycopg2 on the WSL host and run the collector from there. Full recipes in `references/kingbase-docker-python-fix.md`.
- **Python 3.8 in containers needs ensurepip**: `get-pip.py` requires Python ≥ 3.10. Use `python3 -m ensurepip --default-pip` instead.

## BIC-QA Contest Compliance

When building a collector for the Kingbase contest, the metadata section in the data packet MUST contain exactly 5 fields: `db_type` (always `"2114"`), `tool_code`, `start_time`, `end_time`, and `debug`. Missing any field results in a score of zero. Full spec and implementation pattern in `references/bic-qa-metadata-format.md`.
- **psql can connect to Kingbase** because KES speaks the PostgreSQL wire protocol, but it may not understand Kingbase-specific `sys_*` views on older versions.
- **VACUUM FREEZE can be I/O intensive**. Run during low-traffic windows. If the table is huge, consider `VACUUM FREEZE` on it alone before the full database scan.
- **Never cancel a VACUUM FREEZE mid-flight** on the last table approaching 2.1B — it could push the database past wraparound and into emergency shutdown. Let it finish.
- **Kingbase default superuser is `system`**, not `postgres`. Common default password: varies by installation.
