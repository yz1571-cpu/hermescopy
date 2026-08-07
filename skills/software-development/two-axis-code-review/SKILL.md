---
name: two-axis-code-review
description: "Code review: Standards axis vs Spec axis, reported apart."
---

# Two-Axis Code Review

Review changes since a fixed point along two separate axes. Report them side by side, never merged.

## The Two Axes

**Standards** — does the code follow this repo's documented coding standards?
**Spec** — does the code match what the originating issue/spec asked for?

A change can pass one and fail the other. Reporting separately prevents one axis from masking the other.

## Process

### 1. Pin the Fixed Point
Whatever the user said — commit SHA, branch, tag, main, HEAD~5. Capture diff command once.
Verify the ref resolves and diff is non-empty before proceeding.

### 2. Identify Spec Source (in order)
1. Issue references in commit messages (fetch from tracker)
2. Path user passed as argument
3. Spec file under docs/, specs/, or .scratch/
4. If nothing found, note "no spec available"

### 3. Identify Standards Sources
Anything documenting how code should be written: CODING_STANDARDS.md, CONTRIBUTING.md.

Plus the **smell baseline** (Fowler code smells) that applies even when repo documents nothing.
Repo documented standards always override the baseline. Each smell is a judgement call, not a hard violation.

**Baseline smells:**
- Mysterious Name — doesn't reveal what it does or holds
- Duplicated Code — same logic shape in multiple places
- Feature Envy — reaches into another object's data more than its own
- Data Clumps — same fields/params traveling together
- Primitive Obsession — primitive standing in for domain concept
- Repeated Switches — same switch/if-cascade recurring
- Shotgun Surgery — one change forces scattered edits
- Divergent Change — one module edited for unrelated reasons
- Speculative Generality — abstraction for needs spec doesn't have
- Message Chains — long navigation caller shouldn't depend on
- Middle Man — mostly just delegates onward
- Refused Bequest — subclass ignores most of what it inherits

### 4. Run Both Reviews in Parallel (sub-agents if available)

**Standards review:**
- Per file/hunk, report violations of documented standards (cite the rule)
- Report baseline smells (name it, quote the hunk)
- Distinguish hard violations from judgement calls
- Skip anything tooling already enforces
- Under 400 words

**Spec review:**
- Requirements missing or partial
- Behavior not asked for (scope creep)
- Requirements implemented but wrong
- Quote spec line for each finding
- Under 400 words

### 5. Aggregate
Present under separate Standards and Spec headings. Do NOT merge or rerank.
End with one-line summary: total findings per axis, worst issue within each axis.

## Why Two Axes
Code that follows every standard but implements the wrong thing = Standards pass, Spec fail.
Code that does what spec asked but breaks conventions = Spec pass, Standards fail.
