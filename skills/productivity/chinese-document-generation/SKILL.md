---
name: chinese-document-generation
description: "Generate structured Chinese Word documents from source material — policy summaries, analytical reports, bilingual documents. Covers python-docx workflows, font pitfalls, and output structure patterns."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [windows]
metadata:
  hermes:
    tags: [Word, DOCX, Chinese, Summary, Report, python-docx, Document-Generation]
    related_skills: [ocr-and-documents, bilingual-official-docs, powerpoint]
---

# Chinese Document Generation

Generate structured Chinese Word (.docx) documents from source material using python-docx.
Covers: policy report summaries, analytical documents, structured output with Chinese fonts.

For DOCX *reading*: see `ocr-and-documents` skill (python-docx parses structure).
For PPTX: see `powerpoint` skill.
For official bilingual certificates: see `bilingual-official-docs` skill.

## Critical: execute_code Sandbox Isolation (Windows)

**`execute_code` runs in a different Python environment than terminal.**

- `execute_code` → uv-managed Python at `C:\Users\china\AppData\Roaming\uv\python\cpython-3.11-windows-x86_64`
- Terminal `python` → miniconda at `C:\Users\china\miniconda3`
- `pip install X` in terminal does NOT make X available inside `execute_code`

**Fix**: Always write .py scripts to disk and run via `python script.py` in terminal.
Never `import docx` or `import PyPDF2` inside `execute_code` unless explicitly installed there.

## PDF长文 → 中文结构化摘要 Workflow

See `references/pdf-to-chinese-summary.md` for the full recipe.

Quick summary:
1. Extract PDF text via terminal script (PyPDF2 or pymupdf)
2. Read extracted text with `read_file` (paginate for 300K+ char docs)
3. Generate structured Word document with python-docx script
4. Run script via terminal, verify output, clean up temp files

## python-docx Chinese Font Setup

```python
from docx import Document
from docx.shared import Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml.ns import qn

doc = Document()
style = doc.styles['Normal']
style.font.name = '微软雅黑'
style.font.size = Pt(11)
style.element.rPr.rFonts.set(qn('w:eastAsia'), '微软雅黑')
```

## Output Structure Template (Policy/Research Reports)

```
标题: 《报告名》中文摘要
副标题: 来源 + 日期

一、报告基本信息 (标题/作者/日期/页数/定位)
二、核心主题与背景 (回应的核心问题)
三、N大战略目标/核心论点
四、各章节内容详细摘要 (每章含核心建议/数据)
五、附件/补充
六、核心金句 (5-8条原文引用)
七、总结 (诊断+药方+愿景 + 参考价值)
```

## Document Styling Patterns

```python
# Bold run within paragraph
run = p.add_run('重点：'); run.bold = True
p.add_run('正文内容')

# Colored warning text
run.font.color.rgb = RGBColor(180, 0, 0)

# Tables with headers
table = doc.add_table(rows=N, cols=3, style='Light Shading Accent 1')
for i, h in enumerate(headers):
    cell = table.rows[0].cells[i]; cell.text = h
    for p in cell.paragraphs:
        for r in p.runs: r.bold = True

# Bullet lists
doc.add_paragraph('item text', style='List Bullet')

# Centered title
title.alignment = WD_ALIGN_PARAGRAPH.CENTER
```

## Cleanup After Generation

Always remove temporary scripts and intermediate files after successful generation:
```bash
rm -f "C:\Users\china\Desktop\temp_script.py" "C:\Users\china\Desktop\temp_text.txt"
```
