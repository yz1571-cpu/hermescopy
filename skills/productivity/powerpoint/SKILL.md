---
name: powerpoint
description: "Create, read, edit .pptx decks, slides, notes, templates."
license: Proprietary. LICENSE.txt has complete terms
platforms: [linux, macos, windows]
---

# Powerpoint Skill

## When to use

Use this skill any time a .pptx file is involved in any way — as input, output, or both. This includes: creating slide decks, pitch decks, or presentations; reading, parsing, or extracting text from any .pptx file (even if the extracted content will be used elsewhere, like in an email or summary); editing, modifying, or updating existing presentations; combining or splitting slide files; working with templates, layouts, speaker notes, or comments. Trigger whenever the user mentions "deck," "slides," "presentation," or references a .pptx filename, regardless of what they plan to do with the content afterward. If a .pptx file needs to be opened, created, or touched, use this skill.

## Quick Reference

| Task | Guide |
|------|-------|
| Read/analyze content | `python -m markitdown presentation.pptx` |
| Edit or create from template | Read [editing.md](editing.md) |
| Create from scratch | Read [pptxgenjs.md](pptxgenjs.md) |

---

## Reading Content

```bash
# Text extraction from .pptx
python -m markitdown presentation.pptx

# Visual overview
python scripts/thumbnail.py presentation.pptx

# Raw XML
python scripts/office/unpack.py presentation.pptx unpacked/

# OCR fallback when vision_analyze fails on local images
# Use when source material is screenshots/images and vision tools error out
tesseract "path/to/image.png" stdout --tessdata-dir C:/Users/china/tessdata -l chi_sim+eng 2>/dev/null
```

---

## Editing Workflow

**Read [editing.md](editing.md) for full details.**

1. Analyze template with `thumbnail.py`
2. Unpack → manipulate slides → edit content → clean → pack

---

## Creating from Scratch

**Read [pptxgenjs.md](pptxgenjs.md) for full details.**

Use when no template or reference presentation is available.

### Tool Selection: PptxGenJS vs python-pptx

| Situation | Use |
|-----------|-----|
| English-only content, charts, icons | PptxGenJS (Node.js) |
| Heavy Chinese/CJK text (especially with quotation marks ""'') | **python-pptx** |
| Quick iteration, simpler API | python-pptx |

⚠️ **CJK pitfall with PptxGenJS**: Chinese quotation marks (`""` `''`) look like JavaScript string delimiters and cause `SyntaxError: Unexpected identifier` at parse time. Even `\u201C`/`\u201D` escapes are fragile. **For presentations with significant Chinese content, use python-pptx instead** — it handles all CJK text natively via Python strings with no escaping issues.

python-pptx is already installed (`pip install python-pptx`). Key API:
```python
from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN
from pptx.enum.shapes import MSO_SHAPE

prs = Presentation()
prs.slide_width = Inches(13.333)  # LAYOUT_WIDE
prs.slide_height = Inches(7.5)
slide = prs.slides.add_slide(prs.slide_layouts[6])  # blank
slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, Inches(x), Inches(y), Inches(w), Inches(h))
slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
slide.shapes.add_picture(path, Inches(x), Inches(y), width=Inches(w))
```

---

## Design Ideas

**Don't create boring slides.** Plain bullets on a white background won't impress anyone. Consider ideas from this list for each slide.

### Before Starting

- **Pick a bold, content-informed color palette**: The palette should feel designed for THIS topic. If swapping your colors into a completely different presentation would still "work," you haven't made specific enough choices.
- **Dominance over equality**: One color should dominate (60-70% visual weight), with 1-2 supporting tones and one sharp accent. Never give all colors equal weight.
- **Dark/light contrast**: Dark backgrounds for title + conclusion slides, light for content ("sandwich" structure). Or commit to dark throughout for a premium feel.
- **Commit to a visual motif**: Pick ONE distinctive element and repeat it — rounded image frames, icons in colored circles, thick single-side borders. Carry it across every slide.

### Color Palettes

Choose colors that match your topic — don't default to generic blue. Use these palettes as inspiration:

| Theme | Primary | Secondary | Accent |
|-------|---------|-----------|--------|
| **Midnight Executive** | `1E2761` (navy) | `CADCFC` (ice blue) | `FFFFFF` (white) |
| **Forest & Moss** | `2C5F2D` (forest) | `97BC62` (moss) | `F5F5F5` (cream) |
| **Coral Energy** | `F96167` (coral) | `F9E795` (gold) | `2F3C7E` (navy) |
| **Warm Terracotta** | `B85042` (terracotta) | `E7E8D1` (sand) | `A7BEAE` (sage) |
| **Ocean Gradient** | `065A82` (deep blue) | `1C7293` (teal) | `21295C` (midnight) |
| **Charcoal Minimal** | `36454F` (charcoal) | `F2F2F2` (off-white) | `212121` (black) |
| **Teal Trust** | `028090` (teal) | `00A896` (seafoam) | `02C39A` (mint) |
| **Berry & Cream** | `6D2E46` (berry) | `A26769` (dusty rose) | `ECE2D0` (cream) |
| **Sage Calm** | `84B59F` (sage) | `69A297` (eucalyptus) | `50808E` (slate) |
| **Cherry Bold** | `990011` (cherry) | `FCF6F5` (off-white) | `2F3C7E` (navy) |

### For Each Slide

**Every slide needs a visual element** — image, chart, icon, or shape. Text-only slides are forgettable.

**Layout options:**
- Two-column (text left, illustration on right)
- Icon + text rows (icon in colored circle, bold header, description below)
- 2x2 or 2x3 grid (image on one side, grid of content blocks on other)
- Half-bleed image (full left or right side) with content overlay

**Data display:**
- Large stat callouts (big numbers 60-72pt with small labels below)
- Comparison columns (before/after, pros/cons, side-by-side options)
- Timeline or process flow (numbered steps, arrows)

**Visual polish:**
- Icons in small colored circles next to section headers
- Italic accent text for key stats or taglines

### Typography

**Choose an interesting font pairing** — don't default to Arial. Pick a header font with personality and pair it with a clean body font.

| Header Font | Body Font |
|-------------|-----------|
| Georgia | Calibri |
| Arial Black | Arial |
| Calibri | Calibri Light |
| Cambria | Calibri |
| Trebuchet MS | Calibri |
| Impact | Arial |
| Palatino | Garamond |
| Consolas | Calibri |

| Element | Size |
|---------|------|
| Slide title | 36-44pt bold |
| Section header | 20-24pt bold |
| Body text | 14-16pt |
| Captions | 10-12pt muted |

### Spacing

- 0.5" minimum margins
- 0.3-0.5" between content blocks
- Leave breathing room—don't fill every inch

### Avoid (Common Mistakes)

- **Don't repeat the same layout** — vary columns, cards, and callouts across slides
- **Don't center body text** — left-align paragraphs and lists; center only titles
- **Don't skimp on size contrast** — titles need 36pt+ to stand out from 14-16pt body
- **Don't default to blue** — pick colors that reflect the specific topic
- **Don't mix spacing randomly** — choose 0.3" or 0.5" gaps and use consistently
- **Don't style one slide and leave the rest plain** — commit fully or keep it simple throughout
- **Don't create text-only slides** — add images, icons, charts, or visual elements; avoid plain title + bullets
- **Don't forget text box padding** — when aligning lines or shapes with text edges, set `margin: 0` on the text box or offset the shape to account for padding
- **Don't use low-contrast elements** — icons AND text need strong contrast against the background; avoid light text on light backgrounds or dark text on dark backgrounds
- **NEVER use accent lines under titles** — these are a hallmark of AI-generated slides; use whitespace or background color instead

---

## QA (Required)

**Assume there are problems. Your job is to find them.**

Your first render is almost never correct. Approach QA as a bug hunt, not a confirmation step. If you found zero issues on first inspection, you weren't looking hard enough.

### Content QA

```bash
python -m markitdown output.pptx
```

Check for missing content, typos, wrong order.

**When using templates, check for leftover placeholder text:**

```bash
python -m markitdown output.pptx | grep -iE "xxxx|lorem|ipsum|this.*(page|slide).*layout"
```

If grep returns results, fix them before declaring success.

### Visual QA

**⚠️ USE SUBAGENTS** — even for 2-3 slides. You've been staring at the code and will see what you expect, not what's there. Subagents have fresh eyes.

Convert slides to images (see [Converting to Images](#converting-to-images)), then use this prompt:

```
Visually inspect these slides. Assume there are issues — find them.

Look for:
- Overlapping elements (text through shapes, lines through words, stacked elements)
- Text overflow or cut off at edges/box boundaries
- Decorative lines positioned for single-line text but title wrapped to two lines
- Source citations or footers colliding with content above
- Elements too close (< 0.3" gaps) or cards/sections nearly touching
- Uneven gaps (large empty area in one place, cramped in another)
- Insufficient margin from slide edges (< 0.5")
- Columns or similar elements not aligned consistently
- Low-contrast text (e.g., light gray text on cream-colored background)
- Low-contrast icons (e.g., dark icons on dark backgrounds without a contrasting circle)
- Text boxes too narrow causing excessive wrapping
- Leftover placeholder content

For each slide, list issues or areas of concern, even if minor.

Read and analyze these images:
1. /path/to/slide-01.jpg (Expected: [brief description])
2. /path/to/slide-02.jpg (Expected: [brief description])

Report ALL issues found, including minor ones.
```

### Verification Loop

1. Generate slides → Convert to images → Inspect
2. **List issues found** (if none found, look again more critically)
3. Fix issues
4. **Re-verify affected slides** — one fix often creates another problem
5. Repeat until a full pass reveals no new issues

**Do not declare success until you've completed at least one fix-and-verify cycle.**

---

## Converting to Images

Convert presentations to individual slide images for visual inspection:

```bash
python scripts/office/soffice.py --headless --convert-to pdf output.pptx
pdftoppm -jpeg -r 150 output.pdf slide
```

This creates `slide-01.jpg`, `slide-02.jpg`, etc.

To re-render specific slides after fixes:

```bash
pdftoppm -jpeg -r 150 -f N -l N output.pdf slide-fixed
```

---

## Pitfalls

### WeChat Article Scraping
`mp.weixin.qq.com` articles return captcha/verification pages when accessed via `curl` or `requests`. The HTML contains a validation challenge, not the article content. Use browser tools (`browser_navigate`) to fetch WeChat article text, or have the user paste the content directly.

### File Locking on Windows
If the output `.pptx` is open in PowerPoint, `prs.save()` fails with `PermissionError`. Workaround: save to a different filename (e.g., append `_v2` or `_full`) rather than trying to close the file programmatically.

### execute_code vs terminal()
`execute_code` sandbox runs a separate Python with no pip modules — `python-pptx` is NOT available there. Always write the script to a file with `write_file` and run it via `terminal()` (which uses miniconda's Python with all packages).

### Variable-Length Text Tuples
When building slide data with text items like `(text, size, color, bold)` and some need alignment `(text, size, color, bold, align)`, the text box builder must handle both. Use `len(item)` check:
```python
for item in lines:
    if len(item) == 5:
        text, size, color, bold, align = item
    else:
        text, size, color, bold = item
        align = PP_ALIGN.LEFT
```

### Content Completeness
When user says "全部内容" or "全文都要", they mean literally ALL text — no summarization, no "key points only", no editorial selection. If the source has redundant sections (a policy document AND its interpretation summary), include both verbatim. Ask for clarification only when the volume would make the PPT impractical (50+ slides).

### Blank / Annotation Slides
When user requests blank pages at the end (e.g. "留两页空白给我粘贴矩阵用", "留几页blank"), ALWAYS include them. These are not filler — they are functional workspace for the user to paste content into later. Add them as the last slides before any closing/thank-you slide, or as the absolute last slides. Use a subtle placeholder label like "(空白页)" so the user knows where to paste. Never silently drop them.

### Slide Deletion & Reordering (python-pptx)

python-pptx has no high-level API for deleting or reordering slides. Use XML manipulation:

```python
# Get the slide ID list
sldIdLst = prs._element.sldIdLst  # NOT prs.presentation.sldIdLst (AttributeError)
sldIds = list(sldIdLst)

# Reorder: clear and re-append in desired order
new_order = [sldIds[0], sldIds[2], sldIds[1]]  # example: swap slides 2 and 3
for s in list(sldIdLst):
    sldIdLst.remove(s)
for s in new_order:
    sldIdLst.append(s)

# Delete a slide: just omit it from new_order
# Slides not in sldIdLst are still in the package but won't display
```

**Pitfall**: `prs.presentation.sldIdLst` raises `AttributeError` — the correct path is `prs._element.sldIdLst`.

### Gradient Backgrounds (python-pptx)
python-pptx has no native gradient API. Use XML manipulation to set gradient fills on slide backgrounds:
```python
from pptx.oxml import parse_xml

def set_gradient_background(slide, color1_hex, color2_hex):
    bg = parse_xml(
        f'<p:bg xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main" '
        f'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main">'
        f'<p:bgPr>'
        f'<a:gradFill>'
        f'<a:gsLst>'
        f'<a:gs pos="0"><a:srgbClr val="{color1_hex}"/></a:gs>'
        f'<a:gs pos="100000"><a:srgbClr val="{color2_hex}"/></a:gs>'
        f'</a:gsLst>'
        f'<a:lin ang="5400000" scaled="0"/>'
        f'</a:gradFill>'
        f'<a:effectLst/>'
        f'</p:bgPr>'
        f'</p:bg>'
    )
    slide._element.insert(0, bg)
```
Common gradient combos: purple→light-blue (`9B59B6`→`85C1E9`), navy→sky (`1E2761`→`5DADE2`), dark teal→mint (`065A82`→`02C39A`). Use `BLUE_TEXT = RGBColor(41, 128, 185)` for accent text on gradient backgrounds.

### Default Save Location
On Windows, save to `~/Desktop/` unless user specifies otherwise. Users expect to find the file on their Desktop, not buried in the home folder.

---

## Dependencies

- `pip install "markitdown[pptx]"` - text extraction
- `pip install Pillow` - thumbnail grids
- `npm install -g pptxgenjs` - creating from scratch
- LibreOffice (`soffice`) - PDF conversion (auto-configured for sandboxed environments via `scripts/office/soffice.py`)
- Poppler (`pdftoppm`) - PDF to images
