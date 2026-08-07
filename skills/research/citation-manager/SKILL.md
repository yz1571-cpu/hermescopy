---
name: citation-manager
description: "BibTeX management: generate, validate, deduplicate, format citations. Supports APA, IEEE, GB/T 7714, ACM styles."
version: 1.0.0
tags: [bibtex, citation, bibliography, reference, latex]
---

# Citation Manager

Manage BibTeX references for academic papers and theses. Generate, validate, format, and deduplicate citations.

## When to Use

- Adding references to a LaTeX document
- Converting DOIs/URLs to BibTeX entries
- Formatting bibliography in a specific style (APA, IEEE, GB/T 7714)
- Checking for duplicate or incomplete entries
- Building references.bib from a list of papers

## BibTeX Entry Types

```bibtex
@article{key,        % Journal articles
  author    = {...},
  title     = {...},
  journal   = {...},
  year      = {...},
  volume    = {...},
  number    = {...},
  pages     = {...},
  doi       = {...}
}

@inproceedings{key,  % Conference papers
  author    = {...},
  title     = {...},
  booktitle = {...},
  year      = {...},
  pages     = {...},
  doi       = {...}
}

@book{key,           % Books
  author    = {...},
  title     = {...},
  publisher = {...},
  year      = {...},
  edition   = {...}
}

@phdthesis{key,      % Dissertations
  author    = {...},
  title     = {...},
  school    = {...},
  year      = {...}
}

@misc{key,           % Websites, software
  author    = {...},
  title     = {...},
  year      = {...},
  howpublished = {...},
  note      = {...}
}
```

## Citation Key Convention

Use: `AuthorYearKeyword` or `author2024keyword`

Examples:
- `smith2023transformer`
- `wang2024rag-code`
- `zhang2025kes-diagnostic`

Keep keys lowercase, use hyphens for multi-word keywords.

## Fetching BibTeX

### From DOI (Crossref API)

```bash
curl -sLH "Accept: application/x-bibtex" "https://doi.org/10.1145/3292500.3330919"
```

### From Semantic Scholar API

```bash
# Search by title
curl -s "https://api.semanticscholar.org/graph/v1/paper/search?query=attention+is+all+you+need&limit=1&fields=title,authors,year,venue,externalIds,citationCount"

# Get by paper ID
curl -s "https://api.semanticscholar.org/graph/v1/paper/arXiv:1706.03762?fields=title,authors,year,venue,externalIds"
```

### From arXiv

```bash
curl -s "http://export.arxiv.org/api/query?id_list=1706.03762"
```

## Citation Styles

### IEEE Style (CS/Engineering)

```bibtex
\bibliographystyle{IEEEtran}
```
Numbered [1], [2], [3]. Author order: First M. Last.

### APA Style (Social Sciences)

```bibtex
\bibliographystyle{apacite}
\usepackage{apacite}
```
Author-date (Smith, 2023). Alphabetical reference list.

### GB/T 7714 (Chinese Thesis Standard)

```bibtex
\bibliographystyle{gbt7714-numerical}  % or gbt7714-author-year
\usepackage{gbt7714}
```
For Chinese theses (学位论文). Requires `gbt7714.bst`.

### ACM Style

```bibtex
\bibliographystyle{ACM-Reference-Format}
\usepackage[backend=biber,style=acmnumeric]{biblatex}
```

## BibLaTeX vs BibTeX

| Feature | BibTeX | BibLaTeX |
|---------|--------|----------|
| Backend | bibtex | biber |
| Unicode | Limited | Full |
| Customization | .bst files | .bbx/.cbx |
| Chinese support | Poor | Good (gbt7714) |
| Recommendation | Legacy docs | New documents |

For new LaTeX documents, prefer BibLaTeX with biber:
```latex
\usepackage[backend=biber,style=numeric]{biblatex}
\addbibresource{references.bib}
...
\printbibliography
```

## Validation Checklist

- [ ] Every entry has `author`, `title`, `year`
- [ ] `@article` has `journal` (not `booktitle`)
- [ ] `@inproceedings` has `booktitle`
- [ ] Page ranges use `--` (en-dash), not `-`
- [ ] Author names: `Last, First and Last2, First2` format
- [ ] No duplicate keys
- [ ] DOI included where available
- [ ] arXiv preprints marked with `eprint` field

## Common Abbreviations

```bibtex
@string{neurips = "Advances in Neural Information Processing Systems (NeurIPS)"}
@string{icml = "International Conference on Machine Learning (ICML)"}
@string{iclr = "International Conference on Learning Representations (ICLR)"}
@string{acl = "Annual Meeting of the Association for Computational Linguistics (ACL)"}
@string{cvpr = "IEEE/CVF Conference on Computer Vision and Pattern Recognition (CVPR)"}
@string{sigmod = "ACM SIGMOD International Conference on Management of Data"}
@string{vldb = "Proceedings of the VLDB Endowment"}
```

## Pitfalls

- Never use `@misc` for a paper that has a proper venue — use `@inproceedings` or `@article`.
- `pages = {1--10}` not `pages = {1-10}` (BibTeX en-dash convention).
- For Chinese author names in BibTeX: `author = {张, 三 and 李, 四}` (not pinyin).
- Don't include URL for papers that have a DOI — DOI is more stable.
- `note = {arXiv preprint}` for unpublished preprints, not `journal = {arXiv}`.
