---
name: svg-web-animation
description: "SVG character/figure animation in HTML with CSS transforms. Covers chibi-style character drawing, CSS animation patterns, and deployment to GitHub Pages."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [svg, animation, css, html, character, chibi, github-pages, creative-coding]
    related_skills: [sketch, claude-design, p5js]
---

# SVG Web Animation

Use this skill when creating animated SVG characters or figures in HTML pages with CSS animations, especially for creative/personal projects deployed to GitHub Pages.

Load this when the user says things like "make an SVG character", "animate a figure", "create a chibi character", "make a stick figure with flowers", "animated HTML page with SVG".

## When NOT to use this

- User wants complex generative art with shaders → `p5js`
- User wants hand-drawn diagrams → `excalidraw`
- User wants math/algorithm animations → `manim-video`
- User wants a polished production component → `claude-design`

## Core approach

Single-file HTML with inline SVG + CSS animations. No build step, no external dependencies. Deploy via GitHub Pages.

### Typical workflow

```
1. Write HTML with inline SVG character
2. Add CSS keyframe animations
3. Test locally (open file in browser)
4. Deploy to GitHub Pages
5. Iterate based on user visual feedback
```

## Character construction

### Use filled shapes, not strokes

For chibi/stick-figure characters, use **filled shapes** for body parts:

```html
<!-- GOOD: Filled rectangle for leg -->
<rect x="130" y="225" width="16" height="50" rx="6" fill="#2c3e50"/>

<!-- BAD: Stroke line for leg -->
<line x1="150" y1="195" x2="125" y2="270" stroke="#2c3e50" stroke-width="12" stroke-linecap="round"/>
```

**Why:** Stroke-based limbs pivot from the line's start point during rotation, not from a natural joint. Filled shapes with `transform-origin` set to the joint coordinate rotate naturally.

### Layer order matters

Draw in back-to-front order:
1. Hair back (behind head)
2. Ears (before head, so head overlaps)
3. Head
4. Hair front/bangs (on top of head)
5. Face features (eyes, mouth)
6. Body
7. Arms/legs

### Chibi proportions

- Head: large relative to body (28-30px radius)
- Body: short and stubby
- Limbs: thick relative to length
- Eyes: large with white highlight dots

## CSS animations

### Basic pattern

```css
.element {
  opacity: 0;
  animation: popIn 0.6s ease-out 2.8s forwards;
}

@keyframes popIn {
  0% { opacity: 0; transform: scale(0); }
  100% { opacity: 1; transform: scale(1); }
}
```

### Animation delays for sequencing

Use `animation-delay` to sequence animations:
- Character slides in: 0.5s
- Arm raises: 2.2s
- Bouquet pops in: 2.8s
- Heart pulses: 3.2s (infinite)

### Transform-origin for rotation

Set `transform-origin` to the joint coordinate for natural limb movement:

```css
.arm-right {
  transform-origin: 175px 135px;  /* shoulder joint */
  animation: raiseArm 0.8s ease-out 2.2s forwards;
}

@keyframes raiseArm {
  0% { transform: rotate(0deg); }
  100% { transform: rotate(-45deg); }
}
```

## CRITICAL PITFALLS

### SVG + CSS animation transform conflict

**This is the #1 bug you'll hit.**

CSS `transform` on a `<g>` element **silently overrides** the SVG `transform` attribute. If you put a CSS animation like `scale(0) → scale(1)` on a `<g>` that also has `transform="translate(x,y)"`, the element will:
- Appear at (0,0) instead of the translated position
- Or disappear entirely
- Or jump to wrong location

**THE FIX: Two-layer `<g>` pattern**

```html
<!-- Outer <g>: position via SVG attribute (NOT animated) -->
<g transform="translate(200, 60)">
  <!-- Inner <g>: CSS animation (scale, rotate, opacity) -->
  <g class="pop-in-animation">
    <!-- actual content here -->
  </g>
</g>
```

**Example: bouquet in character's hand**

```html
<!-- Right arm raises up -->
<g class="arm-right">  <!-- CSS: rotate animation -->
  <path d="M178,130 Q195,135 198,108" ... />
  <circle cx="199" cy="105" r="7" ... />  <!-- hand -->
  
  <!-- Bouquet: outer translate, inner animate -->
  <g transform="translate(199, 62)">  <!-- SVG attribute: position -->
    <g class="bouquet-inner">  <!-- CSS: scale animation -->
      <!-- flowers, stems, leaves -->
    </g>
  </g>
</g>
```

```css
.arm-right {
  transform-origin: 175px 135px;
  animation: raiseArm 0.8s ease-out 2.2s forwards;
}

.bouquet-inner {
  opacity: 0;
  animation: popIn 0.6s cubic-bezier(0.175, 0.885, 0.32, 1.275) 2.8s forwards;
}

@keyframes raiseArm {
  0% { transform: rotate(0deg); }
  100% { transform: rotate(-45deg); }
}

@keyframes popIn {
  0% { opacity: 0; transform: scale(0); }
  100% { opacity: 1; transform: scale(1); }
}
```

**Rule:** Never mix SVG `transform` attributes and CSS `transform` on the same element. Use two layers.

### Animation timing

Use `forwards` to keep final state:

```css
animation: popIn 0.6s ease-out 2.8s forwards;
/*                                         ^^^^^^^^ keep final state */
```

Without `forwards`, element snaps back to initial state after animation.

### Infinite animations

For pulsing/floating effects:

```css
.heart-above {
  opacity: 0;
  animation: heartPulse 1.5s ease-in-out 3.2s infinite;
}

@keyframes heartPulse {
  0% { opacity: 0; transform: scale(0.7); }
  50% { opacity: 1; transform: scale(1.2); }
  100% { opacity: 0; transform: scale(0.7); }
}
```

## Deployment to GitHub Pages

### Setup

```bash
# Create repo on GitHub (via web UI or gh CLI)
gh repo create my-animation --public

# Local
mkdir my-animation && cd my-animation
git init
echo '<!DOCTYPE html>...' > index.html
git add index.html
git commit -m "initial animation"
git branch -M main
git remote add origin https://github.com/username/my-animation.git
git push -u origin main

# Enable Pages (repo settings or API)
# Settings → Pages → Source: Deploy from branch → main / root
```

### Iterative updates

```bash
# Edit index.html locally
# Test in browser: open file:///path/to/index.html

# Push update
git add index.html
git commit -m "description of change"
git push

# Pages rebuilds in 1-2 minutes
# Hard-refresh browser: Ctrl+Shift+R (Windows) or Cmd+Shift+R (Mac)
```

### URL structure

- Repo: `https://github.com/username/repo-name`
- Pages: `https://username.github.io/repo-name/`

## Common character elements

### Bouquet

```html
<g class="bouquet-inner">
  <!-- Wrapping paper -->
  <path d="M-13,20 L-7,42 L7,42 L13,20 Z" fill="#a8e6cf" stroke="#7bc8a4"/>
  
  <!-- Ribbon bow -->
  <ellipse cx="-4" cy="30" rx="5" ry="3" fill="#ff6b9d"/>
  <ellipse cx="4" cy="30" rx="5" ry="3" fill="#ff6b9d"/>
  <circle cx="0" cy="30" r="2" fill="#ff4757"/>
  
  <!-- Stems -->
  <line x1="-1" y1="20" x2="-8" y2="-2" stroke="#27ae60" stroke-width="2.5"/>
  <line x1="0" y1="20" x2="0" y2="-8" stroke="#27ae60" stroke-width="2.5"/>
  <line x1="1" y1="20" x2="9" y2="0" stroke="#27ae60" stroke-width="2.5"/>
  
  <!-- Flowers (5 petals + center) -->
  <circle cx="-11" cy="-6" r="5" fill="#ff85a2"/>
  <circle cx="-5" cy="-6" r="5" fill="#ff85a2"/>
  <circle cx="-11" cy="-13" r="5" fill="#ff85a2"/>
  <circle cx="-5" cy="-13" r="5" fill="#ff85a2"/>
  <circle cx="-8" cy="-1" r="5" fill="#ff85a2"/>
  <circle cx="-8" cy="-9.5" r="4" fill="#ffd700"/>  <!-- center -->
  
  <!-- Leaves -->
  <ellipse cx="-5" cy="12" rx="3.5" ry="6.5" fill="#27ae60" transform="rotate(-20,-5,12)"/>
  <ellipse cx="6" cy="14" rx="3.5" ry="6.5" fill="#27ae60" transform="rotate(20,6,14)"/>
</g>
```

### Sparkles

```html
<circle class="sparkle" cx="70" cy="20" r="3" fill="#ffd700"/>
```

```css
.sparkle { opacity: 0; animation: twinkle 1.8s ease-in-out infinite; }
.sparkle:nth-child(1) { animation-delay: 3s; }
.sparkle:nth-child(2) { animation-delay: 3.4s; }

@keyframes twinkle {
  0%, 100% { opacity: 0; transform: scale(0); }
  50% { opacity: 1; transform: scale(1); }
}
```

### Floating hearts background

```javascript
const heartsBg = document.getElementById('heartsBg');
const heartSymbols = ['❤', '💕', '💖', '🌸', '✨', '💗'];

function createHeart() {
  const h = document.createElement('div');
  h.className = 'heart-float';
  h.textContent = heartSymbols[Math.floor(Math.random() * heartSymbols.length)];
  h.style.left = Math.random() * 100 + '%';
  h.style.fontSize = (Math.random() * 20 + 12) + 'px';
  h.style.animationDuration = (Math.random() * 5 + 5) + 's';
  h.style.animationDelay = Math.random() * 2 + 's';
  heartsBg.appendChild(h);
  setTimeout(() => h.remove(), 12000);
}

setInterval(createHeart, 400);
for (let i = 0; i < 15; i++) setTimeout(createHeart, i * 200);
```

```css
.heart-float {
  position: absolute;
  bottom: -50px;
  font-size: 20px;
  animation: floatUp linear infinite;
  opacity: 0.6;
}

@keyframes floatUp {
  0% { transform: translateY(0) rotate(0deg); opacity: 0.6; }
  100% { transform: translateY(-110vh) rotate(360deg); opacity: 0; }
}
```

## Text animation

Letter-by-letter reveal:

```javascript
const text = "I Love U Miss Tea";
const mainText = document.getElementById('mainText');
let html = '';

for (let i = 0; i < text.length; i++) {
  const delay = 0.5 + i * 0.12;
  if (text[i] === ' ') {
    html += ' ';
  } else {
    html += `<span class="letter" style="animation-delay:${delay}s">${text[i]}</span>`;
  }
}

mainText.innerHTML = html;
```

```css
.main-text .letter {
  display: inline-block;
  opacity: 0;
  animation: letterPop 0.5s ease-out forwards;
}

@keyframes letterPop {
  0% { opacity: 0; transform: translateY(30px) scale(0); }
  60% { transform: translateY(-10px) scale(1.2); }
  100% { opacity: 1; transform: translateY(0) scale(1); }
}
```

## Testing and iteration

1. **Open locally**: `file:///path/to/index.html` in browser
2. **Check console**: F12 → Console for JS errors
3. **Inspect elements**: F12 → Elements → hover over SVG elements to see bounds
4. **Hard refresh after deploy**: Ctrl+Shift+R to bypass cache
5. **Iterate quickly**: user will describe visual issues ("arm looks wrong", "flowers disappeared"), fix and push immediately

## Checklist

Before pushing:

- [ ] No SVG `transform` attributes on elements with CSS `transform` animations
- [ ] Used two-layer `<g>` pattern for positioned + animated groups
- [ ] Set `transform-origin` for rotating limbs
- [ ] Used `forwards` on finite animations
- [ ] Tested locally in browser
- [ ] Checked console for errors

## Hair design pitfalls

### Hair crown height — keep it LOW

User strongly prefers low-profile hair that hugs the head silhouette. Tall crowns get rejected repeatedly. Keep the hair back path starting no higher than y=40 (for head at cy=82, ry=24), and front bangs no higher than y=43-56.

```
Head center: cy=82, ry=24 → top of head ellipse ≈ y=58
GOOD crown:  hair back y=40-48, bangs y=49-56 (slight volume above head)
BAD crown:   hair back y=26-36, bangs y=28-38 (looks like a tall hat)
```

When the girl has long side hair, keep strands at stroke-width 7-8 (not 9+), ending at y=126 not y=140.

### Two separate paths creates a visible gap
Drawing hair-top and bangs as two independent `<path>` elements almost always leaves a 1-2px seam/gap between them, looking like a bald patch. 

**Fix:** Use a single `<path>` for the entire hair shape (top + sides + bangs as one continuous outline).

### Smooth bangs edge looks like a hat cap
A smooth curve (`Q` commands only) at the bottom of bangs creates a clean horizontal line that reads as a hat, not hair.

**Fix:** Use zigzag bottom edge with alternating `L` commands (up-down-up-down) for a natural jagged fringe:
```html
<!-- Single hair shape with jagged bangs -->
<path d="M122,80 Q120,60 128,48 Q138,42 150,42 Q162,42 172,48 Q180,60 178,80 
         L176,76 L172,80 L168,74 L164,79 L160,73 L156,78 L152,72 
         L148,78 L144,73 L140,79 L136,74 L132,80 L128,74 L124,80 Z" 
      fill="#1a1a1a"/>
```

### Add hair texture with stroke lines
Overlay thin stroke lines (`#2a2a2a` or `#333`, 1-1.5px) on the hair fill to suggest strands and differentiate the bangs from the top — without needing separate shapes:
```html
<path d="M150,42 Q149,52 150,65" stroke="#2a2a2a" stroke-width="1.5" fill="none"/>
<path d="M140,44 Q139,54 137,66" stroke="#2a2a2a" stroke-width="1" fill="none"/>
<path d="M160,44 Q161,54 163,66" stroke="#2a2a2a" stroke-width="1" fill="none"/>
```

## Character templates

See `references/` for ready-to-use SVG character templates:
- `references/boy-character-template.md` — Black-haired boy (white shirt, dark pants, bouquet)
- `references/girl-character-template.md` — Blonde girl (blue eyes, light dress, pink shoes)

Pair them side by side for meeting scenes. Both use the same coordinate space (~120x250) so they align when placed at `translate(0,0)` and `translate(100,0)` with matching scale.

## Map-based animations (D3.js)

When the user wants characters to travel across a world/country map with flight paths:

### Architecture
```
Single .html file:
├── D3.js v7 + topojson.v3 (CDN)
├── world-atlas TopoJSON (CDN data)
├── SVG: graticule + land paths + country borders
├── SVG: location markers (pulse animation)
├── SVG: flight arcs (d3.geoInterpolate + stroke-dashoffset animation)
├── SVG: airplane group (animated along arc via getPointAtLength)
├── SVG: meeting scene (character SVGs at scale ~0.42)
└── HTML overlay: title text, phase labels, floating hearts
```

### Key patterns

**Flight arc with animated dash:**
```javascript
const interpolator = d3.geoInterpolate(fromCoords, toCoords); // [lon,lat]
const arcPoints = [];
for (let t = 0; t <= 1; t += 0.01) arcPoints.push(interpolator(t));
const lineGen = d3.line().x(d => projection(d)[0]).y(d => projection(d)[1]).curve(d3.curveBasis);
const arcPath = svg.append("path").datum(arcPoints).attr("class", "flight-path").attr("d", lineGen);
const totalLen = arcPath.node().getTotalLength();
arcPath.attr("stroke-dasharray", totalLen).attr("stroke-dashoffset", totalLen)
  .classed("show", true).transition().duration(4000).ease(d3.easeLinear).attr("stroke-dashoffset", 0);
```

**Airplane along arc:**
```javascript
function tick() {
  const t = Math.min((Date.now() - startTime) / duration, 1);
  const point = pathNode.getPointAtLength(d3.easeCubicInOut(t) * totalLen);
  const nextPoint = pathNode.getPointAtLength(Math.min(t + 0.01, 1) * totalLen);
  const angle = Math.atan2(nextPoint.y - point.y, nextPoint.x - point.x) * 180 / Math.PI;
  airplane.attr("transform", `translate(${point.x},${point.y}) rotate(${angle})`);
  if (t < 1) requestAnimationFrame(tick);
}
```

**Meeting scene at map position:** Scale character SVGs to ~0.42 and translate to the destination's projected coordinates. Use two-layer `<g>` (outer for position, inner for `.show` opacity transition).

### Multi-leg flights
For transit stops (e.g. A → B → C), chain `drawFlightArc` + `animateAirplane` with setTimeout offsets. Remove previous airplane (`d3.select(".airplane").remove()` or `.classed("show", false)`) before starting next leg.

### Parallel flights (two characters)
When two characters fly simultaneously on different routes, use separate CSS classes for each path color (e.g. `.flight-path.girl { stroke: #ff6b9d }` and `.flight-path.boy { stroke: #64b5f6 }`). Give each airplane a hair-color indicator circle so they're distinguishable. Overlap the setTimeout timelines so both arrive at roughly the same time for the meeting scene.

### Pitfalls
- `d3.geoNaturalEarth1` projection: use `.scale(width / 5.5)` for full-world view
- Characters at scale 0.42 on a 1920px screen ≈ 100px tall — adjust `sc` for different viewport sizes
- Meeting scene position: offset from projected point (`cy - 30`) so characters appear above the city marker, not on it

## Troubleshooting

**Element disappeared after adding CSS animation**
→ Check if element has SVG `transform="translate(...)"` attribute. Use two-layer `<g>` pattern.

**Limb rotates from wrong point**
→ Set `transform-origin` to joint coordinate. Use filled shapes, not strokes.

**Animation plays once then snaps back**
→ Add `forwards` to animation: `animation: name 1s ease-out forwards;`

**Character looks "off" or proportions wrong**
→ Check layer order (back to front). Verify chibi proportions (large head, small body).

**Hair has gap between top and bangs**
→ Merge into single `<path>` shape. See "Hair design pitfalls" above.

**Hair looks like a hat**
→ Add jagged bottom edge to bangs. See "Hair design pitfalls" above.

**GitHub Pages not updating**
→ Hard refresh (Ctrl+Shift+R). Wait 1-2 minutes after push. Check repo settings → Pages is enabled.
