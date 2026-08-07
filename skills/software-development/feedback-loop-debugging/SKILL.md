---
name: feedback-loop-debugging
description: "Hard bugs: build red-capable loop first, theorize after."
---

# Feedback Loop Debugging

For hard bugs. Core insight: build a tight feedback loop first, theorize second.

## Phase 1 — Build the Loop (this IS the skill)

Spend disproportionate effort here. A tight pass/fail signal means bug is 90 percent fixed.

### Ways to construct one (try in order)
1. Failing test at whatever seam reaches the bug
2. Curl/HTTP script against dev server
3. CLI invocation with fixture input, diff against known-good
4. Headless browser script (Playwright/Puppeteer)
5. Replay a captured trace (HAR, event log)
6. Throwaway harness (minimal subset, mocked deps)
7. Property/fuzz loop (1000 random inputs)
8. Bisection harness (git bisect run)
9. Differential loop (old vs new, diff outputs)

### Tighten the loop
- Faster — cache setup, skip unrelated init, narrow test scope
- Sharper — assert specific symptom, not just "didn't crash"
- Deterministic — pin time, seed RNG, isolate filesystem

A 2-second deterministic loop is a debugging superpower. A 30-second flaky one barely helps.

### Non-deterministic bugs
Loop trigger 100x, parallelize, add stress. 50-percent-flake is debuggable; 1-percent is not.

### Completion criterion
One command that is red-capable (catches THIS bug), deterministic, fast (seconds), agent-runnable.

No red-capable command means no theorizing. Stop.

## Phase 2 — Reproduce and Minimise
- Confirm failure matches user exact symptom (not a nearby failure)
- Shrink to smallest scenario that still goes red
- Cut one thing at a time, re-run after each cut
- Done when every remaining element is load-bearing

## Phase 3 — Hypothesise (3-5 ranked, ALL before testing any)
Each must be falsifiable — "If X is the cause, then changing Y will fix it."
Show ranked list to user before testing (they may re-rank instantly).

## Phase 4 — Instrument
- Each probe maps to a specific prediction from Phase 3
- Change ONE variable at a time
- Tag debug logs with unique prefix like [DEBUG-a4f2] for cleanup
- For perf regressions, measure baseline first, bisect, fix second

## Phase 5 — Fix and Regression Test
Write regression test BEFORE fix (at correct seam).
If no correct seam exists, that IS the finding. Flag for architecture review.

## Phase 6 — Cleanup
- Original repro no longer reproduces
- All debug-tagged logs removed
- Correct hypothesis stated in commit message
- Ask what would have prevented this bug
