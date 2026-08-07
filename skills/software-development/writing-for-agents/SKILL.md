---
name: writing-for-agents
description: "How to write skills, AGENTS.md, agent-consumed docs."
---

# Writing for Agents

Reference for writing any document an agent consumes — skills, AGENTS.md, CLAUDE.md.

## Context Pointers
A reference naming out-of-context material + condition for reaching it.
Wording decides when agent reaches it. Sharpen wording first, inline material only if sharpening fails.

## Two Loads
- **Context load**: cost of always-loaded material on agent window (tokens every turn)
- **Cognitive load**: cost on human — which docs exist and when to reach each

## Information Hierarchy (ladder)
1. In-file step — what agent does, in order
2. In-file reference — definitions, rules, consulted on demand
3. Disclosed reference — separate file, reached by pointer, loaded only when needed

Push too little down = top bloats. Push too much = hide needed material.

## Steps and Completion Criteria
Every step ends on a completion criterion:
- **Clarity**: can agent tell done from not-done?
- **Demand**: how much it requires (every modified model accounted for vs produce a change list)

## Leading Words
Compact concept from pretraining that agent thinks with. Repeated as token, never sentence.
Hunt for refactor opportunities — triads and restatements that collapse into one token.

## Pruning
- Single source of truth per meaning
- Environment is source of truth (package.json, config, --help)
- Don't restate what agent can look up
- Check every line for relevance
