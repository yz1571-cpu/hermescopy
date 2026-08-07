"""Merge scattered iPhone photo copies into ONE destination.
Handles Chinese paths natively (PowerShell can't).
Run before building skip list.

Usage: python merge_scattered.py
Edit sources/dest arrays for your situation.
"""
import os, shutil

# Edit these for your situation
sources = [
    r"E:\我的照片\2025",
    r"E:\iPhone_Photos\2025",
    r"D:\iPhone_Photos",
]
dest = r"E:\iPhone_Photos\2025"

os.makedirs(dest, exist_ok=True)
moved = 0
skipped = 0

for src in sources:
    if not os.path.isdir(src) or os.path.normpath(src) == os.path.normpath(dest):
        continue
    print(f"Scanning: {src}")
    for f in os.listdir(src):
        sp = os.path.join(src, f)
        if not os.path.isfile(sp):
            continue
        dp = os.path.join(dest, f)
        if os.path.exists(dp):
            os.remove(sp)
            skipped += 1
        else:
            shutil.move(sp, dp)
            moved += 1

final = len([f for f in os.listdir(dest) if os.path.isfile(os.path.join(dest, f))])
print(f"Moved: {moved}, Skipped(dup): {skipped}")
print(f"Final in {dest}: {final}")
