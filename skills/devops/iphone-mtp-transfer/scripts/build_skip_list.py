"""Build skip list JSON from destination folders.
Handles Chinese paths (PowerShell can't reliably).
PS1 copy script reads this JSON to skip already-copied files.

Usage: python build_skip_list.py
Edit dirs/output for your situation.
"""
import os, json

# Scan all these directories for existing files
dirs_to_scan = [
    r"E:\iPhone_Photos\2025",
    r"E:\我的照片\2025",
]
output = r"C:\Users\china\skip_list.json"

existing = set()
for d in dirs_to_scan:
    if os.path.isdir(d):
        for f in os.listdir(d):
            if os.path.isfile(os.path.join(d, f)):
                existing.add(f)

with open(output, "w") as fp:
    json.dump(list(existing), fp)

print(f"Skip list: {len(existing)} files -> {output}")
