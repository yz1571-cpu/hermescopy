---
name: research-data-visualization
description: "Create publication-quality figures and charts for academic papers. Matplotlib, Plotly, TikZ/PGFPlots, vector graphics, color schemes."
version: 1.0.0
tags: [visualization, matplotlib, plotly, figures, charts, latex]
---

# Research Data Visualization

Create publication-quality figures for academic papers, theses, and presentations.

## When to Use

- Creating figures for papers, theses, or presentations
- Choosing the right visualization type for your data
- Formatting figures to meet publication standards
- Working with LaTeX/TikZ for vector graphics

## Figure Types by Data Type

### Comparison / Ranking
- Bar chart (categorical, ≤10 groups)
- Grouped bar (multi-category comparison)
- Dot plot (many categories, compact)

### Distribution
- Histogram (single variable, continuous)
- Box plot (distribution comparison)
- Violin plot (distribution shape + summary)
- KDE plot (smooth density)

### Relationship
- Scatter plot (2 variables)
- Heatmap (matrix data, correlations)
- Bubble chart (3 variables)

### Trend / Time Series
- Line chart (temporal trends)
- Area chart (cumulative values)
- Multi-line (comparing trends)

### Composition
- Pie chart (≤5 categories, use sparingly)
- Stacked bar (part-to-whole over categories)
- Treemap (hierarchical composition)

### Performance / Benchmarks
- Table (exact numbers matter)
- Radar/spider chart (multi-dimensional comparison)
- Parallel coordinates (high-dimensional data)

## Publication Standards

### Resolution & Format
- **Print:** 300 DPI minimum, 600 DPI preferred
- **Vector:** PDF/SVG/EPS for line art and plots (scalable)
- **Raster:** PNG for photos, TIFF for publication
- Avoid JPEG (lossy compression artifacts)

### Size Guidelines
- **Single column:** 3.5 inches (89mm) wide
- **Double column:** 7 inches (178mm) wide
- **Full page:** 7 × 9 inches max

### Font Sizing
- Axis labels: 10-12pt
- Tick labels: 8-10pt
- Legend: 8-10pt
- Use sans-serif (Arial, Helvetica) or match document font
- Ensure readable at print size

### Color Guidelines
- **Colorblind-safe:** Use ColorBrewer palettes or viridis/plasma
- **Grayscale test:** Figure should work in black & white
- **Contrast:** Ensure sufficient contrast for print
- **Semantic colors:** Red=bad/hot, Blue=good/cold (conventional)

## Matplotlib Best Practices

```python
import matplotlib.pyplot as plt
import numpy as np

# Set publication style
plt.rcParams.update({
    'font.size': 11,
    'axes.labelsize': 12,
    'axes.titlesize': 14,
    'xtick.labelsize': 10,
    'ytick.labelsize': 10,
    'legend.fontsize': 10,
    'figure.dpi': 300,
    'savefig.dpi': 300,
    'savefig.bbox': 'tight',
    'font.family': 'sans-serif',
})

# Create figure
fig, ax = plt.subplots(figsize=(6, 4))

# Plot data
ax.plot(x, y, 'o-', label='Method A', linewidth=2, markersize=6)
ax.plot(x, y2, 's--', label='Method B', linewidth=2, markersize=6)

# Labels and formatting
ax.set_xlabel('Parameter Value')
ax.set_ylabel('Performance Metric')
ax.set_title('Comparison of Methods')
ax.legend(loc='best')
ax.grid(True, alpha=0.3, linestyle='--')

# Remove top/right spines (cleaner look)
ax.spines['top'].set_visible(False)
ax.spines['right'].set_visible(False)

plt.tight_layout()
plt.savefig('figure.pdf', format='pdf')
plt.close()
```

## TikZ/PGFPlots (LaTeX Native)

For figures that integrate seamlessly with LaTeX documents:

```latex
\usepackage{pgfplots}
\pgfplotsset{compat=1.18}

\begin{figure}[htbp]
\centering
\begin{tikzpicture}
\begin{axis}[
    xlabel={X Axis Label},
    ylabel={Y Axis Label},
    width=0.8\textwidth,
    height=0.5\textwidth,
    grid=major,
    legend pos=north west,
]
\addplot[blue, mark=o, thick] coordinates {
    (1, 2.3) (2, 3.1) (3, 4.5) (4, 5.2)
};
\addlegendentry{Method A}

\addplot[red, mark=square, dashed, thick] coordinates {
    (1, 2.0) (2, 2.8) (3, 3.9) (4, 4.8)
};
\addlegendentry{Method B}
\end{axis}
\end{tikzpicture}
\caption{Comparison of two methods showing...}
\label{fig:comparison}
\end{figure}
```

## Common Pitfalls

- **3D plots:** Avoid unless you're showing 3D data. 2D projections are clearer.
- **Pie charts:** Hard to compare slices. Use bar charts instead.
- **Too many colors:** Limit to 5-7 distinct colors per figure.
- **Missing error bars:** Always show uncertainty (std dev, confidence intervals).
- **Cluttered legends:** Place legends outside plot area if they overlap data.
- **Truncated axes:** Don't start y-axis at non-zero without clear justification.

## Tools & Libraries

| Tool | Best For | Learning Curve |
|------|----------|----------------|
| Matplotlib | Python, general purpose | Medium |
| Seaborn | Statistical plots, pandas | Low |
| Plotly | Interactive, web | Medium |
| TikZ/PGFPlots | LaTeX integration | High |
| R ggplot2 | Statistical analysis | Medium |
| Tableau | Business dashboards | Low |
| D3.js | Custom web viz | High |

## Checklist Before Submission

- [ ] Resolution ≥300 DPI
- [ ] Vector format (PDF/SVG) for line art
- [ ] Font size readable at print size
- [ ] Colorblind-safe palette
- [ ] Axes labeled with units
- [ ] Legend clear and non-overlapping
- [ ] Caption describes what's shown
- [ ] Figure referenced in text before it appears
