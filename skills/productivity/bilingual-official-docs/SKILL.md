---
name: bilingual-official-docs
description: "python-docx双语正式文档（实习证明、证书、官方文件）。A4排版、中英双页、字体规范、留空不瞎编。"
tags: [docx, bilingual, certificate, internship, official]
trigger: 实习证明 | 证书 | 官方文件 | 中英文文档 | Certificate
---

# 双语正式文档生成

## 触发条件
用户要求生成实习证明、证书、官方文件等中英文双语文档。

## 核心原则
1. **不知道的信息用"___"留空，绝不瞎编**（联系人、电话、地址、签名人）
2. Word文件被占用会报错，先检测或换文件名
3. 纯黑色格式，正规排版

## 主要步骤

### 1. 文档结构
```python
from docx import Document
from docx.shared import Pt, Cm, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH

doc = Document()
section = doc.sections[0]
section.top_margin = Cm(2.5)
section.bottom_margin = Cm(2.5)
section.left_margin = Cm(3)
section.right_margin = Cm(3)
```

### 2. 字体规范
- 中文标题：黑体(SimHei) 26-28pt
- 中文正文：宋体(SimSun) 14pt，首行缩进28pt
- 英文标题：Times New Roman 26-28pt bold
- 英文正文：Times New Roman 14pt，首行缩进28pt
- 行距：1.8倍

### 3. 页面布局
```
第1页：中文
  - 空行(3-4个)
  - 标题居中
  - 正文段落(首行缩进)
  - 空行(3-4个)
  - 落款右对齐(单位/盖章/日期)

doc.add_page_break()

第2页：英文
  - 同样结构
```

### 4. 关键操作

#### 插入段落到中间位置（add_paragraph只能加到末尾）
```python
from docx.oxml.ns import qn
target_elem = doc.paragraphs[N]._element
parent = target_elem.getparent()
new_p = doc.add_paragraph()
new_p.clear()
run = new_p.add_run('要插入的内容')
run.font.size = Pt(14)
new_p_elem = new_p._element
parent.remove(new_p_elem)
target_elem.addnext(new_p_elem)
```

#### 修改已有段落文本（保留格式）
```python
p = doc.paragraphs[N]
for run in p.runs:
    if '旧文本' in run.text:
        run.text = run.text.replace('旧文本', '新文本')
```

#### 清除段落重写
```python
p = doc.paragraphs[N]
p.clear()
run = p.add_run('新内容')
run.font.size = Pt(14)
run.font.name = 'SimSun'
```

### 5. 文件检测
```python
import os
filepath = r'C:\Users\china\Desktop\xxx.docx'
if os.path.exists(filepath):
    try:
        with open(filepath, 'r+b'):
            pass  # 文件未占用
    except PermissionError:
        filepath = filepath.replace('.docx', '-v2.docx')  # 换文件名
```

## 坑点
- `add_paragraph()` 只能追加到文档末尾，不能插入中间
- Word打开文件时python-docx写入会PermissionError
- 英文部分的中文括号要用半角括号
- 落款日期格式：中文"2026年7月30日"，英文"July 30, 2026"
- 联系人/电话/护照号等个人信息，用户没给就留空"___"

## 文件命名规范
`中文名-English Name-姓名.docx`
例：`实习证明-Internship Certificate-张洋溢.docx`
