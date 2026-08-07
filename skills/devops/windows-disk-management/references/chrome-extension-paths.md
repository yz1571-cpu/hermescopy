# Chrome Extension Path After Disk Migration

## Problem
Moving Desktop files from C: to D: breaks Chrome extensions loaded from `~\Desktop\...`. Chrome stores the absolute path and won't follow junctions to D:.

## Symptom
Extension shows "未能成功加载扩展程序 — 清单文件缺失或不可读取"

## Fix
Option A: Re-extract the extension zip to the original C: path
Option B: Remove and re-add the extension pointing to D: path (Chrome file picker may not support Chinese D: paths)
Option C (recommended): Keep the extracted extension folder on C: drive permanently

For BIC-QA contest plugin specifically:
- Zip is at: `金仓702\...\BIC-QA浏览器插件\BIC-QA大赛专版1.0.zip`
- Extract to: same directory on C: (not D:)
- Chrome path: `C:\Users\china\Desktop\金仓702\...\BIC-QA浏览器插件\BIC-QA大赛专版1.0`
