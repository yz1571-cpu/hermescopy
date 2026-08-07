---
name: audio-meeting-minutes
description: "Transcribe audio recordings and generate structured meeting minutes/summaries in xlsx format. Handles bilingual (Chinese/English) transcripts, expert feedback extraction, and multi-source accuracy prioritization."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [audio, transcription, meeting-minutes, xlsx, openpyxl, Whisper, bilingual]
    related_skills: [excel-budgets, ocr-and-documents]
---

# Audio Transcription & Meeting Minutes

## When to use
- User has audio/video recordings of meetings, workshops, or expert sessions
- Need to extract structured feedback/opinions from transcripts
- Need to generate xlsx summaries matching a specific template format
- Bilingual (Chinese/English) meeting transcripts with interpreters

## Accuracy Priority (CRITICAL)

When user provides multiple sources (audio, transcript, AI summary):
> **Audio > Real-time Transcript > AI Summary**

- AI summaries (e.g., 元宝AI, Otter.ai) are reference only — they often misidentify speakers, miss nuances, or hallucinate details
- Always cross-reference transcript text against the original audio when possible
- Speaker identification in transcripts is often unreliable (labeled as 发言人1, 听众, 讨论参与者 etc.) — infer roles from context

## Workflow

### 1. Inventory Sources
```
find <path> -name "*.m4a" -o -name "*.mp3" -o -name "*.wav" -o -name "*.docx"
```
Map each recording to its project/session/expert. Common patterns:
- 实时转写.docx = real-time transcript (most reliable text source)
- AI总结.docx = AI-generated summary (use as reference only)
- .m4a/.mp3 = original audio (highest authority)

### 2. Read & Analyze Transcripts
For .docx transcripts:
```python
from docx import Document
doc = Document(path)
text = '\n'.join([p.text for p in doc.paragraphs if p.text.strip()])
```

For bilingual transcripts, expect alternating Chinese/English lines per speaker turn.

### 3. Extract Expert Feedback
Key patterns to identify in transcripts:
- **Speaker roles**: 评委, 专家, 听众, 主持人, 发言人N, 翻译员
- **Feedback signals**: "建议", "可以推荐", "需要联系", "后续", "合作", "对接"
- **Action items**: usually at end of conversation or after Q&A
- **Room/session context**: workshops often have multiple rooms with different expert panels

### 4. Generate xlsx Output
```python
import openpyxl
from openpyxl.styles import Font, Alignment, Border, Side, PatternFill

wb = openpyxl.Workbook()
ws = wb.active
# Headers with styling
# Data rows with wrap_text alignment
# Column widths tuned for readability
```

**IMPORTANT**: Write script to file, run via `terminal()`. Do NOT use `execute_code` for scripts needing openpyxl — the sandbox can't access pip-installed packages.

### 5. Locate WeChat Files
WeChat file transfers are in `msg/file/YYYY-MM/`, but templates/attachments from message chains are nested in `msg/attach/<hash>/YYYY-MM/Rec/<hash>/F/<n>/`. Voice messages are encrypted and inaccessible. See `references/wechat-paths.md` for full path patterns.

### 6. Audio Transcription (when needed)
If no transcript exists, use Whisper:
```bash
pip install openai-whisper
whisper recording.m4a --model medium --language zh --output_format txt
```
- `medium` model balances speed and Chinese accuracy
- For bilingual: use `--language auto` but expect lower accuracy
- Large files (>30min): use `--model small` first, upgrade if quality is poor

## Pitfalls

- **execute_code sandbox can't import openpyxl/python-docx**: Always write scripts to .py files and run via `terminal()`
- **Speaker identification is unreliable**: Transcripts often use generic labels (发言人1, 讨论参与者2). Infer actual roles from content and context
- **AI summaries hallucinate details**: 元宝AI and similar tools invent expert names, merge different conversations, miss critical nuances. Never use as sole source
- **Bilingual transcript noise**: Interpreter translations are imperfect — prefer the original language text when available, cross-reference both
- **WeChat voice messages**: Stored as encrypted .dat files in `xwechat_files/.../msg/attach/`, not accessible without decryption. File transfers (.m4a) in `msg/file/YYYY-MM/` are accessible
- **Chinese f-strings in terminal python -c**: Complex Chinese text in inline `python -c "..."` commands causes encoding issues. Always write to .py file instead
- **python-docx cell text truncation**: `cell.paragraphs[0].text = long_string` silently truncates at ~265 chars for multi-line content with `\n`. Even `first_para.add_run().text = long_string` can truncate. Fix: manipulate XML directly with `xml:space='preserve'` (see `scripts/set_cell_text.py`)
- **python-docx PermissionError**: If user has the docx open in Word, `doc.save(path)` throws `PermissionError`. Save to a different filename (append `_v2`) or ask user to close first
- **Feedback too shallow**: User complained "太简单了，一些点没点到". Extract ALL relevant details from transcripts — technical specs, specific numbers, names of contacts, action items with specific people, regulatory paths with timelines. Numbered lists of 6-9 points per project, not 3-5 generic ones
- **Modify existing files, don't create new ones**: When user provides a base file (e.g., 加速营专家点评汇总_张洋溢.docx), open it, modify the relevant cells, and save. Don't create a brand new document from scratch — the user's formatting, column widths, and style should be preserved
- **Appending rows to existing docx tables**: Use `deepcopy(last_row._tr)` then `table._tbl.append(new_row)` to add rows that inherit the last row's formatting. Then clear cells and set new content via XML manipulation

### "照猫画虎" = EXACT template replication (CRITICAL)
When user says "照猫画虎", they mean pixel-perfect replication of the template's:
- Fill colors (e.g., yellow `FFFF00` for title/headers)
- Merged cell ranges (e.g., each expert name spans 3 columns)
- Column widths (read from template with `ws.column_dimensions[col].width`)
- Row heights (read from template with `ws.row_dimensions[r].height`)
- Font styles (bold, color, name)
- Border styles

**Do NOT invent your own layout.** Read the template file first with openpyxl, extract its exact styles, then replicate.

### Don't waste time on Whisper when docx transcripts already exist
If user already has 实时转写.docx files, use them directly. CPU Whisper small model takes 20+ minutes per 30min audio file. User is pragmatic — if the existing transcripts are "good enough", skip the transcription step entirely. User said: "如果和元宝结果高度相似就别继续了" — meaning don't burn hours on marginal accuracy gains.

### Don't search endlessly for missing files
If you can't find a file/folder after 2-3 attempts, ask the user for the exact path immediately. Don't waste turns searching every drive.

### faster-whisper setup (China network)
```python
os.environ["SSL_CERT_FILE"] = r"C:\Users\china\miniconda3\Library\ssl\cacert.pem"
os.environ["HF_ENDPOINT"] = "https://hf-mirror.com"
os.environ["HF_HUB_DISABLE_XET"] = "1"  # bypass xet storage 401 errors
from faster_whisper import WhisperModel
model = WhisperModel("small", device="cpu", compute_type="int8")
```
CPU transcription is ~3-5x real-time. For 7 files totaling ~150MB, expect several hours.

## Template: Expert Feedback Summary xlsx

```
Column A: 序号 (sequential number)
Column B: 项目名称 (project name with English name in parens)
Column C: 对应录音 (recording filename)
Column D: 所在Room/环节 (workshop room/session)
Column E: 专家/点评人 (expert name and affiliation)
Column F: 专家点评/对接意见要点 (numbered list of key feedback points)
```

Row height: auto-scale based on feedback length (~120-200px).
Column F width: ~80 chars for readability.
