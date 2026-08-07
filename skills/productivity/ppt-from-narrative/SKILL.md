---
name: ppt-from-narrative
description: "从素材文章快速生成PPT：python-pptx单页/多页，配色方案，双栏布局，数据点提取。"
tags: [pptx, presentation, python-pptx, layout, color-scheme]
trigger: 做PPT | 一页PPT | 素材转PPT | 科技感PPT | 项目介绍PPT
---

# 从素材文章快速生成PPT

## 触发条件
用户给一篇文章/素材/链接，要求生成PPT（通常是一页或几页）。

## 主要步骤

### 1. 提取关键信息
从素材中提取：
- 核心定位/定义（1-2句）
- 关键数据点（百分比、金额、数量）
- 已验证案例（3-5个）
- 规划/目标（数字化的）
- 与用户业务的结合点

### 2. 配色方案
```python
from pptx.util import Inches, Pt, Emu
from pptx.dml.color import RGBColor

# 科技蓝白绿
BG_DARK = RGBColor(0x0D, 0x1B, 0x2A)      # 深蓝背景
ACCENT_BLUE = RGBColor(0x00, 0x96, 0xD6)   # 标题蓝
ACCENT_GREEN = RGBColor(0x00, 0xC9, 0xA7)  # 强调绿
TEXT_WHITE = RGBColor(0xFF, 0xFF, 0xFF)     # 正文白
TEXT_GRAY = RGBColor(0xB0, 0xB0, 0xB0)     # 次要灰

# 纯黑正式
BG_WHITE = RGBColor(0xFF, 0xFF, 0xFF)
TEXT_BLACK = RGBColor(0x00, 0x00, 0x00)
ACCENT_DARK = RGBColor(0x33, 0x33, 0x33)
```

### 3. 单页双栏布局
```python
from pptx import Presentation
from pptx.util import Inches, Pt

prs = Presentation()
prs.slide_width = Inches(13.333)
prs.slide_height = Inches(7.5)
slide = prs.slides.add_slide(prs.slide_layouts[6])  # 空白布局

# 左栏
left_box = slide.shapes.add_textbox(Inches(0.5), Inches(1.2), Inches(6), Inches(5.5))
tf = left_box.text_frame
tf.word_wrap = True

# 右栏
right_box = slide.shapes.add_textbox(Inches(6.8), Inches(1.2), Inches(6), Inches(5.5))
tf2 = right_box.text_frame
tf2.word_wrap = True
```

### 4. 添加格式化文本
```python
def add_bullet(tf, text, bold=False, size=14, color=TEXT_WHITE):
    p = tf.add_paragraph()
    p.space_before = Pt(6)
    run = p.add_run()
    run.text = f"• {text}"
    run.font.size = Pt(size)
    run.font.color.rgb = color
    run.font.bold = bold

def add_title(tf, text, size=20, color=ACCENT_BLUE):
    p = tf.add_paragraph()
    run = p.add_run()
    run.text = text
    run.font.size = Pt(size)
    run.font.color.rgb = color
    run.font.bold = True
```

### 5. 底部来源标注
```python
footer = slide.shapes.add_textbox(Inches(0.5), Inches(6.8), Inches(12), Inches(0.5))
tf = footer.text_frame
p = tf.add_paragraph()
run = p.add_run()
run.text = "合作资源来源：xxx"
run.font.size = Pt(10)
run.font.color.rgb = TEXT_GRAY
```

### 6. 保存
```python
prs.save(r'C:\Users\china\Desktop\项目名-主题.pptx')
```

## 布局模式选择
| 场景 | 布局 |
|------|------|
| 资源介绍+结合点 | 左右双栏 |
| 时间线/流程 | 横向箭头 |
| 数据对比 | 表格 |
| 纯文字总结 | 单栏大文本 |
| 多项目并列 | 3列卡片 |

## 坑点
- `prs.slide_layouts[6]` 是空白布局，最灵活
- 宽屏16:9用 `Inches(13.333) x Inches(7.5)`
- python-pptx不支持渐变背景，用纯色矩形模拟
- 文本框超出slide边界不会自动换行，要设word_wrap=True
- 中文字体在Mac上可能不显示，用微软雅黑(Microsoft YaHei)最安全
- 文件名带中文+英文方便辨识
