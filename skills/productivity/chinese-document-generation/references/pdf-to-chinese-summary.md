# PDF长文 → 中文结构化摘要 Word文档

## When to use
User provides a long PDF (50+ pages, typically policy reports, white papers, government documents) and wants a structured Chinese summary as a Word document.

## Workflow

### 1. Extract text via terminal script (NOT execute_code)
```bash
python -c "
import PyPDF2
doc = PyPDF2.PdfReader(r'<path>')
text = '\n'.join(p.extract_text() or '' for p in doc.pages)
open(r'<temp_output.txt>', 'w', encoding='utf-8').write(text)
print(f'{len(doc.pages)} pages, {len(text)} chars')
"
```
Ensure PyPDF2 is installed: `pip install PyPDF2`

### 2. Read extracted text to understand structure
Use `read_file` on the temp .txt. Focus on:
- Table of contents (usually first 1-3 pages)
- Chapter headings and sub-headings
- Key data points, quotes, recommendations

### 3. Generate Word summary with python-docx
Write a .py script that creates structured Word document:
- Title (报告标题 + 中文摘要)
- Sections: 基本信息, 核心主题, 各章内容摘要, 核心金句, 总结
- Use `doc.add_heading()`, `doc.add_paragraph()`, `doc.add_paragraph(style='List Bullet')`
- Set Chinese font: `style.element.rPr.rFonts.set(qn('w:eastAsia'), '微软雅黑')`

### 4. Run script via terminal, clean up
```bash
python "<script_path>"
# Verify with:
python -c "from docx import Document; doc=Document(r'<output>'); print(f'{len(doc.paragraphs)} paragraphs')"
# Remove temp files
rm -f "<script_path>" "<temp_output>"
```

## Pitfalls

### execute_code sandbox Python ≠ terminal Python (Windows)
- `execute_code` runs in uv-managed Python (cpython-3.11 at `C:\Users\china\AppData\Roaming\uv\python\cpython-3.11-windows-x86_64`)
- Terminal `python` runs miniconda Python (`C:\Users\china\miniconda3`)
- `pip install X` in terminal does NOT make X available in `execute_code`
- **Fix**: Always write .py scripts to temp/desktop files and run via `python script.py` in terminal
- **Never** try `from docx import Document` inside `execute_code` unless you installed it there too

### Large PDF text extraction
- PyPDF2 works for text-based PDFs (most reports)
- For scanned PDFs, fall back to pymupdf+Tesseract hybrid (see ocr-and-documents skill)
- Save extracted text to temp .txt first, then use `read_file` with offset/limit to paginate
- 300K+ char documents: read in chunks of 500 lines

### Word document generation
- `python-docx` for .docx (not .doc)
- Chinese font requires explicit eastAsia font setting per style
- Tables: `doc.add_table(rows, cols, style='Light Shading Accent 1')`
- Bold runs: `run = p.add_run('text'); run.bold = True`
- Colored text: `run.font.color.rgb = RGBColor(180, 0, 0)`

## Output structure template
```
标题: 《报告名》中文摘要
副标题: 来源 + 日期

一、报告基本信息 (标题/作者/日期/页数/定位)
二、核心主题与背景 (回应的核心问题)
三、N大战略目标/核心论点
四、各章节内容详细摘要 (每章含核心建议/数据)
五、附件/补充
六、核心金句 (5-8条原文引用)
七、总结 (诊断+药方+愿景 + 对华参考价值)
```
