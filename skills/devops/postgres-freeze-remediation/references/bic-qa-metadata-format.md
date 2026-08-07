# BIC-QA Contest: Required Metadata Format

Source: `KES大赛+QA工具开发文档v1.1.pdf` (Page 5-6), 2026金仓数据库智能运维工具开发大赛

## The 5 required fields

The collector script's `===SECTION:metadata===` block must contain exactly these 5 JSON fields. Per the PDF: "5 个字段一个都不能少" (all 5 are mandatory, not a single one can be omitted).

```json
{"db_type":"2114","tool_code":"kingbase_freeze_analysis","start_time":"2026-06-03 10:30:00","end_time":"2026-06-03 10:35:00","debug":false}
```

| Field | Value | Notes |
|-------|-------|-------|
| `db_type` | `"2114"` | KingbaseES code (NOT `"KingbaseES"`). Required by `CommUtil` SDK functions. |
| `tool_code` | e.g. `"kingbase_freeze_analysis"` | Must match the tool code registered on BIC-QA platform. |
| `start_time` | `"YYYY-MM-DD HH:MM:SS"` | Collection start time. |
| `end_time` | `"YYYY-MM-DD HH:MM:SS"` | Collection end time. Set after all sections collected. |
| `debug` | `false` or `true` | Boolean (lowercase, no quotes around it). Controls debug logging. |

## Common mistakes (from PDF page 7)

| Wrong | Correct | Why |
|-------|---------|-----|
| `"debug":"false"` | `"debug":false` | Quoting makes it a string, not a boolean |
| `"debug":True` | `"debug":false` | JSON lowercase; Python is `True`/`False` |
| `data.csv` | `data.txt` | Platform only accepts `.txt` extension |
| Empty line before metadata | No empty line | Leading whitespace causes parse failure |

## Implementation pattern

Record start/end times around the collection loop:

```python
import json
from datetime import datetime

class Collector:
    def __init__(self):
        self.start_time = None

    def collect_metadata(self):
        return json.dumps({
            "db_type": "2114",
            "tool_code": "kingbase_freeze_analysis",
            "start_time": self.start_time.strftime("%Y-%m-%d %H:%M:%S") if self.start_time else "",
            "end_time": "",
            "debug": False
        }, ensure_ascii=False)

    def collect_all(self):
        self.start_time = datetime.now()
        self.sections['metadata'] = self.collect_metadata()
        # ... collect other sections ...

    def save_to_file(self, output_file):
        now_str = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        meta = json.loads(self.sections['metadata'])
        meta['end_time'] = now_str
        self.sections['metadata'] = json.dumps(meta, ensure_ascii=False)
        # ... write file ...
```

## Verification

The first 3 lines of the output must be:

```
===SECTION:metadata===
{"db_type": "2114", "tool_code": "...", "start_time": "...", "end_time": "...", "debug": false}
===END_SECTION:metadata===
```

PDF warns: if the uploaded script cannot run correctly, the contest score is **zero**.

## PDF nuance: "2 个必填字段" vs 5 actual fields

The PDF section header reads "2.2 元数据：2 个必填字段" but the body immediately contradicts with "5 个字段一个都不能少" and shows all 5. The table on page 6 only documents `tool_code` and `debug`. In practice, **all 5 are mandatory** — the reference zip (`kingbase_freeze_analysis(2).zip`) and the official collector template both include `db_type`, `start_time`, and `end_time`. Submit with all 5.

## Verified end-to-end (2026-06-03)

The reference zip was extracted, diffed against our version, and tested:
- `analyze_freeze.py`, `analyze_freeze_with_sdk.py`, `test_freeze.py`: **identical** (0 diff lines)
- `kingbase_freeze_collector.py`: metadata timing implementation differs (parameters vs instance attribute), both correct
- All 30 tests pass on both versions
- Real KingbaseES V009R001C010 (Docker, port 54321): collector → analyzer full pipeline verified
