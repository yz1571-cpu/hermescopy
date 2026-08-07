# Working Boy Character Template

Chibi-style boy character with black hair, white shirt, long dark pants. Proven layout that renders correctly across browsers.

## Character SVG structure

```html
<svg width="300" height="360" viewBox="0 0 300 360">
  <!-- 1. Sparkles (decorative, outside character) -->
  <circle class="sparkle" cx="70" cy="20" r="3" fill="#ffd700"/>

  <!-- 2. Heart above head (outside character, separate animation) -->
  <g class="heart-above">
    <path d="M150,30 C150,22 140,15 133,22 C126,29 133,40 150,50 C167,40 174,29 167,22 C160,15 150,22 150,30Z" fill="#ff6b9d"/>
  </g>

  <!-- 3. Character group (slide-in animation) -->
  <g class="person-group">
    <g class="body-sway">

      <!-- Hair back (behind head, covers back of skull) -->
      <ellipse cx="150" cy="74" rx="30" ry="32" fill="#1a1a1a"/>

      <!-- Ears (drawn before head so head overlaps) -->
      <ellipse cx="120" cy="84" rx="6" ry="9" fill="#ffd5a0" stroke="#e8b878" stroke-width="1"/>
      <ellipse cx="180" cy="84" rx="6" ry="9" fill="#ffd5a0" stroke="#e8b878" stroke-width="1"/>

      <!-- Head -->
      <ellipse cx="150" cy="82" rx="28" ry="30" fill="#ffe0bd"/>

      <!-- Hair (SINGLE path: top + jagged bangs, no gap) -->
      <path d="M122,80 Q120,60 128,48 Q138,42 150,42 Q162,42 172,48 Q180,60 178,80
               L176,76 L172,80 L168,74 L164,79 L160,73 L156,78 L152,72
               L148,78 L144,73 L140,79 L136,74 L132,80 L128,74 L124,80 Z"
            fill="#1a1a1a"/>
      <!-- Hair texture strands (stroke lines on top of fill) -->
      <path d="M150,42 Q149,52 150,65" stroke="#2a2a2a" stroke-width="1.5" fill="none"/>
      <path d="M140,44 Q139,54 137,66" stroke="#2a2a2a" stroke-width="1" fill="none"/>
      <path d="M160,44 Q161,54 163,66" stroke="#2a2a2a" stroke-width="1" fill="none"/>
      <path d="M132,48 Q130,58 129,72" stroke="#2a2a2a" stroke-width="1" fill="none"/>
      <path d="M168,48 Q170,58 171,72" stroke="#2a2a2a" stroke-width="1" fill="none"/>

      <!-- Blush -->
      <ellipse cx="133" cy="93" rx="6" ry="3.5" fill="#ffb3b3" opacity="0.4"/>
      <ellipse cx="167" cy="93" rx="6" ry="3.5" fill="#ffb3b3" opacity="0.4"/>

      <!-- Eyes -->
      <ellipse cx="138" cy="83" rx="3.5" ry="4.5" fill="#222"/>
      <ellipse cx="162" cy="83" rx="3.5" ry="4.5" fill="#222"/>
      <circle cx="139.5" cy="81" r="1.5" fill="#fff"/>
      <circle cx="163.5" cy="81" r="1.5" fill="#fff"/>

      <!-- Eyebrows -->
      <path d="M132,75 Q138,72 144,75" stroke="#1a1a1a" stroke-width="2" fill="none" stroke-linecap="round"/>
      <path d="M156,75 Q162,72 168,75" stroke="#1a1a1a" stroke-width="2" fill="none" stroke-linecap="round"/>

      <!-- Smile -->
      <path d="M142,96 Q150,103 158,96" stroke="#e74c3c" stroke-width="2" fill="none" stroke-linecap="round"/>

      <!-- Neck -->
      <rect x="145" y="110" width="10" height="12" fill="#ffe0bd"/>

      <!-- Body (white shirt) -->
      <path d="M122,122 L118,225 L182,225 L178,122 Q150,115 122,122Z" fill="#f5f5f5" stroke="#ddd" stroke-width="1"/>
      <path d="M136,122 L150,136 L164,122" stroke="#ccc" stroke-width="2" fill="none"/>

      <!-- Left arm (static, hanging) -->
      <path d="M122,130 Q112,170 115,205" stroke="#ffe0bd" stroke-width="12" fill="none" stroke-linecap="round"/>
      <circle cx="115" cy="207" r="7" fill="#ffe0bd"/>

      <!-- Right arm (animated, raises up) -->
      <g class="arm-right">
        <path d="M178,130 Q195,135 198,108" stroke="#ffe0bd" stroke-width="12" fill="none" stroke-linecap="round"/>
        <circle cx="199" cy="105" r="7" fill="#ffe0bd"/>

        <!-- CRITICAL: Two-layer pattern for bouquet -->
        <g transform="translate(199, 62)">
          <g class="bouquet-inner">
            <!-- wrapping + flowers here -->
          </g>
        </g>
      </g>

      <!-- Long pants -->
      <rect x="130" y="225" width="16" height="50" rx="5" fill="#2c3e50"/>
      <rect x="154" y="225" width="16" height="50" rx="5" fill="#2c3e50"/>

      <!-- Shoes -->
      <ellipse cx="138" cy="278" rx="11" ry="6" fill="#333"/>
      <ellipse cx="162" cy="278" rx="11" ry="6" fill="#333"/>
    </g>
  </g>
</svg>
```

## CSS animations

```css
.person-group {
  opacity: 0;
  animation: slideIn 1.5s ease-out 0.5s forwards;
}
@keyframes slideIn {
  0% { transform: translateX(-150px); opacity: 0; }
  100% { transform: translateX(0); opacity: 1; }
}

.arm-right {
  transform-origin: 175px 135px;
  animation: raiseArm 0.8s ease-out 2.2s forwards;
}
@keyframes raiseArm {
  0% { transform: rotate(0deg); }
  100% { transform: rotate(-45deg); }
}

.bouquet-inner {
  opacity: 0;
  animation: popIn 0.6s cubic-bezier(0.175, 0.885, 0.32, 1.275) 2.8s forwards;
}
@keyframes popIn {
  0% { opacity: 0; transform: scale(0); }
  100% { opacity: 1; transform: scale(1); }
}

.body-sway {
  transform-origin: 150px 280px;
  animation: sway 3s ease-in-out 2s infinite alternate;
}
@keyframes sway {
  0% { transform: rotate(-1.5deg); }
  100% { transform: rotate(1.5deg); }
}
```

## Key coordinates

| Element | Center/Origin |
|---------|---------------|
| Head | (150, 82) r=28 |
| Left eye | (138, 83) |
| Right eye | (162, 83) |
| Left ear | (120, 84) |
| Right ear | (180, 84) |
| Neck | (150, 110-122) |
| Shoulder (arm pivot) | y=130 |
| Arm-right pivot | (175, 135) |
| Body sway pivot | (150, 280) |
| Bouquet position | translate(199, 62) |

## Customization points

- **Hair color**: change `#1a1a1a` to any color
- **Shirt color**: change `#f5f5f5`
- **Pants color**: change `#2c3e50`
- **Shoe color**: change `#333`
- **Bangs style**: modify the bangs `<path>` d-attribute
- **Arm angle**: change `rotate(-45deg)` in raiseArm keyframe
