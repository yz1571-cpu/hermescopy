"""Hermes auto-backup to GitHub. Run via cron or manually.

Temporarily redacts secrets from sensitive files, commits, pushes, then restores originals.
Place at ~/.hermes/scripts/auto_backup.py for cron compatibility.
"""
import subprocess, sys, os, re
from pathlib import Path
from datetime import datetime

HERMES = Path(os.environ.get("HERMES_HOME", os.path.expanduser("~/AppData/Local/hermes")))
TRACKED = [".gitignore", "config.yaml", "memories/MEMORY.md", "memories/USER.md", "skills/", "cron/jobs.json"]

# Add new secret patterns here as needed — keep narrow to avoid false positives
REDACT = {
    r"app_secret=[\w]+": "app_secret=[REDACTED]",
    r"QC-[\w-]+": "[REDACTED]",
    r"pwd \d+": "pwd [REDACTED]",
    r"SmileLilac[A-Za-z]+": "[REDACTED]",
    r"Zhangyangyi\d+": "[REDACTED]",
    r"200311170710": "[REDACTED]",
}


def sanitize(text: str) -> str:
    for pat, repl in REDACT.items():
        text = re.sub(pat, repl, text)
    return text


def has_changes():
    r = subprocess.run(["git", "-C", str(HERMES), "status", "--porcelain"],
                       capture_output=True, text=True)
    return bool(r.stdout.strip())


def main():
    os.chdir(HERMES)

    # Save originals and write sanitized versions
    originals = {}
    sensitive = ["config.yaml", "memories/MEMORY.md", "memories/USER.md"]
    for f in sensitive:
        fp = HERMES / f
        if fp.exists():
            originals[f] = fp.read_text(encoding="utf-8")
            fp.write_text(sanitize(originals[f]), encoding="utf-8")

    try:
        subprocess.run(["git", "add"] + TRACKED, cwd=HERMES, check=True)

        if not has_changes():
            print("No changes to backup.")
            return

        timestamp = datetime.now().strftime("%Y-%m-%d %H:%M")
        subprocess.run(
            ["git", "commit", "-m", f"auto-backup {timestamp}"],
            cwd=HERMES, check=True
        )

        r = subprocess.run(
            ["git", "push", "origin", "master"],
            cwd=HERMES, capture_output=True, text=True, timeout=120
        )
        if r.returncode == 0:
            print(f"Backup pushed: {timestamp}")
        else:
            print(f"Push failed: {r.stderr[:300]}", file=sys.stderr)
            sys.exit(1)
    finally:
        # Always restore originals
        for f, content in originals.items():
            (HERMES / f).write_text(content, encoding="utf-8")


if __name__ == "__main__":
    main()
