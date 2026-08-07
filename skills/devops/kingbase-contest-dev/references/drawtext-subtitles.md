# ffmpeg drawtext 多段字幕

直接用 `drawtext` 滤镜在视频上烧录文字，无需 SRT 文件。适合需要在特定位置展示解释性文字的场景。

## 基础用法

```bash
ffmpeg -y -i input.mp4 \
  -vf "drawtext=fontfile='C\:/Windows/Fonts/simhei.ttf':\
text='字幕内容':fontsize=30:fontcolor=white:\
box=1:boxcolor=black@0.55:boxborderw=8:\
x=w-tw-20:y=18:enable='between(t,10,25'" \
  output.mp4
```

## 多段字幕（逗号链接多个 drawtext）

```bash
ffmpeg -y -i input.mp4 -vf "
drawtext=fontfile='C\:/Windows/Fonts/simhei.ttf':text='段1':fontsize=30:fontcolor=white:box=1:boxcolor=black@0.55:boxborderw=8:x=w-tw-20:y=18:enable='between(t,10,25)',
drawtext=fontfile='C\:/Windows/Fonts/simhei.ttf':text='段2':fontsize=30:fontcolor=white:box=1:boxcolor=black@0.55:boxborderw=8:x=w-tw-20:y=18:enable='between(t,25,30)',
drawtext=fontfile='C\:/Windows/Fonts/simhei.ttf':text='段3':fontsize=30:fontcolor=white:box=1:boxcolor=black@0.55:boxborderw=8:x=w-tw-20:y=18:enable='between(t,30,50)'
" output.mp4
```

## 参数说明

| 参数 | 说明 | 示例 |
|------|------|------|
| `fontfile` | 字体路径（Windows 冒号转义为 `\:`） | `C\:/Windows/Fonts/simhei.ttf` |
| `text` | 字幕文字（中文用 CJK 字体） | `'连上数据库，采集指标'` |
| `fontsize` | 字号 | `30`（1836px 宽视频） |
| `fontcolor` | 颜色 | `white` / `yellow` |
| `box` | 文字背景框（0=无，1=有） | `1` |
| `boxcolor` | 背景色 + 透明度 | `black@0.55`（半透明黑底） |
| `boxborderw` | 背景内边距 | `8` |
| `x` | X 坐标 | `w-tw-20`（右对齐，留 20px 边距） |
| `y` | Y 坐标 | `18`（距顶部 18px） |
| `enable` | 时间区间 | `'between(t,10,25)'` |

## 常用定位

- 右上角：`x=w-tw-20:y=18`
- 底部居中：`x=(w-tw)/2:y=h-th-40`
- 左上角：`x=20:y=18`
- 右下角：`x=w-tw-20:y=h-th-20`

## 字体选择

Windows 中文字体：
- SimHei（黑体）：`C\:/Windows/Fonts/simhei.ttf`
- SimSun（宋体）：`C\:/Windows/Fonts/simsun.ttc`
- Microsoft YaHei（微软雅黑）：`C\:/Windows/Fonts/msyh.ttc`

测试字体：
```bash
ffmpeg -y -ss 5 -t 3 -i input.mp4 \
  -vf "drawtext=fontfile='C\:/Windows/Fonts/simhei.ttf':text='测试中文字幕 Test':fontsize=36:fontcolor=white:x=w-tw-20:y=20" \
  _test.mp4 -loglevel error
```

## 优缺点

| 方式 | 优点 | 缺点 |
|------|------|------|
| **drawtext** | 无需 SRT 文件，位置灵活，可多段不同样式 | 命令行长，文字直接写在命令里 |
| **subtitles + SRT** | 时间轴在 SRT 中管理，修改方便 | 位置固定底部，样式有限 |

## 清理过程文件

生成字幕视频后，删除：
- 中间测试帧（`_frames/`、`_ref_frames/`）
- 测试视频片段（`_test_sub.mp4`）
- 原版 SRT（如已有烧录版）
- `__pycache__/`、`pdf_ocr/` 等中间目录

保留：原始视频 + 最终字幕版视频。
