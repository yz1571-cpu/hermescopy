# pymupdf + Tesseract Hybrid Pipeline for Scanned PDFs

Lightweight alternative to marker-pdf (~25MB vs ~5GB). Uses pymupdf to render pages as images, then Tesseract OCR to extract text.

## Prerequisites

- `pip install pymupdf` (~25MB)
- Tesseract OCR installed (Windows: `C:\Program Files\Tesseract-OCR\tesseract.exe`)
- Chinese language data: `chi_sim.traineddata` in tessdata dir
- Per-user memory: Tesseract path and tessdata-dir location

## execute_code Recipe (copy-paste, adjust paths)

```python
import subprocess, os

pdf_path = r"C:\Users\china\Downloads\document.pdf"
out_dir = r"C:\Users\china\Desktop\pdf_pages"
tesseract = r"C:\Program Files\Tesseract-OCR\tesseract.exe"
tessdata = r"C:/Users/china/tessdata"  # forward slashes for tesseract
os.makedirs(out_dir, exist_ok=True)

import pymupdf
doc = pymupdf.open(pdf_path)

# Step 1: Extract pages as images (200 DPI is good balance)
for i in range(doc.page_count):
    pix = doc[i].get_pixmap(dpi=200)
    pix.save(os.path.join(out_dir, f"page_{i+1:02d}.png"))

# Step 2: OCR all pages
pages = sorted([f for f in os.listdir(out_dir) if f.endswith('.png')])
all_text = []

for fname in pages:
    img_path = os.path.join(out_dir, fname)
    cmd = [tesseract, img_path, "stdout", "--tessdata-dir", tessdata, "-l", "chi_sim+eng"]
    result = subprocess.run(cmd, capture_output=True, text=True, timeout=60)
    text = result.stdout.strip()
    if text:
        all_text.append(f"=== {fname} ===\n{text}")

# Step 3: Write combined output
output_path = r"C:\Users\china\Desktop\document_ocr.txt"
with open(output_path, 'w', encoding='utf-8') as f:
    f.write('\n\n'.join(all_text))

print(f"Done. {len(all_text)} pages, {sum(len(t) for t in all_text)} chars -> {output_path}")
```

## Performance

- 42 pages @ 200 DPI: ~60s total, ~17K chars output
- Page image sizes: 200KB–1.2MB each, ~19MB total for 42 pages
- Acceptable OCR noise; sufficient for requirements extraction and structure analysis

## When to Use

See parent SKILL.md § "Detecting a scanned PDF" for the diagnostic snippet. Trigger this pipeline when `page.get_text()` returns only a repeated watermark (e.g. "金仓数据库" on every line, every page) and the pages each have one large embedded image (1280×720 or similar). The real content is in those images — pymupdf text extraction only gets the watermark.

## Pitfalls

- Tesseract `--tessdata-dir` uses forward slashes on Windows (`C:/Users/...`)
- Must copy `eng.traineddata` alongside `chi_sim.traineddata` in the custom tessdata dir
- `tesseract img stdout` writes to stdout; `capture_output=True` in subprocess captures it
- For very large PDFs (100+ pages), consider processing in batches to stay under execute_code timeout
- OCR quality degrades with low DPI; 200 is minimum for Chinese text, 300 is better but slower
