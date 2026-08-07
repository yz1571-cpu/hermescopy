# Kingbase Docker Container: Python Environment Fix

## Problem

The official KingbaseES Docker image (`kingbase_v009r001c010b0004_single_x86:v1`, based on openEuler 21.03) ships with a **broken Python 3 installation**: the `python3` binary exists at `/usr/bin/python3.8` but `/usr/lib64/python3.8/` is completely empty — no standard library modules. Any `python3` invocation fails with:

```
Fatal Python error: init_fs_encoding: failed to get the Python codec of the filesystem encoding
ModuleNotFoundError: No module named 'encodings'
```

This creates a catch-22: `yum` / `dnf` are Python-based, so they can't fix Python either.

## Container details

- **OS**: openEuler 21.03 (x86_64)
- **Package manager**: yum (RPM-based), broken when Python is broken
- **RPM repo**: `http://archives.openeuler.openatom.cn/openEuler-21.03/OS/x86_64/Packages/`
- **Python version**: 3.8.5

## Fix recipe

All commands run from WSL host (`wsl -d Ubuntu-22.04`), targeting the `kingbase` container.

### 1. Download and force-reinstall python3 RPM

```bash
# Download the python3 RPM inside the container
sudo docker exec -u root kingbase curl -sLo /tmp/python3.rpm \
  "http://archives.openeuler.openatom.cn/openEuler-21.03/OS/x86_64/Packages/python3-3.8.5-7.oe1.x86_64.rpm"

# Force reinstall (ignore IMA digest errors — Docker can't do IMA)
sudo docker exec -u root kingbase rpm -ivh --force --nodeps /tmp/python3.rpm

# Verify
sudo docker exec kingbase python3 -c "print(123)"
```

The `rpm` command may show IMA digest errors (`could not apply security.ima`) and even segfault — the files are extracted before the crash. Verify with `python3 -c "print(123)"` — if it prints `123`, Python is fixed.

### 2. Install pip (Python 3.8 — use ensurepip, NOT get-pip.py)

`get-pip.py` requires Python ≥ 3.10 as of mid-2026. For Python 3.8 containers, use the built-in `ensurepip`:

```bash
sudo docker exec -u root kingbase python3 -m ensurepip --default-pip

# Verify
sudo docker exec kingbase pip3 --version
```

### 3. Install psycopg2-binary (ksycopg2 replacement)

```bash
# Use Tsinghua mirror for speed in China
sudo docker exec -u root kingbase pip3 install psycopg2-binary \
  -i https://pypi.tuna.tsinghua.edu.cn/simple

# Verify
sudo docker exec kingbase python3 -c "import psycopg2; print(psycopg2.__version__)"
```

### 4. Run the collector script

```bash
# Copy script into container
sudo docker cp kingbase_freeze_collector.py kingbase:/tmp/collector.py

# Run
sudo docker exec kingbase python3 /tmp/collector.py \
  --host 127.0.0.1 --port 54321 \
  --database test --username system \
  --password Zhangyangyi2003 \
  --output /tmp/data.txt

# Copy results out
sudo docker cp kingbase:/tmp/data.txt ./
```

## ⚠️ Container has no internet access\n\nThe Kingbase Docker container **cannot reach external networks**. DNS resolution fails, so `curl`, `pip install`, and `yum` can't reach repos. This means:\n- RPMs must be downloaded on the WSL **host** (which has internet), then `docker cp`'d into the container\n- Python wheels must be downloaded on the host with `pip download`, then copied in and installed with `pip install /tmp/wheel.whl`\n- After Docker Desktop restarts, the container is **recreated with a new ID** — all in-container fixes (Python, pip, psycopg2) are LOST and must be reapplied\n\n**Recommended approach**: Install psycopg2 on the WSL host and run the collector from WSL connecting to the container via `localhost:54321`. This avoids the container's network restrictions entirely.\n\n```bash\n# On WSL host (has internet)\npip3 install psycopg2-binary -i https://pypi.tuna.tsinghua.edu.cn/simple\n\n# Run collector from WSL host, connecting to container\ncd /mnt/d/path/to/project\npython3 kingbase_freeze_collector.py \\\n  --host 127.0.0.1 --port 54321 \\\n  --database test --username system --password Zhangyangyi2003\n```\n\n## TCP vs Unix socket authentication\n\n`ksql` inside the container connects via Unix socket with trust auth (no password needed). TCP connections on port 54321 **require password** (`Zhangyangyi2003` for user `system`). The Python `psycopg2` driver uses TCP by default, so a password is always required.\n\n## ksycopg2 → psycopg2 fallback pattern

The Kingbase collector script imports `ksycopg2` (Kingbase's proprietary PostgreSQL driver). When `ksycopg2` isn't available, standard `psycopg2` works perfectly because KingbaseES speaks the PostgreSQL wire protocol.

Fallback import pattern to add to Kingbase Python scripts:

```python
try:
    import ksycopg2
    from ksycopg2.extras import RealDictCursor
except ImportError:
    try:
        import psycopg2 as ksycopg2
        from psycopg2.extras import RealDictCursor
    except ImportError:
        print("错误: 需要安装 ksycopg2 或 psycopg2。请运行: pip install psycopg2-binary")
        sys.exit(1)
```

The `import psycopg2 as ksycopg2` alias means all downstream code using `ksycopg2.connect()`, `ksycopg2.extras`, etc. works without modification.
