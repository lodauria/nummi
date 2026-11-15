# Renders the Nummi mark (same geometry as lib/brand.dart) to PNG/ICO and writes SVG sources.
# Usage, from the app folder:  python branding/make_icons.py .   (needs Pillow)
import sys, os
from PIL import Image, ImageDraw
app = sys.argv[1]
GREEN=(0x0F,0x7C,0x67); ICONRING=(0xF3,0xC1,0x4E); WHITE=(255,255,255)
GOLD=(0xB8,0x86,0x0B); DARKRING=(0xE2,0xB3,0x42); MINT=(0x3F,0xD0,0xA7)
RING_R, RING_W, N_W = 45.6, 8.8, 8.4
STEM, LEG, TOP, SHOULDER, FOOT = 36.0, 66.0, 34.9, 48.0, 66.4

def render_icon(px, square=True, ss=8):
    S = px*ss
    im = Image.new('RGBA', (S,S), (0,0,0,0)); dr = ImageDraw.Draw(im)
    inset = S*0.04 if square else 0
    side = S - 2*inset
    dr.rounded_rectangle([inset, inset, S-inset-1, S-inset-1], radius=side*0.23, fill=GREEN)
    ratio = 0.588; d = side*ratio; o = inset + (side-d)/2
    draw_mark(dr, o, o, d, ICONRING, WHITE, hole=GREEN)
    return im.resize((px,px), Image.LANCZOS)

def draw_mark(dr, ox, oy, size, ring, letter, hole):
    k = size/100
    P = lambda x, y: (ox + x*k, oy + y*k)
    cx, cy = P(50,50); ro=(RING_R+RING_W/2)*k; ri=(RING_R-RING_W/2)*k
    dr.ellipse([cx-ro, cy-ro, cx+ro, cy+ro], fill=ring)
    dr.ellipse([cx-ri, cy-ri, cx+ri, cy+ri], fill=hole)
    w = N_W*k; h = w/2
    def capline(x, y0, y1):
        a = P(x, y0); b = P(x, y1)
        dr.rectangle([a[0]-h, a[1], a[0]+h, b[1]], fill=letter)
    capline(STEM, TOP, FOOT); capline(LEG, SHOULDER, FOOT)
    for (x,y) in [(STEM,TOP),(STEM,FOOT),(LEG,FOOT)]:
        q = P(x,y); dr.ellipse([q[0]-h, q[1]-h, q[0]+h, q[1]+h], fill=letter)
    # arch: annulus upper half, centre (51,48), radius 15
    ac = P((STEM+LEG)/2, SHOULDER); r = (LEG-STEM)/2*k
    ro2, ri2 = r+h, r-h
    dr.pieslice([ac[0]-ro2, ac[1]-ro2, ac[0]+ro2, ac[1]+ro2], 180, 360, fill=letter)
    dr.pieslice([ac[0]-ri2, ac[1]-ri2, ac[0]+ri2, ac[1]+ri2], 180, 360, fill=hole)

# Android legacy launcher PNGs (API < 26)
res = os.path.join(app, 'android/app/src/main/res')
for dpi, px in [('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:
    render_icon(px).save(os.path.join(res, f'mipmap-{dpi}', 'ic_launcher.png'), optimize=True)
# Windows icon
big = render_icon(256)
big.save(os.path.join(app, 'windows/runner/resources/app_icon.ico'), sizes=[(16,16),(24,24),(32,32),(48,48),(64,64),(128,128),(256,256)])
# Branding sources
b = os.path.join(app, 'branding'); os.makedirs(b, exist_ok=True)
render_icon(512, square=False).save(os.path.join(b, 'nummi-icon-512.png'), optimize=True)
hexc = lambda c: '#%02X%02X%02X' % c
def svg_mark(ring, letter, bg=None, ratio=1.0, radius=0):
    pad = (1-ratio)/2*100
    s = ratio
    bgel = f'<rect width="100" height="100" rx="{radius}" fill="{hexc(bg)}"/>' if bg else ''
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">{bgel}
  <g transform="translate({pad:.2f} {pad:.2f}) scale({s})" fill="none">
    <circle cx="50" cy="50" r="{RING_R}" stroke="{hexc(ring)}" stroke-width="{RING_W}"/>
    <path d="M36 66.4V34.9M36 48a15 15 0 0 1 30 0v18.4" stroke="{hexc(letter)}" stroke-width="{N_W}" stroke-linecap="round" stroke-linejoin="round"/>
  </g>
</svg>
'''
open(os.path.join(b,'nummi-mark.svg'),'w').write(svg_mark(GOLD,GREEN))
open(os.path.join(b,'nummi-mark-dark.svg'),'w').write(svg_mark(DARKRING,MINT))
open(os.path.join(b,'nummi-icon.svg'),'w').write(svg_mark(ICONRING,WHITE,bg=GREEN,ratio=0.588,radius=23))
print('ok')
