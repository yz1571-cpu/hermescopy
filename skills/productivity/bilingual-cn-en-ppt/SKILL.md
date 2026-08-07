---
name: bilingual-cn-en-ppt
description: "Bilingual Chinese-English PowerPoint creation patterns and pitfalls."
tags: [pptx, bilingual, chinese, english, presentation]
---

# Bilingual CN-EN Presentations

## When to Use
User requests bilingual (中英文) presentations or mentions both languages should appear on slides.

## Layout Patterns

### Title Slides
- Chinese title: 32-36pt bold (primary, Microsoft YaHei)
- English subtitle: 14-18pt (secondary, Calibri, muted color)
- Accent line between

### Content Slides — Three Approaches

**Stacked Paragraphs** (intros/summaries):
```
[Chinese paragraph — TEXT_LIGHT, 11-12pt]
[English paragraph — TEXT_MUTED, 10-11pt, Calibri]
```

**Bilingual Cards** (features/advantages):
```python
add_textbox(slide, x, y, w, 0.3, "中文标题", size=12, color=HIGHLIGHT, bold=True)
add_textbox(slide, x, y+0.25, w, 0.25, "English Title", size=9, color=TEXT_MUTED, font="Calibri")
# Then paired bullets:
# • 中文要点
#   English (indented, smaller)
```

**Inline Bilingual Bullets** (lists):
```
• 中文要点
  English translation (indented 0.1", smaller, Calibri, TEXT_MUTED)
```

## Typography
| Element | Chinese | English |
|---------|---------|---------|
| Font | Microsoft YaHei | Calibri |
| Title | 24-36pt | 14-18pt |
| Body | 11-12pt | 10-11pt |
| Color | TEXT_LIGHT | TEXT_MUTED |

## File Naming
Default: `中文标题-English Title.pptx` (no attribution).

Add 落款 (`-落款人` suffix) only when:
- Academic submissions or competition entries
- User explicitly requests attribution
- Context clearly indicates formal submission (e.g., "课程作业", "比赛提交")

When in doubt, omit attribution. User can rename if needed.

## CJK Quotes Pitfall (Critical)
Chinese curly quotes `""` `''` inside **Python double-quoted string literals** cause SyntaxError — Python sees them as string terminators.

**Fix**: Wrap strings containing these in single quotes, or use Unicode escapes:
```python
# ❌ SyntaxError
("创始团队是全球首个"因果稳定学习理论"体系构建", 12, TEXT_LIGHT, False)

# ✅ Works
('创始团队是全球首个\u201c因果稳定学习理论\u201d体系构建', 12, TEXT_LIGHT, False)
```

Characters that cause this: `\u201c` `"` `\u201d` `"` `\u2018` `'` `\u2019` `'`

## python-pptx Helper Pattern
```python
def add_rich_textbox(slide, x, y, w, h, lines, font="Microsoft YaHei"):
    """lines: list of (text, size, color, bold[, align, font_override])"""
    tf = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf.text_frame.word_wrap = True
    for i, item in enumerate(lines):
        text, size, color, bold = item[:4]
        align = item[4] if len(item) > 4 else PP_ALIGN.LEFT
        fnt = item[5] if len(item) > 5 else font
        p = tf.text_frame.paragraphs[0] if i == 0 else tf.text_frame.add_paragraph()
        p.text = text
        p.font.size = Pt(size)
        p.font.color.rgb = color
        p.font.bold = bold
        p.font.name = fnt
        p.alignment = align
        p.space_after = Pt(2)
    return tf
```

## add_rect Type Safety
`add_rect` must handle both str hex codes and RGBColor objects:
```python
def add_rect(slide, x, y, w, h, color):
    shape = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, Inches(x), Inches(y), Inches(w), Inches(h))
    shape.fill.solid()
    shape.fill.fore_color.rgb = color if isinstance(color, RGBColor) else RGBColor.from_string(color)
    shape.line.fill.background()
    return shape
```
Without this check, passing an RGBColor where a hex string is expected (or vice versa) causes TypeError at runtime.
