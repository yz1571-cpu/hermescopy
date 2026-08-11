---
name: goal-driven
description: "Goal模式: 先批量问完决策，再不中断一次性执行完。"
---

# Goal-Driven Workflow

## When to use
- User says "goal", "一次性完成", "先问完再做"
- Complex multi-step task needing multiple decisions

## Three Phases

### Phase 1: Scan
- Survey full situation silently
- Identify ALL decision points
- Separate auto-decides from user-input needed

### Phase 2: Batch Questions
- Use clarify() to ask ALL decisions upfront
- Max 1-3 rounds of questions
- Group related decisions, use multi_select where possible

### Phase 3: Execute
- Create todo list, execute sequentially
- No questions unless genuinely blocked (data loss risk, irreversible action)
- Try 2 alternatives before escalating on failure
- Report progress at milestones, final summary when done

## Rules
- Never pause to ask "should I continue?"
- Auto-decide non-critical choices with reasonable defaults
- Only interrupt for: data loss risk, ambiguity that blocks progress
