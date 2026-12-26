"""Açılış görseli çizim yardımcıları: yazıyı eğriye çevirme, logo (sandık) çizimi, hemisikl, harita."""
import json, math
import uharfbuzz as hb
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen

W = 2732
CX = CY = W / 2


def _otf(woff, out):
    f = TTFont(woff); f.flavor = None; f.save(out); return out


class Font:
    def __init__(self, path, variations=None):
        self.face = hb.Face(open(path, 'rb').read())
        self.font = hb.Font(self.face)
        if variations:
            self.font.set_variations(variations)
        self.upem = self.face.upem

    def _shape(self, text):
        buf = hb.Buffer(); buf.add_str(text); buf.guess_segment_properties()
        buf.language = 'tr'
        hb.shape(self.font, buf, {"kern": True, "liga": False})
        return list(zip(buf.glyph_infos, buf.glyph_positions))

    def width(self, text, size, tracking=0):
        g = self._shape(text); s = size / self.upem
        return sum(p.x_advance for _, p in g) * s + tracking * (len(g) - 1)

    def path(self, text, size, x, y, anchor='middle', tracking=0):
        """Yazıyı tek bir SVG yol verisine çevirir. y = taban çizgisi."""
        g = self._shape(text); s = size / self.upem
        w = sum(p.x_advance for _, p in g) * s + tracking * (len(g) - 1)
        cur = x - (w / 2 if anchor == 'middle' else w if anchor == 'end' else 0)
        d = []
        for info, pos in g:
            pen = SVGPathPen(None, ntos=lambda v: ('%.1f' % v).rstrip('0').rstrip('.'))
            tp = TransformPen(pen, (s, 0, 0, -s, cur + pos.x_offset * s, y - pos.y_offset * s))
            self.font.draw_glyph_with_pen(info.codepoint, tp)
            d.append(pen.getCommands())
            cur += pos.x_advance * s + tracking
        return ''.join(d), w


_FONTS = {}
def font(name):
    if name in _FONTS: return _FONTS[name]
    I = '/usr/share/fonts/opentype/inter/InterDisplay-%s.otf'
    G = '/usr/share/fonts/truetype/google-fonts/'
    table = {
        'kurul-b': lambda: Font(_otf('kurul-700.woff', 'kurul-700.otf')),
        'kurul-r': lambda: Font(_otf('kurul-400.woff', 'kurul-400.otf')),
        'inter-xb': lambda: Font(I % 'ExtraBold'), 'inter-b': lambda: Font(I % 'Bold'),
        'inter-sb': lambda: Font(I % 'SemiBold'), 'inter-m': lambda: Font(I % 'Medium'),
        'inter-r': lambda: Font(I % 'Regular'),
        'cardo-b': lambda: Font(G + 'ofl/cardo/Cardo-Bold.ttf'), 'cardo-r': lambda: Font(G + 'ofl/cardo/Cardo-Regular.ttf'),
        'mont-b': lambda: Font(G + 'ofl/montserrat/Montserrat[wght].ttf', {'wght': 700}),
        'mont-sb': lambda: Font(G + 'ofl/montserrat/Montserrat[wght].ttf', {'wght': 600}),
        'mont-m': lambda: Font(G + 'ofl/montserrat/Montserrat[wght].ttf', {'wght': 500}),
    }
    _FONTS[name] = table[name]()
    return _FONTS[name]


def text(s, fname, size, x, y, fill='#fff', anchor='middle', tracking=0, extra=''):
    d, w = font(fname).path(s, size, x, y, anchor, tracking)
    return f'<path d="{d}" fill="{fill}" {extra}/>', w


def fit(s, fname, maxw, size, tracking=0):
    """Genişlik maxw'yi aşıyorsa punto küçültülür."""
    w = font(fname).width(s, size, tracking)
    return size if w <= maxw else size * maxw / w


def star(cx, cy, r, fill='#fff', rot=-90):
    pts = []
    for i in range(10):
        a = math.radians(rot + i * 36); rr = r if i % 2 == 0 else r * 0.42
        pts.append(f'{cx + rr * math.cos(a):.1f},{cy + rr * math.sin(a):.1f}')
    return f'<polygon points="{" ".join(pts)}" fill="{fill}" stroke="{fill}" stroke-width="{r*0.12:.1f}" stroke-linejoin="round"/>'


EMBLEM_DEFS = '''
<linearGradient id="emBody" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F2EEE6"/><stop offset="1" stop-color="#D6CEBF"/></linearGradient>
<linearGradient id="emLid" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#F1EDE6"/></linearGradient>
<linearGradient id="emPaper" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#ECE8E0"/></linearGradient>
<linearGradient id="emBand" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#A48CFF"/><stop offset="1" stop-color="#6A4BE6"/></linearGradient>
<linearGradient id="emRing" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#A48CFF"/><stop offset="1" stop-color="#6A4BE6"/></linearGradient>
<filter id="emShadow" x="-30%" y="-30%" width="160%" height="170%"><feGaussianBlur in="SourceAlpha" stdDeviation="9"/><feOffset dy="12"/><feComponentTransfer><feFuncA type="linear" slope=".45"/></feComponentTransfer><feMerge><feMergeNode/><feMergeNode in="SourceGraphic"/></feMerge></filter>
'''


def emblem(cx, cy, scale, shadow=True, signal=True):
    """Sandık logosu. 600'lük çizim alanında merkez (300,305). cx,cy: hedef merkez."""
    sig = '''
  <circle cx="383" cy="228" r="14" fill="#E5484D"/>
  <path d="M383 183 A45 45 0 0 1 428 228" fill="none" stroke="#E5484D" stroke-width="13" stroke-linecap="round"/>
  <path d="M383 143 A85 85 0 0 1 468 228" fill="none" stroke="#E5484D" stroke-opacity=".55" stroke-width="13" stroke-linecap="round"/>''' if signal else ''
    return f'''<g transform="translate({cx:.1f} {cy:.1f}) scale({scale}) translate(-300 -305)" {'filter="url(#emShadow)"' if shadow else ''}>{sig}
  <g transform="rotate(-8 295 225)">
    <rect x="230" y="150" width="130" height="170" rx="10" fill="url(#emPaper)"/>
    <rect x="246" y="170" width="98" height="9" rx="4.5" fill="#C9C0AE"/>
    <rect x="246" y="191" width="68" height="9" rx="4.5" fill="#C9C0AE"/>
    <circle cx="296" cy="252" r="35" fill="none" stroke="url(#emRing)" stroke-width="9"/>
    <path d="M279 253 L291 266 L315 238" fill="none" stroke="url(#emRing)" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>
  </g>
  <path d="M180 318 L420 318 L407 448 Q405 465 388 465 L212 465 Q195 465 193 448 Z" fill="url(#emBody)"/>
  <rect x="168" y="288" width="264" height="36" rx="11" fill="url(#emLid)"/>
  <rect x="230" y="300" width="140" height="12" rx="6" fill="#141B3C"/>
  <rect x="207" y="366" width="186" height="52" rx="10" fill="url(#emBand)"/>
  {star(300, 393, 19)}
</g>'''


def hemicycle(cx, cy, radii, r, gap, color_fn):
    out = []
    for ri, R in enumerate(radii):
        n = int(math.pi * R / (2 * r + gap))
        for i in range(n):
            t = (i + .5) / n
            a = math.pi - t * math.pi
            x, y = cx + R * math.cos(a), cy - R * math.sin(a)
            fill, op = color_fn(t, ri, len(radii))
            out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="{fill}" fill-opacity="{op:.2f}"/>')
    return ''.join(out)


def lerp_color(c1, c2, t):
    a = [int(c1[i:i + 2], 16) for i in (1, 3, 5)]; b = [int(c2[i:i + 2], 16) for i in (1, 3, 5)]
    return '#%02x%02x%02x' % tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def harita():
    return json.load(open('harita.json'))


def svg(body, defs=''):
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {W}" width="{W}" height="{W}">
<defs>{EMBLEM_DEFS}{defs}</defs>
{body}
</svg>'''
