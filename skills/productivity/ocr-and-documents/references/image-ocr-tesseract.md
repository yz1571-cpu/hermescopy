# Image OCR with Tesseract (Windows + Chinese)

Use when the user shares screenshots, phone photos, or slide images (.jpg/.png) and asks you to read text from them. The `read_file` tool rejects binary images — use this workflow instead.

## Quick Start (after tesseract is installed)

```python
import subprocess, os

tesseract = r"C:\Program Files\Tesseract-OCR\tesseract.exe"
tessdata = os.environ["TEMP"]  # or any writable dir with .traineddata files

result = subprocess.run(
    [tesseract, image_path, "stdout", "-l", "chi_sim+eng"],
    capture_output=True, text=True,
    env={**os.environ, "TESSDATA_PREFIX": tessdata},
    timeout=60
)
print(result.stdout)
```

For multiple images, use `execute_code` with a loop.

## Installing Tesseract on Windows

### Step 1: Download installer

GitHub downloads are slow/unreliable. Use the Mannheim mirror:

```
curl -L -o "$TEMP/tesseract.exe" \
  "https://digi.bib.uni-mannheim.de/tesseract/tesseract-ocr-w64-setup-5.3.3.20231005.exe"
```

If download times out, resume with `curl -C - -L -o ...` (the mirror supports range requests).

### Step 2: Silent install

Git Bash cannot execute Windows installers directly. Use `cmd.exe /c`:

```
cmd.exe /c "C:\Users\<user>\AppData\Local\Temp\tesseract.exe /SILENT /NORESTART"
```

Do NOT use `winget` — it times out on this host.

Verify: `ls "/c/Program Files/Tesseract-OCR/tesseract.exe"`

### Step 3: Chinese language data

Download `chi_sim.traineddata` (the `tessdata_fast` variant is smaller — 2.4MB vs 42MB):

```
curl -L -o "$TEMP/chi_sim.traineddata" \
  "https://github.com/tesseract-ocr/tessdata_fast/raw/main/chi_sim.traineddata"
```

**CRITICAL**: Do NOT try to copy into `C:\Program Files\Tesseract-OCR\tessdata\` — it requires admin elevation. Instead, keep the file in a writable location (e.g. `$TEMP`) and set `TESSDATA_PREFIX` at runtime.

Verify: 
```
TESSDATA_PREFIX="$TEMP" "/c/Program Files/Tesseract-OCR/tesseract.exe" --list-langs
# Should show: chi_sim
```

### Step 4: Python deps

```
uv pip install pillow pytesseract
```

(`pytesseract` needs the tesseract binary; `pillow` for image loading — though subprocess doesn't strictly need either.)

## Pitfalls

1. **Permission denied writing to Program Files** — use `--tessdata-dir` flag pointing to a writable directory instead of copying to `C:\Program Files\Tesseract-OCR\tessdata\`.
2. **`--tessdata-dir` overrides the entire tessdata path (CRITICAL)** — when you pass `--tessdata-dir C:/Users/china/tessdata`, Tesseract looks ONLY in that directory for ALL languages. If `eng.traineddata` doesn't exist there, `-l eng` or `-l chi_sim+eng` will fail with `"Failed loading language 'eng'"`. **SOLUTION**: Copy `eng.traineddata` from `C:\Program Files\Tesseract-OCR\tessdata\` into your custom tessdata dir alongside `chi_sim.traineddata`. Same applies to `osd.traineddata`. Alternatively, use `--tessdata-dir` only for chi_sim and let Tesseract fall back to its default location by not using the flag at all — but this requires chi_sim to be in a default location, which needs admin rights.
3. **TESSDATA_PREFIX env var is even worse** — it replaces the default search path entirely and persists across shell sessions. Prefer `--tessdata-dir` flag per-invocation. If you must use TESSDATA_PREFIX, unset it after: `unset TESSDATA_PREFIX`.
3. **winget timeout** — don't use winget; download the installer directly.
4. **GitHub raw downloads CAN work from China** — the direct `raw.githubusercontent.com/tesseract-ocr/tessdata/main/chi_sim.traineddata` (~42MB) downloaded successfully at ~6MB/s. The `tessdata_fast` variant (~2.4MB) is smaller but less accurate. If `tessdata_fast` download fails or the file is corrupt (tesseract rejects it with "Error opening data file"), fall back to the full `tessdata` main variant. Always verify: `ls -la` should show ~42MB for main, ~2.4MB for fast. A corrupted file (e.g. 46 bytes from a failed Gitee redirect) will cause "Error opening data file".
5. **Incomplete downloads corrupt traineddata** — if curl times out mid-download, the `.traineddata` file will be truncated and tesseract will reject it with `"Error opening data file"` even though the file exists. Check file size: `chi_sim.traineddata` from `tessdata_fast` is ~2.4MB, from `tessdata` main is ~42MB. Use `curl -C -` to resume or re-download.
6. **cmd.exe /c required for installers** — Git Bash can't run .exe directly (`Permission denied`); wrap with `cmd.exe /c`.
7. **No `vision_analyze` tool** — the agent may not have a vision tool in its toolset. Don't loop on `read_file` for images; go straight to OCR.
8. **OCR quality varies** — phone photos of slides with complex layouts yield noisy output. Set expectations: the text will need interpretation, not verbatim quoting. English OCR (`-l eng`) on Chinese slides often extracts enough keywords (KING BASE, KDDM, SQL Tuning, Hint) to identify topics even without chi_sim.

## Alternative: Python-only OCR

If tesseract install fails, try `cnocr` (pure Python, good for Chinese):

```bash
uv pip install cnocr
```

```python
from cnocr import CnOcr
ocr = CnOcr()
result = ocr.ocr(image_path)
```

cnocr is lighter than easyocr/paddleocr and doesn't need a separate binary.
