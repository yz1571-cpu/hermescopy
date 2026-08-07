---
name: deep-modules-codebase-design
description: "Module depth, seams, adapters vocabulary for design."
---

# Deep Modules and Codebase Design

Vocabulary for designing module shape. Use when planning architecture or reviewing code structure.

## Key Terms
- **Module**: unit with one interface (surface for callers and tests)
- **Interface**: every fact a caller must know (not just TS interface keyword)
- **Depth**: behavior behind interface vs interface complexity
- **Seam**: where interface lives; callers and tests cross same seam
- **Adapter**: satisfies interface at a seam
- **Leverage**: callers do more with less effort
- **Locality**: changes concentrated, not scattered

## Principles
- Depth is property of interface, not implementation
- **Deletion test**: delete module — if complexity vanishes, was pass-through; if reappears across N callers, earning its keep
- One adapter = hypothetical seam. Two adapters = real seam
- Interface is test surface

## Designing for Testability
1. Accept dependencies, don't create them
2. Return results, don't produce side effects
3. Small surface area — fewer methods = fewer tests needed

## Anti-patterns
- Shallow module: large interface + thin implementation (pass-through)
- Extracted pure functions that move bugs to call site (no locality)
- Tightly-coupled modules leaking across seams
