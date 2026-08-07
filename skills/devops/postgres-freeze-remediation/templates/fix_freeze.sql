-- ============================================================
-- PostgreSQL / KingbaseES Freeze 紧急修复脚本
-- 模板文件 — 将 <placeholder> 替换为实际值后执行
-- ============================================================

-- ⚠️ 执行前:
-- 1. 在业务低峰期执行
-- 2. VACUUM FREEZE 期间表仍可读写，I/O 可能有影响
-- 3. 绝对不要在 XID 接近 21 亿时取消 VACUUM

-- ============================================================
-- 第一步：确认当前状态
-- ============================================================

-- 数据库级 XID 年龄 (Kingbase: sys_database, PostgreSQL: pg_database)
SELECT
    datname,
    age(datfrozenxid) AS xid_age,
    2147483647 - age(datfrozenxid) AS xid_remaining,
    CASE
        WHEN age(datfrozenxid) > 1800000000 THEN 'CRITICAL'
        WHEN age(datfrozenxid) > 1500000000 THEN 'DANGER'
        WHEN age(datfrozenxid) > 1000000000 THEN 'WARNING'
        ELSE 'NORMAL'
    END AS status
FROM <sys_or_pg>_database
WHERE datname = '<database_name>';

-- 高危表 (XID > 5亿)
SELECT
    n.nspname || '.' || c.relname AS table_name,
    age(c.relfrozenxid) AS xid_age,
    pg_size_pretty(pg_total_relation_size(c.oid)) AS size,
    CASE
        WHEN age(c.relfrozenxid) > 1800000000 THEN 'CRITICAL'
        WHEN age(c.relfrozenxid) > 1500000000 THEN 'DANGER'
        WHEN age(c.relfrozenxid) > 1000000000 THEN 'WARNING'
        ELSE 'OK'
    END AS risk
FROM <sys_or_pg>_class c
JOIN <sys_or_pg>_namespace n ON n.oid = c.relnamespace
WHERE c.relkind IN ('r', 't', 'm')
  AND age(c.relfrozenxid) > 500000000
ORDER BY age(c.relfrozenxid) DESC;

-- ============================================================
-- 第二步：执行 VACUUM FREEZE
-- ============================================================

-- 先冻结最高危的表
VACUUM FREEZE ANALYZE <schema>.<table>;

-- 全库冻结
VACUUM FREEZE ANALYZE;

-- ============================================================
-- 第三步：调优 autovacuum
-- ============================================================

-- 查看当前配置
SELECT name, setting, unit
FROM <sys_or_pg>_settings
WHERE name IN (
    'autovacuum_freeze_max_age',
    'autovacuum_vacuum_cost_delay',
    'autovacuum_vacuum_cost_limit',
    'vacuum_freeze_min_age',
    'vacuum_freeze_table_age'
)
ORDER BY name;

-- 降低触发阈值
ALTER SYSTEM SET autovacuum_freeze_max_age = 100000000;
ALTER SYSTEM SET vacuum_freeze_table_age = 80000000;

-- 让 VACUUM 更激进
ALTER SYSTEM SET autovacuum_vacuum_cost_delay = 0;
ALTER SYSTEM SET autovacuum_vacuum_cost_limit = 2000;

-- 重载配置 (Kingbase: sys_reload_conf, PostgreSQL: pg_reload_conf)
SELECT <sys_or_pg>_reload_conf();

-- ============================================================
-- 第四步：验证修复
-- ============================================================

SELECT
    datname,
    age(datfrozenxid) AS xid_age,
    CASE WHEN age(datfrozenxid) < 1000000000 THEN 'OK' ELSE 'STILL AT RISK' END AS status
FROM <sys_or_pg>_database
WHERE datname = '<database_name>';

-- ============================================================
-- 如果仍然高危 — 排查长事务阻塞
-- ============================================================

SELECT pid, usename, query, xact_start,
       EXTRACT(EPOCH FROM (now() - xact_start)) AS duration_sec
FROM <sys_or_pg>_stat_activity
WHERE xact_start < now() - interval '5 minutes'
ORDER BY xact_start;
