#!/usr/bin/env python3
"""
Helper function for setting cell text in python-docx without truncation.

PROBLEM:
  cell.paragraphs[0].text = "long\nmultiline\nstring"
  Silently truncates at ~265 chars when the string contains newlines.

SOLUTION:
  Manipulate the XML directly to avoid truncation.

USAGE:
  from set_cell_text import set_cell_text
  set_cell_text(cell, "line 1\nline 2\nline 3")
"""

from docx.oxml.ns import qn
from docx.oxml import OxmlElement


def set_cell_text(cell, text):
    """
    Set cell text without truncation, preserving newlines and formatting.
    
    Args:
        cell: docx table cell object
        text: string content (can contain \n for line breaks)
    """
    # Clear existing paragraphs (keep only first)
    while len(cell.paragraphs) > 1:
        p = cell.paragraphs[-1]._element
        p.getparent().remove(p)
    
    # Clear existing runs in first paragraph
    first_para = cell.paragraphs[0]
    while first_para.runs:
        r = first_para.runs[-1]._element
        r.getparent().remove(r)
    
    # Add new run with the full text
    run = first_para.add_run()
    run.text = text


def set_cell_text_formatted(cell, text, font_name='Calibri', font_size=11):
    """Set cell text with specific formatting, avoiding truncation."""
    set_cell_text(cell, text)
    
    run = cell.paragraphs[0].runs[0]
    run.font.name = font_name
    run.font.size = font_size
    
    # For CJK fonts, need to set East Asia font separately
    rPr = run._element.get_or_add_rPr()
    rFonts = OxmlElement('w:rFonts')
    rFonts.set(qn('w:eastAsia'), font_name)
    rPr.append(rFonts)


if __name__ == "__main__":
    from docx import Document
    
    doc = Document()
    table = doc.add_table(rows=2, cols=2)
    
    long_text = "\n".join([f"Point {i}: Detailed explanation." for i in range(1, 10)])
    set_cell_text(table.rows[0].cells[0], long_text)
    
    result = table.rows[0].cells[0].text
    print(f"Original: {len(long_text)} chars")
    print(f"Result: {len(result)} chars")
    print(f"No truncation: {len(result) == len(long_text)}")
