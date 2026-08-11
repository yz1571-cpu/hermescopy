---
name: hermes-profile-backup
description: "Backup Hermes profile to GitHub with secret redaction."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [Hermes, Backup, GitHub, Git, Sanitization, Cron]
    related_skills: [github-repo-management, hermes-agent]
---

# Hermes Profile Backup to GitHub

Back up the active Hermes profile (`~/.hermes/` or `~/AppData/Local/hermes/`) to a private GitHub repo — skills, memories, config, cron jobs — with automatic secret sanitization so GitHub push protection doesn't block.

## What to Back Up

| Path | Content |
|------|---------|
| `skills/` | All user + curator-managed skills |
| `memories/MEMORY.md` | Agent's personal notes (may contain API keys, passwords) |
| `memories/USER.md` | User profile (may contain passwords, credentials) |
| `config.yaml` | Hermes config (contains API keys in `model.api_key`) |
| `cron/jobs.json` | Scheduled job definitions |
| `.gitignore` | Excludes runtime/temp dirs |

## What to Exclude (.gitignore)

```
cache/
logs/
audio_cache/
image_cache/
state-snapshots/
hermes-agent/
__pycache__/
*.pyc
*.lock
auth.json
auth.lock
bin/
lsp/
pastes/
checkpoints/
cron/output/
pairing/
*.bak.*
*.tar.gz
models_dev_cache.json
ollama_cloud_models_cache.json
```

## Pitfalls

### GitHub Push Protection Scans ALL History
If ANY commit in the repo's history contains a secret (Lark app_secret, API keys, passwords, PAT tokens), GitHub rejects the push even if later commits redact it. The error looks like:
```
GH013: Repository rule violations found
- Lark Application Secret — commit: abc123, path: memories/MEMORY.md:11
```
**Fix**: Delete `.git/`, re-init, make a single clean commit with only redacted content. Never try `git rebase` to rewrite history — it's fragile and error-prone for this case.

### Windows `git init` Defaults to `master`
On Windows, `git init` creates a `master` branch, not `main`. Push with `git push -u origin master`.

### Sanitization Must Be Reversible
The backup script temporarily overwrites sensitive files with redacted versions, commits, pushes, then restores originals in a `finally` block. Never skip the restore — the agent needs real credentials to function.

### Token-Embedded Remote URLs
Avoid needing `gh auth login` or credential helpers. Use:
```bash
git remote add origin https://username:ghp_TOKEN@github.com/user/repo.git
```

## Workflow

### First-Time Setup

1. User creates a private repo on GitHub
2. User generates a PAT at https://github.com/settings/tokens (scope: `repo`)
3. Agent initializes git, sanitizes, commits, pushes:

```python
import subprocess, re, os
from pathlib import Path

HERMES = Path(os.environ.get("HERMES_HOME", os.path.expanduser("~/AppData/Local/hermes")))

REDACT = {
    r"app_secret=[\w]+": "app_secret=[REDACTED]",
    r"QC-[\w-]+": "[REDACTED]",
    r"pwd \d+": "pwd [REDACTED]",
    r"SmileLilac[A-Za-z]+": "[REDACTED]",
    r"Zhangyangyi\d+": "[REDACTED]",
    r"200311170710": "[REDACTED]",
}

# Backup originals, write sanitized versions
originals = {}
for f in ["config.yaml", "memories/MEMORY.md", "memories/USER.md"]:
    fp = HERMES / f
    if fp.exists():
        originals[f] = fp.read_text("utf-8")
        text = originals[f]
        for pat, repl in REDACT.items():
            text = re.sub(pat, repl, text)
        fp.write_text(text, encoding="utf-8")

try:
    os.chdir(HERMES)
    subprocess.run(["git", "init"], check=True)
    subprocess.run(["git", "add", ".gitignore", "skills/", "memories/MEMORY.md",
                     "memories/USER.md", "config.yaml", "cron/jobs.json"], check=True)
    subprocess.run(["git", "commit", "-m", "hermes backup"], check=True)
    subprocess.run(["git", "remote", "add", "origin",
                     f"https://user:TOKEN@github.com/user/repo.git"], check=True)
    subprocess.run(["git", "push", "-u", "origin", "master"], check=True)
finally:
    # Restore originals
    for f, content in originals.items():
        (HERMES / f).write_text(content, encoding="utf-8")
```

### Auto-Backup Cron

Set a Hermes cron job to run every 6 hours:
```python
cronjob(action='create', name='hermes-github-backup',
        prompt='Run `python <hermes_home>/scripts/auto_backup.py` and report output.',
        schedule='every 6h', script='auto_backup.py')
```

The script lives at `~/.hermes/scripts/auto_backup.py` (required path for cron `script` parameter).

### Extending the Redaction Map

When you save new secrets to memory (API keys, passwords, tokens), add matching regex patterns to the `REDACT` dict in the backup script. Keep patterns narrow enough to avoid false positives on legitimate content.
