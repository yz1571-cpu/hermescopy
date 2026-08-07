# Girl Character SVG Template (Chibi Style)

Blonde, blue-eyed girl — pairs with boy-character-template.md.

## Key features
- Low-profile blonde hair (#f0c040) that hugs the head (crown at y=40-47, NOT taller)
- Blue eyes (#4a90d9) with white sclera + iris + highlight
- Light blue dress (#a8d8ea) with pink ribbon accent (#ff85a2)
- Pink shoes (#ff85a2)
- Side hair strands to shoulders (stroke-width 7-8)

## CRITICAL: Hair crown height

User repeatedly rejects tall hair. The hair must be LOW — barely above the head ellipse:
- Hair back path: starts at y=40-48 (head top ≈ y=58)
- Front bangs: starts at y=43-56
- Side strands: stroke-width 7-8, ending at y=126

DO NOT use y=26-36 for crown — it looks like a hat and will be rejected.

## SVG Code (coordinate space ~120x250)

```html
<g transform="translate(100, 0)">
  <!-- Hair back - LOW volume, hugs head -->
  <path d="M32,74 Q28,64 33,54 Q42,48 55,47 Q68,48 77,54 Q82,64 78,74
           L80,118 Q78,126 74,122 L74,74 L36,74 L36,122 Q32,126 30,118Z"
        fill="#f0c040"/>

  <!-- Head -->
  <ellipse cx="55" cy="82" rx="22" ry="24" fill="#ffe8d0"/>

  <!-- Hair front - low bangs close to head, jagged edge -->
  <path d="M35,78 Q33,64 39,56 Q48,50 55,49 Q62,50 71,56 Q77,64 75,78
           L73,74 L70,78 L67,73 L64,77 L61,72 L58,76 L55,72
           L52,77 L49,73 L46,78 L43,73 L40,78 L37,74Z"
        fill="#f0c040"/>

  <!-- Side hair strands -->
  <path d="M35,78 Q30,100 33,126" stroke="#e0b030" stroke-width="7" fill="none" stroke-linecap="round"/>
  <path d="M75,78 Q80,100 77,126" stroke="#e0b030" stroke-width="7" fill="none" stroke-linecap="round"/>

  <!-- Hair shine -->
  <path d="M46,54 Q48,64 47,74" stroke="#ffe680" stroke-width="1.5" fill="none"/>
  <path d="M64,54 Q62,64 63,74" stroke="#ffe680" stroke-width="1.5" fill="none"/>

  <!-- Blue eyes (white sclera + blue iris + highlight) -->
  <ellipse cx="45" cy="83" rx="4" ry="5" fill="#fff"/>
  <ellipse cx="65" cy="83" rx="4" ry="5" fill="#fff"/>
  <ellipse cx="45" cy="84" rx="2.8" ry="3.5" fill="#4a90d9"/>
  <ellipse cx="65" cy="84" rx="2.8" ry="3.5" fill="#4a90d9"/>
  <circle cx="44" cy="82" r="1" fill="#fff"/>
  <circle cx="64" cy="82" r="1" fill="#fff"/>

  <!-- Eyelashes -->
  <path d="M40,78 Q45,76 50,78" stroke="#8b6914" stroke-width="1.2" fill="none" stroke-linecap="round"/>
  <path d="M60,78 Q65,76 70,78" stroke="#8b6914" stroke-width="1.2" fill="none" stroke-linecap="round"/>

  <!-- Blush -->
  <ellipse cx="39" cy="93" rx="5" ry="3" fill="#ffb3b3" opacity="0.5"/>
  <ellipse cx="71" cy="93" rx="5" ry="3" fill="#ffb3b3" opacity="0.5"/>

  <!-- Smile -->
  <path d="M47,96 Q55,103 63,96" stroke="#e74c3c" stroke-width="1.8" fill="none" stroke-linecap="round"/>

  <!-- Neck -->
  <rect x="50" y="104" width="10" height="10" fill="#ffe8d0"/>

  <!-- Dress (A-line) -->
  <path d="M35,114 L25,220 L85,220 L75,114 Q55,108 35,114Z" fill="#a8d8ea" stroke="#7bc0d8" stroke-width="1"/>

  <!-- Ribbon at neckline -->
  <path d="M48,114 L55,120 L62,114" stroke="#ff85a2" stroke-width="1.5" fill="none"/>
  <circle cx="55" cy="122" r="3" fill="#ff85a2"/>

  <!-- Left arm (reaching) -->
  <path d="M35,122 Q18,130 12,118" stroke="#ffe8d0" stroke-width="9" fill="none" stroke-linecap="round"/>
  <circle cx="11" cy="115" r="5.5" fill="#ffe8d0"/>

  <!-- Right arm (relaxed) -->
  <path d="M75,122 Q82,155 78,185" stroke="#ffe8d0" stroke-width="9" fill="none" stroke-linecap="round"/>

  <!-- Legs -->
  <rect x="38" y="220" width="11" height="25" rx="4" fill="#ffe8d0"/>
  <rect x="61" y="220" width="11" height="25" rx="4" fill="#ffe8d0"/>

  <!-- Shoes -->
  <ellipse cx="43" cy="248" rx="8" ry="4.5" fill="#ff85a2"/>
  <ellipse cx="67" cy="248" rx="8" ry="4.5" fill="#ff85a2"/>
</g>
```

## Differences from boy
| Feature | Boy | Girl |
|---------|-----|------|
| Hair color | #1a1a1a (black) | #f0c040 (blonde) |
| Hair style | Short jagged bangs | LOW crown + side strands |
| Eyes | Dark ellipse + highlight | White sclera + blue iris + highlight |
| Eyebrows | Dark stroke arcs | Light eyelash arcs (#8b6914) |
| Top | White shirt + collar | Blue dress + pink ribbon |
| Bottom | Dark pants (#2c3e50) | Bare legs (skin tone) |
| Shoes | Black (#333) | Pink (#ff85a2) |
| Skin tone | #ffe0bd | #ffe8d0 (slightly lighter) |
