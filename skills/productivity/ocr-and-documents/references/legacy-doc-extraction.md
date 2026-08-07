# Legacy .doc (OLE) File Extraction

Old Microsoft Word `.doc` files (OLE compound document format) cannot be read by `python-docx` (which only handles `.docx`/OpenXML).

## Python extraction (UTF-16LE raw decode)

For Chinese `.doc` files, the text is often stored in UTF-16LE encoding inside the OLE stream. A reliable fallback:

```python
import re

def extract_doc_text(path):
    with open(path, 'rb') as f:
        data = f.read()
    text = data.decode('utf-16-le', errors='ignore')
    # Extract Chinese + alphanumeric + punctuation runs
    chunks = re.findall(
        r'[\u4e00-\u9fff\u3000-\u303f\uff00-\uffef0-9a-zA-Z，。；：""''！？、（）()\n\r]+',
        text
    )
    return [c for c in chunks if len(c) > 20]

# Usage:
for chunk in extract_doc_text('document.doc'):
    print(chunk)
```

## Alternative: olefile for structured extraction

```bash
pip install olefile
```

```python
import olefile
ole = olefile.OleFileIO('document.doc')
# Check available streams
print(ole.listdir())
# WordDocument stream exists if it's a real .doc
if ole.exists('WordDocument'):
    # Read the WordDocument stream
    data = ole.openstream('WordDocument').read()
ole.close()
```

## When both fail

- `.doc` files with heavy formatting, embedded objects, or encrypted content may need actual Word/WordPad
- Flag as `[旧格式.doc，需Word打开]` and move on
- On Windows, `antiword` is not reliably available; the raw decode method above works for ~80% of Chinese .doc files
