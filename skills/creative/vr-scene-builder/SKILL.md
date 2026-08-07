---
name: vr-scene-builder
description: "Build VR/360° scenes: A-Frame WebXR for interactive 3D, Blender+ffmpeg for 360° panoramas. Single-file HTML deliverables served locally."
version: 1.0.0
author: Hermes Agent
platforms: [windows, linux, macos]
metadata:
  hermes:
    tags: [vr, webxr, aframe, blender, 360-panorama, ffmpeg, creative]
    related_skills: [p5js, manim-video, comfyui]
---

# VR Scene Builder

Two complementary paths for VR content:
1. **A-Frame WebXR** — interactive 3D scenes as single HTML files, viewable in any browser + VR headset
2. **360° Panoramas** — static immersive environments via Blender render + ffmpeg processing

## Toolchain

| Tool | Install | Purpose |
|------|---------|---------|
| Node.js + npm | Already available | Local server for preview |
| http-server | `npm install --save-dev http-server` | Serve HTML over localhost (needed for WebXR) |
| Blender | `gsudo choco install blender -y` (348MB) | 3D modeling + equirectangular render |
| ffmpeg | Already available | 360° video stitching, format conversion |

## A-Frame WebXR Scenes

### Setup

```bash
mkdir -p ~/Desktop/vr-project && cd ~/Desktop/vr-project
npm init -y
npm install --save-dev http-server
mkdir -p assets
```

### Serve & Preview

```bash
cd ~/Desktop/vr-project
npx http-server -p 8080 -c-1 --cors
# Open http://localhost:8080 in browser
```

**Pitfall**: WebXR requires HTTPS or localhost. Opening HTML files directly won't work for VR mode.

### Core Pattern

```html
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <title>VR Scene</title>
  <script src="https://aframe.io/releases/1.4.0/aframe.min.js"></script>
</head>
<body>
  <a-scene>
    <a-sky color="#222244"></a-sky>
    <a-plane position="0 0 0" rotation="-90 0 0" width="30" height="30" color="#7BC8A4"></a-plane>
    <!-- Objects go here -->
    <a-light type="ambient" color="#bbb"></a-light>
    <a-light type="directional" color="#fff" intensity="0.6" position="0 1 1"></a-light>
    <a-entity camera look-controls wasd-controls position="0 1.6 0"></a-entity>
  </a-scene>
</body>
</html>
```

### Building Blocks

| Element | Usage |
|---------|-------|
| `<a-box>` | Cubes, walls, furniture |
| `<a-sphere>` | Orbs, planets, buttons |
| `<a-cylinder>` | Pillars, tubes |
| `<a-plane>` | Floor, walls, screens |
| `<a-sky>` | Background (color or equirectangular image) |
| `<a-gltf-model>` | Import 3D models from Blender |
| `<a-entity gltf-model="...">` | Alternative model loading |
| `<a-image>` | 2D images in 3D space |
| `<a-text>` | 3D text labels |
| `<a-light>` | Ambient, directional, point, spot |
| `<a-sound>` | Spatial audio |

### Animation

```html
<!-- Rotation -->
animation="property: rotation; to: 0 360 0; dur: 4000; loop: true; easing: linear"

<!-- Position bounce -->
animation="property: position; to: 0 2 -3; dur: 1000; dir: alternate; loop: true"

<!-- Color pulse -->
animation="property: material.color; to: #FF0000; dur: 2000; dir: alternate; loop: true"

<!-- Scale pop -->
animation__click="property: scale; startEvents: click; from: 1 1 1; to: 1.5 1.5 1.5; dur: 300"
```

### Interaction

```html
<!-- Clickable object -->
<a-box class="clickable" event-set__click="_event: click; color: #FF0"
       cursor="rayOrigin: mouse">

<!-- Gaze cursor (VR headset) -->
<a-entity camera look-controls>
  <a-cursor color="#fff" fuse="true" fuse-timeout="1500"></a-cursor>
</a-entity>
```

### Importing 3D Models

Export from Blender as glTF/GLB (recommended) or OBJ:

```html
<a-assets>
  <a-asset-item id="model" src="assets/scene.glb"></a-asset-item>
</a-assets>
<a-entity gltf-model="#model" position="0 0 -3" scale="2 2 2"></a-entity>
```

### VR Viewing

- **Desktop**: Open in Chrome, click VR goggles icon (bottom-right)
- **Phone VR**: Open URL on phone, insert into Cardboard-class viewer
- **Quest/Pico**: Use built-in browser, navigate to localhost (same WiFi) or deployed URL
- **Deploy**: Push to GitHub Pages for permanent URL accessible from any device

## 360° Panoramas

### Blender Equirectangular Render

Run Blender headless via Python script:

```bash
# Find Blender path on Windows
ls "/c/Program Files/Blender Foundation/"
# Typically: /c/Program Files/Blender Foundation/Blender 5.2/blender.exe

# Run script headless
"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" \
  --background --python render_360.py
```

Blender Python script for equirectangular render:

```python
import bpy

# Set render engine
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 128

# Set equirectangular panoramic camera
camera = bpy.data.objects.get('Camera') or bpy.data.cameras.new('Camera')
camera.data.type = 'PANO'
camera.data.panorama_type = 'EQUIRECTANGULAR'

# Render settings
scene.render.resolution_x = 4096
scene.render.resolution_y = 2048
scene.render.filepath = '//output_360.png'
scene.render.image_settings.file_format = 'PNG'

# Render
bpy.ops.render.render(write_still=True)
```

### Viewing 360° Images in A-Frame

```html
<a-sky src="assets/panorama.jpg" rotation="0 -90 0"></a-sky>
```

Image must be equirectangular (2:1 aspect ratio, typically 4096×2048 or 8192×4096).

### Hotspot Navigation

```html
<!-- Clickable hotspot that changes panorama -->
<a-entity position="0 1.6 -3"
  geometry="primitive: ring; radiusInner: 0.15; radiusOuter: 0.2"
  material="color: white; shader: flat"
  look-at="[camera]"
  class="clickable"
  event-set__click="_event: click; _target: a-sky; src: assets/room2.jpg">
</a-entity>
```

### ffmpeg for 360° Video

```bash
# Convert equirectangular video for VR playback
ffmpeg -i input_360.mp4 -c:v libx265 -crf 23 -c:a aac output_360.mp4

# Stitch multiple camera feeds into equirectangular (requires filter_complex)
ffmpeg -i cam1.mp4 -i cam2.mp4 -i cam3.mp4 -i cam4.mp4 \
  -filter_complex "[0:v][1:v][2:v][3:v]hstack=inputs=4" \
  -c:v libx265 stitched_360.mp4

# Add 360° metadata (needed for some players to recognize as VR)
# Use spatial-media-injector: pip install spatial-media
spatial-media -i --stereo none input.mp4
```

## Tips

- **Keep scenes lightweight** — no dedicated GPU means avoid heavy shaders, high-poly models, or many real-time lights
- **Use `<a-sky>` with equirectangular images** for instant immersive backgrounds without modeling
- **glTF > OBJ** — smaller file size, supports animations, native to A-Frame
- **Hot-reload**: `http-server -c-1` disables caching, so edits show immediately on refresh
- **Testing VR**: Chrome DevTools → toggle device toolbar → select VR device for quick iteration without headset
