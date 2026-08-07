---
name: excel-budgets
description: "Generate professional cost estimation and budget tables in Excel (.xlsx) using openpyxl. Multi-sheet structure with regional pricing tiers, section subtotals, percentage-based fees, and formatted summaries."
license: Proprietary
platforms: [linux, macos, windows]
---

# Excel Budget Tables

## When to use
Use when the user asks for cost estimation, budget tables, financial projections, or project cost breakdowns in Excel format. This is for structured financial data with multiple categories, subtotals, and fee calculations — not simple spreadsheets.

## Key patterns

### Data structure
```python
SECTIONS = [
    {
        'title': '一、展品进出口 — 北美地区（10件）',
        'note': '来源：美国、加拿大  |  空运距离约11,000-12,000km',  # optional
        'items': [
            ('1.1', '提货及专业包装', 5.5, '10件×0.55万，精密仪器定制防震木箱', '含特殊防震+恒温'),
            # (seq, name, amount, basis, note)
        ],
    },
    # ... more sections
]
```

### Styling system
```python
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side

# Title row
TF = Font(name='微软雅黑', size=16, bold=True, color='1A3C6E')

# Section headers (category titles)
CF = Font(name='微软雅黑', size=11, bold=True, color='1A3C6E')
CFILL = PatternFill(start_color='D6E4F0', end_color='D6E4F0', fill_type='solid')

# Regular items
IF = Font(name='微软雅黑', size=10)

# Subtotals
SF2 = Font(name='微软雅黑', size=10, bold=True, color='C00000')
SFILL = PatternFill(start_color='FFF2CC', end_color='FFF2CC', fill_type='solid')

# Grand total
TOF = Font(name='微软雅黑', size=12, bold=True, color='FFFFFF')
TOFILL = PatternFill(start_color='C00000', end_color='C00000', fill_type='solid')

# Notes
NF = Font(name='微软雅黑', size=9, italic=True, color='666666')

# Border
BD = Border(left=Side(style='thin', color='CCCCCC'), right=Side(style='thin', color='CCCCCC'),
            top=Side(style='thin', color='CCCCCC'), bottom=Side(style='thin', color='CCCCCC'))
```

### Helper functions
```python
def sc(ws, r, c, v, font=IF, fill=None, align=None, fmt=None):
    """Set cell with styling"""
    cell = ws.cell(row=r, column=c, value=v)
    cell.font = font; cell.border = BD
    if fill: cell.fill = fill
    if align: cell.alignment = align
    if fmt: cell.number_format = fmt

def mr(ws, r, c1, c2, v, font, fill=None, align=None):
    """Merge row and set styling"""
    ws.merge_cells(start_row=r, start_column=c1, end_row=r, end_column=c2)
    cell = ws.cell(row=r, column=c1, value=v)
    cell.font = font; cell.border = BD
    if fill: cell.fill = fill
    if align: cell.alignment = align
    for c in range(c1+1, c2+1):
        ws.cell(row=r, column=c).border = BD
        if fill: ws.cell(row=r, column=c).fill = fill
```

### Percentage-based fees
Apply management fees to specific sections only, not all costs:
```python
# Calculate section totals first
imp_total = sec_subtotals[0] + sec_subtotals[1] + sec_subtotals[2]  # import/export sections
mgmt = round(imp_total * 0.3, 1)  # 30% on import/export only

direct = sum(sec_subtotals)  # all sections
grand = direct + mgmt
```

### Multi-sheet structure
- **Sheet 1: 年度预算明细** — Full itemized breakdown with all sections, subtotals, management fees
- **Sheet 2: 费用结构汇总** — High-level summary by category with percentages and visual bars
- **Sheet 3: 进出口费用明细** (optional) — Deep dive on complex sections like regional import/export

### Regional pricing tiers
When costs vary by geography (e.g., shipping from different continents):
```python
# 北美: 最远 (~12,000km), highest costs
# 欧洲: 中等 (~8,000-9,000km), medium costs  
# 亚洲: 最近 (~2,000km), lowest costs
```

Each region gets its own section with 10-15 line items covering: 提货包装, 内陆运输, 国际空运, 海运备选, 清关配送, 关税, 增值税保证金, 报关报检, 检验检疫, 认证协调, 运输保险, 保税仓储, 展后回运.

## Pitfalls

- **execute_code sandbox isolation**: The `execute_code` tool runs in an isolated sandbox that can't access pip-installed packages (openpyxl, etc.). Always write the Python script to a file and run it via `terminal()` instead. Pattern: `write_file(path, code)` → `terminal("python path")`. This applies to any script needing third-party packages.
- **Don't assume PPT when user says "预算表"** — budget tables are Excel unless explicitly stated otherwise
- **Don't apply percentage fees to all costs** — user may want fees on specific sections only (e.g., import/export only, not team salaries)
- **"往多报" means round up conservatively** — when estimating costs, use higher-end assumptions (e.g., 50万/件 not 38万/件 for item valuation, 9% not 5% for tariff rate)
- **Include VAT deposits even if refundable** — budget should show full outlay; note that 60-80% will be refunded later (this creates profit margin)
- **One-time vs recurring costs** — flag items like "直播间设备采购" as first-year investment that drops to maintenance in subsequent years
- **CRITICAL: Don't expand scope beyond what's asked** — if user says "只算进出口费用" (only calculate import/export), do NOT add exhibition costs, activity costs, team salaries, etc. unless explicitly requested. Listen to scope constraints. User gets frustrated when agent adds things they didn't ask for.
- **Work backwards from target budget** — when user says "总体600+w" (total 600+ 万), adjust numbers to hit that target rather than asking "should I add X and Y to reach it?"

## Workflow

1. Parse user requirements (items, quantities, regions, target total budget)
2. Build SECTIONS data structure with all cost categories
3. Generate Python script with openpyxl (no need to install — already available)
4. Run script to create .xlsx file
5. Print summary to console showing section totals and grand total
6. User can adjust numbers in Excel directly if needed
