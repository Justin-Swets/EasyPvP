"""EasyPvP logo, in the same fantasy-MMO style as EasyFish and EasyGather: writes two SVGs (icon-only avatar and
with wordmark) and renders PNGs with Edge.

Original artwork, no game assets: two crossed swords over a shield split in blue and red, between a blue and a red war
banner, on a battlefield at a fantasy sunset, inside the same bevelled bronze frame, with ruby and sapphire corner
gems. Lettering is Cinzel (SIL Open Font License, branding/fonts/OFL.txt), embedded in the SVG so it renders the same
anywhere.

Run from the repo root:  python branding/make_logo.py
"""
import base64
import math
import os
import subprocess
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
S = 1024            # design size; PNGs are downscaled from this for clean edges
IN = 50             # inner edge of the frame
HORIZON = 560

with open(os.path.join(HERE, "fonts", "Cinzel.ttf"), "rb") as f:
    FONT = base64.b64encode(f.read()).decode("ascii")


def sparkle(x, y, r, opacity, color="#fff4cc"):
    t = r * 0.2
    return (f'<path d="M{x},{y - r} Q{x + t},{y - t} {x + r},{y} Q{x + t},{y + t} {x},{y + r} '
            f'Q{x - t},{y + t} {x - r},{y} Q{x - t},{y - t} {x},{y - r}Z" fill="{color}" opacity="{opacity}"/>')


def sword(angle):
    """Point up from the crossing at the origin, turned by angle degrees."""
    return f'''<g transform="rotate({angle})">
      <path d="M0,-330 L34,-276 L30,120 L-30,120 L-34,-276 Z" fill="url(#steel)" stroke="#140806" stroke-width="10"
            stroke-linejoin="round"/>
      <path d="M0,-322 L0,118" stroke="#3e4658" stroke-width="6" opacity="0.7"/>
      <path d="M-20,-262 L-18,104" stroke="#ffffff" stroke-width="7" stroke-linecap="round" opacity="0.75"/>
      <rect x="-20" y="138" width="40" height="92" rx="8" fill="url(#leather)" stroke="#140806" stroke-width="8"/>
      <path d="M-19,160 L19,176 M-19,184 L19,200" stroke="#1e1208" stroke-width="6"/>
      <path d="M-104,112 Q0,96 104,112 Q118,134 100,150 Q0,136 -100,150 Q-118,134 -104,112 Z" fill="url(#brass)"
            stroke="#140806" stroke-width="8" stroke-linejoin="round"/>
      <circle cy="246" r="28" fill="url(#rivet)" stroke="#140806" stroke-width="8"/>
    </g>'''


def shield(x, y, k):
    """Split down the middle, blue and red, with a studded brass rim."""
    outline = "M0,-270 Q120,-206 232,-222 Q250,60 0,276 Q-250,60 -232,-222 Q-120,-206 0,-270 Z"
    inner = "M0,-222 Q104,-170 192,-178 Q202,42 0,222 Q-202,42 -192,-178 Q-104,-170 0,-222 Z"
    studs = "".join(f'<circle cx="{a}" cy="{b}" r="9" fill="url(#rivet)" stroke="#2a1504" stroke-width="3"/>'
                    for a, b in [(0, -246), (-212, -198), (212, -198), (-206, -30), (206, -30), (-122, 146), (122, 146)])
    return f'''<g transform="translate({x} {y}) scale({k})">
      <path d="{outline}" fill="url(#brass)" stroke="#140806" stroke-width="13" stroke-linejoin="round"/>
      <clipPath id="face"><path d="{inner}"/></clipPath>
      <g clip-path="url(#face)">
        <rect x="-220" y="-240" width="220" height="480" fill="url(#blue)"/>
        <rect x="0" y="-240" width="220" height="480" fill="url(#red)"/>
        <path d="M-220,-240 H220 V-120 Q0,-40 -220,-120 Z" fill="#ffffff" opacity="0.14"/>
        <rect x="-9" y="-240" width="18" height="480" fill="url(#brass)"/>
      </g>
      <path d="{inner}" fill="none" stroke="#140806" stroke-width="8" stroke-linejoin="round"/>
      {studs}
    </g>'''


def banner(x, ground, height, cloth, way):
    """A war banner on a pole, blowing to one side: way is 1 for right, -1 for left."""
    top = ground - height
    return f'''<g transform="translate({x} {top}) scale({way} 1)">
      <rect x="-8" y="0" width="16" height="{height}" rx="5" fill="url(#wood)" stroke="#140806" stroke-width="6"/>
      <path d="M8,22 Q60,2 104,26 T196,22 L160,86 L192,150 Q150,136 104,154 T8,150 Z" fill="url(#{cloth})"
            stroke="#140806" stroke-width="7" stroke-linejoin="round"/>
      <path d="M14,40 Q60,22 104,44 T172,42" fill="none" stroke="#ffffff" stroke-width="6" stroke-linecap="round" opacity="0.4"/>
      <path d="M0,-46 L18,-6 L0,6 L-18,-6 Z" fill="url(#brass)" stroke="#140806" stroke-width="6" stroke-linejoin="round"/>
    </g>'''


def svg(wordmark: bool) -> str:
    lift = 80 if wordmark else 0
    hz = HORIZON - lift
    cx, cy = 512, hz - 6 + (10 if wordmark else 40)    # where the swords cross

    rays = "".join(
        f'<path d="M512,{hz} L{512 + 900 * math.cos(math.radians(a - 3)):.0f},{hz - 900 * math.sin(math.radians(a - 3)):.0f} '
        f'L{512 + 900 * math.cos(math.radians(a + 3)):.0f},{hz - 900 * math.sin(math.radians(a + 3)):.0f} Z" '
        f'fill="#ffe2a8" opacity="0.07"/>'
        for a in (28, 52, 76, 104, 128, 152))

    # Mountains and pines on the horizon, leaving the sun open in the middle (same skyline as EasyFish)
    back = (f'<path d="M{IN},{hz} L{IN},{hz - 150} L140,{hz - 205} L230,{hz - 130} L300,{hz - 175} L380,{hz - 80} '
            f'L420,{hz} Z M{S - IN},{hz} L{S - IN},{hz - 140} L890,{hz - 195} L800,{hz - 120} L730,{hz - 165} '
            f'L650,{hz - 70} L610,{hz} Z" fill="#3a2a66"/>')
    front = (f'<path d="M{IN},{hz} L{IN},{hz - 90} L110,{hz - 120} L190,{hz - 70} L260,{hz - 95} L330,{hz - 30} '
             f'L360,{hz} Z M{S - IN},{hz} L{S - IN},{hz - 80} L910,{hz - 112} L840,{hz - 62} L770,{hz - 88} '
             f'L700,{hz - 26} L670,{hz} Z" fill="#1c1538"/>')
    pines = "".join(
        f'<path d="M{x},{hz - h} L{x + h * 0.28},{hz - h * 0.45} L{x + h * 0.18},{hz - h * 0.45} L{x + h * 0.34},{hz} '
        f'L{x - h * 0.34},{hz} L{x - h * 0.18},{hz - h * 0.45} L{x - h * 0.28},{hz - h * 0.45} Z" fill="#120d26"/>'
        for x, h in [(80, 150), (130, 110), (175, 135), (245, 95), (300, 70),
                     (944, 145), (895, 105), (850, 130), (780, 90), (725, 66)])

    # Meadow: a sunlit rise in the middle, darker toward the frame
    meadow = (f'<path d="M0,{hz + 4} Q256,{hz - 22} 512,{hz - 8} Q768,{hz - 22} {S},{hz + 4} V{S} H0 Z" '
              f'fill="url(#meadow)"/>'
              f'<path d="M0,{hz + 4} Q256,{hz - 22} 512,{hz - 8} Q768,{hz - 22} {S},{hz + 4}" fill="none" '
              f'stroke="#ffe1a0" stroke-width="5" opacity="0.55"/>')
    grass = "".join(
        f'<path d="M{x - 10},{y} Q{x - 6},{y - h * 0.6} {x - 18},{y - h} Q{x},{y - h * 0.5} {x + 4},{y} Z '
        f'M{x},{y} Q{x + 6},{y - h * 0.7} {x + 16},{y - h * 0.9} Q{x + 8},{y - h * 0.4} {x + 10},{y} Z" fill="#163e1a"/>'
        for x, y, h in [(120, hz + 190, 44), (210, hz + 230, 36), (830, hz + 200, 46), (905, hz + 240, 38),
                        (420, hz + 200, 30), (640, hz + 210, 32)])

    word = ""
    if wordmark:
        text = ('font-family="EP Cinzel" font-weight="900" font-size="150" text-anchor="middle" '
                f'textLength="700" lengthAdjust="spacingAndGlyphs" x="512" y="{S - 118}"')
        word = f'''
    <rect x="{IN}" y="{S - 300}" width="{S - 2 * IN}" height="{300 - IN}" fill="url(#shade)"/>
    <path d="M150,{S - 88} H874" stroke="url(#goldLine)" stroke-width="5"/>
    <path d="M512,{S - 100} l14,12 l-14,12 l-14,-12 Z" fill="#ffd25a" stroke="#2a1504" stroke-width="3"/>
    <text {text} fill="#ff9a2e" filter="url(#glow)" opacity="0.7">EasyPvP</text>
    <text {text} fill="#140a02" stroke="#140a02" stroke-width="26" stroke-linejoin="round" filter="url(#drop)">EasyPvP</text>
    <text {text} fill="#6e3a0a" transform="translate(0 6)">EasyPvP</text>
    <text {text} fill="url(#goldText)" stroke="#3a1f05" stroke-width="3">EasyPvP</text>
    <text {text} fill="url(#gloss)">EasyPvP</text>'''

    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{S}" height="{S}" viewBox="0 0 {S} {S}">
  <defs>
    <style>@font-face {{ font-family: "EP Cinzel"; font-weight: 400 900;
      src: url(data:font/ttf;base64,{FONT}) format("truetype"); }}</style>
    <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#0a1238"/>
      <stop offset="0.45" stop-color="#3a2a80"/>
      <stop offset="0.75" stop-color="#b33f7c"/>
      <stop offset="1" stop-color="#ff9a3c"/>
    </linearGradient>
    <linearGradient id="meadow" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#8a8a44"/>
      <stop offset="0.16" stop-color="#56602e"/>
      <stop offset="0.5" stop-color="#2c3a20"/>
      <stop offset="1" stop-color="#0c1408"/>
    </linearGradient>
    <radialGradient id="sun" cx="0.5" cy="0.5" r="0.5">
      <stop offset="0" stop-color="#fff7c8"/>
      <stop offset="0.55" stop-color="#ffcf5a"/>
      <stop offset="1" stop-color="#ff7a2a"/>
    </radialGradient>
    <radialGradient id="halo" cx="0.5" cy="0.5" r="0.5">
      <stop offset="0" stop-color="#ffb35a" stop-opacity="0.65"/>
      <stop offset="1" stop-color="#ff5aa0" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="blue" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#6fb2ff"/>
      <stop offset="0.45" stop-color="#2660d0"/>
      <stop offset="1" stop-color="#0c2260"/>
    </linearGradient>
    <linearGradient id="red" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#ff7a62"/>
      <stop offset="0.45" stop-color="#cc2424"/>
      <stop offset="1" stop-color="#560a10"/>
    </linearGradient>
    <linearGradient id="brass" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#fff0b0"/>
      <stop offset="0.45" stop-color="#e2a53a"/>
      <stop offset="1" stop-color="#7a4510"/>
    </linearGradient>
    <radialGradient id="rivet" cx="0.35" cy="0.3" r="0.7">
      <stop offset="0" stop-color="#fff6d0"/>
      <stop offset="1" stop-color="#a8691a"/>
    </radialGradient>
    <linearGradient id="wood" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#e0a868"/>
      <stop offset="0.45" stop-color="#9c5e2a"/>
      <stop offset="1" stop-color="#4a2810"/>
    </linearGradient>
    <linearGradient id="leather" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#8a5a36"/>
      <stop offset="1" stop-color="#2e1a0c"/>
    </linearGradient>
    <linearGradient id="steel" x1="0" y1="0" x2="1" y2="0">
      <stop offset="0" stop-color="#f4f8ff"/>
      <stop offset="0.5" stop-color="#a6b2c6"/>
      <stop offset="1" stop-color="#4a5468"/>
    </linearGradient>
    <linearGradient id="frameGold" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#fff2c0"/>
      <stop offset="0.25" stop-color="#f0b84a"/>
      <stop offset="0.6" stop-color="#9a5e18"/>
      <stop offset="0.8" stop-color="#d89a38"/>
      <stop offset="1" stop-color="#4a2a08"/>
    </linearGradient>
    <radialGradient id="ruby" cx="0.35" cy="0.3" r="0.8">
      <stop offset="0" stop-color="#ffe0dc"/>
      <stop offset="0.4" stop-color="#e83a3a"/>
      <stop offset="1" stop-color="#5a0810"/>
    </radialGradient>
    <radialGradient id="sapphire" cx="0.35" cy="0.3" r="0.8">
      <stop offset="0" stop-color="#e0eeff"/>
      <stop offset="0.4" stop-color="#3a7ae8"/>
      <stop offset="1" stop-color="#081c5a"/>
    </radialGradient>
    <linearGradient id="goldText" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#fffbe0"/>
      <stop offset="0.35" stop-color="#ffd760"/>
      <stop offset="0.7" stop-color="#e0901c"/>
      <stop offset="1" stop-color="#8e4e0a"/>
    </linearGradient>
    <linearGradient id="gloss" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#ffffff" stop-opacity="0.55"/>
      <stop offset="0.42" stop-color="#ffffff" stop-opacity="0.1"/>
      <stop offset="0.43" stop-color="#ffffff" stop-opacity="0"/>
    </linearGradient>
    <linearGradient id="goldLine" x1="0" y1="0" x2="1" y2="0">
      <stop offset="0" stop-color="#ffd25a" stop-opacity="0"/>
      <stop offset="0.5" stop-color="#ffd25a"/>
      <stop offset="1" stop-color="#ffd25a" stop-opacity="0"/>
    </linearGradient>
    <linearGradient id="shade" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#030a14" stop-opacity="0"/>
      <stop offset="0.4" stop-color="#030a14" stop-opacity="0.7"/>
      <stop offset="1" stop-color="#030a14" stop-opacity="0.92"/>
    </linearGradient>
    <filter id="glow" x="-20%" y="-50%" width="140%" height="200%"><feGaussianBlur stdDeviation="16"/></filter>
    <filter id="drop" x="-10%" y="-30%" width="120%" height="170%">
      <feDropShadow dx="0" dy="8" stdDeviation="7" flood-color="#000" flood-opacity="0.85"/>
    </filter>
    <clipPath id="inner"><rect x="{IN}" y="{IN}" width="{S - 2 * IN}" height="{S - 2 * IN}" rx="84"/></clipPath>
    <clipPath id="aboveGround"><rect x="0" y="0" width="{S}" height="{hz}"/></clipPath>
  </defs>

  <rect width="{S}" height="{S}" fill="#06080e"/>

  <!-- bevelled bronze frame -->
  <rect x="14" y="14" width="{S - 28}" height="{S - 28}" rx="116" fill="url(#frameGold)" stroke="#1a0e02" stroke-width="6"/>
  <rect x="26" y="26" width="{S - 52}" height="{S - 52}" rx="104" fill="none" stroke="#fff3c8" stroke-width="3" opacity="0.55"/>
  <rect x="{IN - 6}" y="{IN - 6}" width="{S - 2 * IN + 12}" height="{S - 2 * IN + 12}" rx="90" fill="#1a0e02"/>

  <g clip-path="url(#inner)">
    <rect width="{S}" height="{hz + 40}" fill="url(#sky)"/>
    {rays}
    <circle cx="512" cy="{hz}" r="360" fill="url(#halo)"/>
    <circle cx="512" cy="{hz + 12}" r="190" fill="url(#sun)" clip-path="url(#aboveGround)"/>
    {sparkle(200, 170 - lift * 0.4, 24, 0.95)}{sparkle(830, 240 - lift * 0.4, 17, 0.85)}{sparkle(300, 310 - lift * 0.4, 11, 0.7)}{sparkle(700, 140 - lift * 0.4, 9, 0.6)}
    {back}{front}{pines}
    {meadow}
    {grass}

    <!-- the two sides' banners -->
    {banner(150, hz + 170, 350, "blue", 1)}
    {banner(874, hz + 170, 350, "red", -1)}

    <!-- shield and crossed swords -->
    <ellipse cx="{cx}" cy="{hz + 236}" rx="230" ry="26" fill="#04120a" opacity="0.55"/>
    {shield(cx, cy, 0.92)}
    <g transform="translate({cx} {cy}) scale(0.98)">{sword(-45)}{sword(45)}</g>

    {sparkle(cx - 232, cy - 236, 26, 0.95)}{sparkle(cx + 236, cy - 228, 20, 0.9)}{sparkle(cx, cy - 6, 15, 0.8)}
    {word}
  </g>

  <!-- inner rim shadow, then corner gems -->
  <rect x="{IN}" y="{IN}" width="{S - 2 * IN}" height="{S - 2 * IN}" rx="84" fill="none" stroke="#000" stroke-width="10" opacity="0.45"/>
  {"".join(f'<g transform="translate({x} {y}) rotate(45)"><rect x="-24" y="-24" width="48" height="48" rx="6" fill="url(#frameGold)" stroke="#1a0e02" stroke-width="5"/><rect x="-14" y="-14" width="28" height="28" rx="4" fill="url(#{"sapphire" if x < 512 else "ruby"})" stroke="#140806" stroke-width="3"/></g>' for x, y in [(62, 62), (S - 62, 62), (62, S - 62), (S - 62, S - 62)])}
</svg>
'''


def render(name: str, wordmark: bool):
    svg_path = os.path.join(HERE, name + ".svg")
    with open(svg_path, "w", encoding="utf-8") as f:
        f.write(svg(wordmark))
    big = os.path.join(HERE, name + "-1024.png")
    subprocess.run([EDGE, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--virtual-time-budget=4000",
                    f"--window-size={S},{S}", f"--screenshot={big}", "file:///" + svg_path.replace("\\", "/")],
                   check=True, capture_output=True, timeout=90)
    img = Image.open(big).convert("RGB")
    assert img.size == (S, S), img.size
    for size in (512, 400):
        img.resize((size, size), Image.LANCZOS).save(os.path.join(HERE, f"{name}-{size}.png"), optimize=True)
    print(name, "-> SVG + PNG 1024/512/400")


if __name__ == "__main__":
    render("easypvp-logo", wordmark=False)
    render("easypvp-logo-wordmark", wordmark=True)
