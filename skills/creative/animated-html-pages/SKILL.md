---
name: animated-html-pages
description: "Single-file animated HTML pages: SVG characters, CSS animations, deploy to GitHub Pages. Love pages, greeting cards, animated scenes."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [html, css, svg, animation, github-pages, character, chibi, single-file]
    related_skills: [sketch, architecture-diagram, web-share]
---

# Animated HTML Pages

Build single-file animated HTML pages with SVG characters and CSS animations, optionally deployed to GitHub Pages.

## When to use

- User wants an animated web page (love confession, greeting card, birthday, celebration)
- Chibi/character animations with flowers, hearts, text effects
- Single-file HTML with inline CSS/SVG/JS, no build step
- Deploy to GitHub Pages for sharing via link

## Architecture

```
Single .html file:
├── <style> — all CSS animations, keyframes, resets
├── <svg> — characters, props, decorative elements
├── <script> — text effects, dynamic elements (hearts, particles)
└── No external dependencies (except optional Google Fonts)
```

## Critical Pitfalls

### CSS transform overrides SVG transform attribute

When CSS `transform` (from animation or style) is applied to an SVG element that also has an SVG `transform="translate(x,y)"` attribute, **CSS completely replaces the SVG attribute** — they don't compose. A `scale(0)` animation will wipe out the `translate`, sending the element to origin or making it invisible.

**Fix: two-layer `<g>` pattern** — outer for SVG position, inner for CSS animation:

```svg
<!-- WRONG -->
<g transform="translate(199, 62)" class="pop-in">...</g>

<!-- RIGHT -->
<g transform="translate(199, 62)">
  <g class="pop-in">...</g>
</g>
```

### SVG transform-origin needs pixel values

`transform-origin: 50% 50%` resolves relative to the HTML viewport, not the SVG viewBox. Use pixel coordinates matching the SVG coordinate space:

```css
.arm-right { transform-origin: 175px 135px; }
```

### Animation sequencing

Use `animation-delay` to chain effects:
1. Character slides in (0-1.5s)
2. Text appears letter by letter (0.5-2.5s)
3. Arm raises (2.2s)
4. Bouquet pops in (2.8s)
5. Heart pulses (3.2s, infinite)
6. Subtitle fades in (3s)

### Chibi character structure (fill, not stroke)

Use **filled shapes** for body parts, not thin lines. Lines with stroke-width jitter during animation. Pattern:

- Head: `<ellipse>` with skin fill
- Body: `<path>` with clothing fill
- Arms/legs: thick `stroke-width="12"` paths with `stroke-linecap="round"`, or filled `<rect rx="6">`
- Hair: `<path>` behind head ellipse + front bangs overlay
- Eyes: small `<ellipse>` + white highlight `<circle>`
- Blush: semi-transparent `<ellipse>` under eyes

## Deployment to GitHub Pages

```bash
# 1. Create local dir with index.html
mkdir love_deploy && cp animation.html love_deploy/index.html

# 2. Init repo, push to GitHub
cd love_deploy
git init && git add . && git commit -m "init"
gh repo create name --public --source=. --push
# Or manually: create repo via API, add remote, push

# 3. Enable Pages
gh api repos/OWNER/REPO/pages -f source='{"branch":"main","path":"/"}'
# Pages deploys in 1-2 minutes

# 4. URL: https://USERNAME.github.io/REPO-NAME/
```

## D3.js Map Flight Path Animation Pattern

For animations involving world maps with flight paths between cities:

```
Dependencies (CDN):
├── https://d3js.org/d3.v7.min.js
├── https://d3js.org/topojson.v3.min.js
└── https://cdn.jsdelivr.net/npm/world-atlas@2/countries-110m.json
```

### Key techniques

**Great circle arcs** via `d3.geoInterpolate`:
```js
const interp = d3.geoInterpolate([lon1, lat1], [lon2, lat2]);
const pts = []; for (let t = 0; t <= 1; t += 0.01) pts.push(interp(t));
```

**Animate SVG element along path** via `getPointAtLength`:
```js
const totalLen = arcPath.node().getTotalLength();
const start = Date.now();
(function tick() {
  const t = Math.min((Date.now() - start) / duration, 1);
  const p = arcPath.node().getPointAtLength(d3.easeCubicInOut(t) * totalLen);
  const nt = Math.min(t + 0.01, 1);
  const np = arcPath.node().getPointAtLength(nt * totalLen);
  const angle = Math.atan2(np.y - p.y, np.x - p.x) * 180 / Math.PI;
  el.attr("transform", `translate(${p.x},${p.y}) rotate(${angle})`);
  if (t < 1) requestAnimationFrame(tick);
})();
```

**Multi-leg flights**: Each leg draws its own arc + airplane, remove previous airplane before starting next leg. Stagger `setTimeout` calls for sequential animation.

**Characters on map**: Scale SVG characters to ~0.4x when overlaid on a map projection (`transform="scale(0.42)"`). Position via map projection coordinates.

**Projection**: Use `d3.geoNaturalEarth1()` for balanced world view. `.scale(width / 5.5)` fits most screens.

## Update cycle

When iterating on character/appearance:
1. Edit local .html file
2. Copy to deploy dir: `cp animation.html deploy_dir/index.html`
3. `git add . && git commit -m "update" && git push`
4. Wait ~1 min for Pages rebuild

### Pitfall: Don't overwrite existing Pages

When adding a new animation to an **existing** GitHub Pages repo, **never replace index.html**. Keep the original as index.html and add the new file separately (e.g., `fly_to_you.html`). Users may have shared the original URL and expect it to still work. Always check `git log` first to see what's already deployed.

## Character Reference: Girl (blonde, blue eyes)

Reusable SVG pattern for a companion girl character:

```
Hair: #f0c040 (golden blonde), LOW crown close to head (y≈47 for head at y=82)
Front bangs: jagged path matching boy's bang pattern but gold color
Side strands: stroke-width 7, extending to ~y=126 (shoulder length)
Hair shine: #ffe680 thin stroke lines
Eyes: white ellipse + #4a90d9 iris (blue) + white highlight dot
Eyelashes: thin #8b6914 arcs above eyes
Dress: #a8d8ea (light blue), A-line from shoulders to knee
Ribbon: #ff85a2 (pink) V-shape at collar + small circle
Shoes: #ff85a2 pink ellipses
Legs: skin #ffe8d0 rects below dress
```

**Hair height pitfall (most common correction)**: Start with hair close to the head ellipse. Crown at y≈47 for head centered at y=82. Users consistently reject voluminous/tall hair — always default to conservative height. If user wants volume they'll ask. "Too high" is the #1 correction request.

## Multi-Person Meeting Scene

Two characters side by side overlaid on map projection:

```js
const sc = 0.42; // scale for map overlay
// Boy left:  translate(0, 0) scale(sc)
// Girl right: translate(100, 0) scale(sc)
// Arms reach toward each other; heart SVG path between at ~55,55
// Sparkles: scattered circles with staggered transition delays
```

## Multi-Person Color-Coded Flights

When animating different routes for different people to same destination:

```css
.flight-path.girl { stroke: #ff6b9d; } /* pink */
.flight-path.boy { stroke: #64b5f6; }  /* blue */
```

Add hair-color indicator on airplane circle (blonde for girl, dark for boy).

**Interleaved timing**: Stagger legs so both arrive ~simultaneously. Example: Boy leg1 → Boy leg2 → Girl leg1 → Boy leg3 → Girl leg2 → meeting scene.

## Common animation patterns

```css
/* Slide in from side */
@keyframes slideIn {
  0% { transform: translateX(-150px); opacity: 0; }
  100% { transform: translateX(0); opacity: 1; }
}

/* Pop in (scale from 0) */
@keyframes popIn {
  0% { opacity: 0; transform: scale(0); }
  100% { opacity: 1; transform: scale(1); }
}

/* Heart pulse */
@keyframes heartPulse {
  0%, 100% { opacity: 0; transform: scale(0.7); }
  50% { opacity: 1; transform: scale(1.2); }
}

/* Floating hearts/particles */
@keyframes floatUp {
  0% { transform: translateY(0) rotate(0); opacity: 0.6; }
  100% { transform: translateY(-110vh) rotate(360deg); opacity: 0; }
}
```
