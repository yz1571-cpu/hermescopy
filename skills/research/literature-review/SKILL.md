---
name: literature-review
description: "Systematic literature review workflow: search strategy, screening, synthesis, gap analysis, PRISMA-style documentation."
version: 1.0.0
tags: [literature-review, systematic-review, research, synthesis, gap-analysis]
---

# Literature Review Workflow

Structured approach to conducting systematic literature reviews for PhD theses and research papers.

## When to Use

- Writing a literature review chapter or section
- Conducting systematic review / survey paper
- Organizing and synthesizing large numbers of papers
- Identifying research gaps and positioning your work

## Phase 1: Search Strategy

### Databases

| Database | Best For | Access |
|----------|----------|--------|
| Google Scholar | Broad coverage, citation counts | Free |
| Semantic Scholar | AI/CS, citation graph, TLDR | Free API |
| arXiv | Preprints, CS/Math/Physics | Free |
| IEEE Xplore | Engineering, CS | Subscription |
| ACM DL | Computer Science | Subscription |
| PubMed | Biomedical | Free |
| Scopus | Citation analysis, broad | Subscription |
| DBLP | CS publications | Free |

### Search Query Construction

```
("keyword1" OR "synonym1") AND ("keyword2" OR "synonym2") AND NOT "exclude_term"
```

Example for "LLM-based code generation":
```
("large language model" OR "LLM" OR "GPT" OR "Codex") AND
("code generation" OR "program synthesis" OR "code completion") AND
NOT ("survey" OR "review")
```

### Snowballing

- **Forward citations:** Who cited this paper? (newer work)
- **Backward citations:** What does this paper cite? (foundational work)
- **Author search:** What else did key authors publish?

## Phase 2: Screening

Use inclusion/exclusion criteria:

```
Include:
- Published 2020-2026 (or relevant time window)
- Peer-reviewed or top-venue preprints
- Directly addresses [your topic]
- English or Chinese language

Exclude:
- Position papers, editorials, keynotes
- Duplicate studies / extended abstracts
- Non-peer-reviewed blog posts
```

Track screening decisions in a spreadsheet:
| Paper | Year | Venue | Include? | Reason |

## Phase 3: Synthesis

### Organization Patterns

1. **Thematic:** Group papers by sub-topic or approach
2. **Chronological:** Trace evolution of ideas over time
3. **Methodological:** Group by research method
4. **Theoretical:** Organize by underlying framework or theory

### Synthesis Matrix

| Paper | Method | Dataset | Key Finding | Limitation |
|-------|--------|---------|-------------|------------|
| Smith 2023 | Transformer | CodeX | 75% accuracy | Limited to Python |
| Wang 2024 | RAG + LLM | MBPP | 82% pass@1 | High latency |

### Gap Analysis Framework

For each theme, identify:
- **Population gap:** Understudied domains or populations
- **Method gap:** Unexplored techniques or approaches
- **Evidence gap:** Contradictory findings needing resolution
- **Theory gap:** Missing theoretical grounding
- **Practical gap:** Lab results not validated in real settings

## Phase 4: Writing

### Literature Review Chapter Structure

```
2.1 Introduction
    - Scope and organization of the review
2.2 Background / Foundational Concepts
    - Key definitions, early work
2.3 Theme A: [Sub-topic 1]
    - Synthesis of related work
    - Comparison table
    - Identified gaps
2.4 Theme B: [Sub-topic 2]
    - ...
2.5 Theme C: [Sub-topic 3]
    - ...
2.6 Summary and Research Gap
    - What's missing? Why does it matter?
    - How does YOUR work fill the gap?
```

### Writing Tips

- **Don't summarize sequentially.** Compare and contrast: "While X achieves Y, it fails to address Z (Smith 2023). In contrast, Wang (2024) ..."
- **Use comparison tables** for methods, datasets, results.
- **End each subsection** with what's missing and why.
- **The review should argue** for the necessity of your research.

## Pitfalls

- Never cite a paper you haven't read (at minimum: abstract + intro + conclusion).
- Don't include papers irrelevant to your argument just to inflate the bibliography.
- A literature review is not an annotated bibliography — synthesize, don't list.
- Check for self-plagiarism if reusing text from prior publications.
- Keep citations current: at least 30-40% from the last 3 years in fast-moving fields.
