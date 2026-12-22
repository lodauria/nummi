# Builds the Google Play graphics: store icon, feature graphics and captioned phone screenshots.
# Usage, from the app folder:  python store/make_graphics.py <captures>   (needs Pillow)
# <captures> holds en/ and it/ with 1080-wide emulator captures of a debug build in demo mode,
# named as in CAPTIONS (e.g. en/1_operations.png); see store/README.md.
import os, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(APP, 'store')
FONT = os.path.join(APP, 'assets/fonts/Outfit-Variable.ttf')

GREEN = (0x0F, 0x7C, 0x67); ICONRING = (0xF3, 0xC1, 0x4E); WHITE = (255, 255, 255)
GOLD = (0xB8, 0x86, 0x0B); INK = (0x14, 0x20, 0x1C)
BACKDROP = (0xDF, 0xED, 0xE7)  # light green behind the captioned screenshots
DEMO_BANNER = (246, 232, 206)  # background of the "Demo mode" strip, removed from the captures

# Mark geometry, as in branding/make_icons.py and lib/brand.dart.
RING_R, RING_W, N_W = 45.6, 8.8, 8.4
STEM, LEG, TOP, SHOULDER, FOOT = 36.0, 66.0, 34.9, 48.0, 66.4

CAPTIONS = {
    'en': {
        '1_operations': 'All your expenses and income,\nday by day',
        '2_calculator': 'Add an expense in seconds,\nwith the calculator',
        '3_overview_year': 'See where your money goes,\nmonth by month and by year',
        '4_category': 'Every category in detail',
        '5_reports': 'What comes in, what goes out,\nwhat you save',
        '6_pin': 'Encrypted on your phone.\nNo account, no ads.',
    },
    'it': {
        '1_operations': 'Spese ed entrate,\ngiorno per giorno',
        '2_calculator': 'Una spesa in pochi secondi,\ncon la calcolatrice',
        '3_overview_year': 'Dove vanno i tuoi soldi,\nmese per mese e anno per anno',
        '4_category': 'Ogni categoria nel dettaglio',
        '5_reports': 'Quanto entra, quanto esce,\nquanto risparmi',
        '6_pin': 'Cifrati sul tuo telefono.\nNiente account, niente pubblicità.',
    },
}
TAGLINES = {
    'en': 'Know where your money goes,\nand keep it to yourself.',
    'it': 'Sai dove vanno i tuoi soldi,\ne lo sai solo tu.',
}
PLAY_LANG = {'en': 'en-US', 'it': 'it-IT'}


def font(size, weight):
    f = ImageFont.truetype(FONT, size)
    f.set_variation_by_axes([weight])
    return f


def draw_mark(dr, ox, oy, size, ring, letter, hole):
    k = size / 100
    P = lambda x, y: (ox + x * k, oy + y * k)
    cx, cy = P(50, 50); ro = (RING_R + RING_W / 2) * k; ri = (RING_R - RING_W / 2) * k
    dr.ellipse([cx - ro, cy - ro, cx + ro, cy + ro], fill=ring)
    dr.ellipse([cx - ri, cy - ri, cx + ri, cy + ri], fill=hole)
    w = N_W * k; h = w / 2
    for x, y0, y1 in [(STEM, TOP, FOOT), (LEG, SHOULDER, FOOT)]:
        a = P(x, y0); b = P(x, y1)
        dr.rectangle([a[0] - h, a[1], a[0] + h, b[1]], fill=letter)
    for x, y in [(STEM, TOP), (STEM, FOOT), (LEG, FOOT)]:
        q = P(x, y); dr.ellipse([q[0] - h, q[1] - h, q[0] + h, q[1] + h], fill=letter)
    ac = P((STEM + LEG) / 2, SHOULDER); r = (LEG - STEM) / 2 * k
    for rr, fill in [(r + h, letter), (r - h, hole)]:
        dr.pieslice([ac[0] - rr, ac[1] - rr, ac[0] + rr, ac[1] + rr], 180, 360, fill=fill)


def store_icon(path, px=512, ss=4):
    # Full square: Google Play applies its own rounded mask.
    S = px * ss
    im = Image.new('RGB', (S, S), GREEN)
    d = S * 0.588
    draw_mark(ImageDraw.Draw(im), (S - d) / 2, (S - d) / 2, d, ICONRING, WHITE, GREEN)
    im.resize((px, px), Image.LANCZOS).save(path, optimize=True)


def feature_graphic(path, tagline, ss=2):
    W, H = 1024 * ss, 500 * ss
    im = Image.new('RGB', (W, H), GREEN)
    dr = ImageDraw.Draw(im)
    mark = 250 * ss
    x0 = 110 * ss; y0 = (H - mark) // 2
    draw_mark(dr, x0, y0, mark, ICONRING, WHITE, GREEN)
    tx = x0 + mark + 60 * ss
    word = font(150 * ss, 600)
    dr.text((tx, y0 - 10 * ss), 'nummi', font=word, fill=WHITE)
    dr.multiline_text((tx + 6 * ss, y0 + 175 * ss), tagline, font=font(36 * ss, 400), fill=(0xD9, 0xF2, 0xEB), spacing=10 * ss)
    im.resize((1024, 500), Image.LANCZOS).save(path, optimize=True)


def remove_demo_banner(im):
    w, h = im.size
    rows = [y for y in range(h) if im.getpixel((2, y)) == DEMO_BANNER and im.getpixel((w - 3, y)) == DEMO_BANNER]
    if not rows:
        return im
    top, bottom = rows[0], rows[-1] + 1
    out = Image.new('RGB', (w, h - (bottom - top)))
    out.paste(im.crop((0, 0, w, top)), (0, 0))
    out.paste(im.crop((0, bottom, w, h)), (0, top))
    return out


def screenshot(src, path, caption, W=1080, H=1920):
    shot = remove_demo_banner(Image.open(src).convert('RGB'))
    canvas = Image.new('RGB', (W, H), BACKDROP)
    dr = ImageDraw.Draw(canvas)
    cap = font(64, 600)
    dr.rounded_rectangle([W / 2 - 40, 110, W / 2 + 40, 122], radius=6, fill=GOLD)
    dr.multiline_text((W / 2, 175), caption, font=cap, fill=INK, anchor='ma', align='center', spacing=18)
    # Phone screen: scaled, rounded, with a soft shadow, running off the bottom edge.
    sw = 840; sh = round(shot.height * sw / shot.width)
    shot = shot.resize((sw, sh), Image.LANCZOS)
    top = 430; left = (W - sw) // 2
    mask = Image.new('L', (sw, sh), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, sw - 1, sh - 1], radius=48, fill=255)
    shadow = Image.new('L', (W, H), 0)
    ImageDraw.Draw(shadow).rounded_rectangle([left, top + 12, left + sw, top + sh + 12], radius=48, fill=90)
    shadow = shadow.filter(ImageFilter.GaussianBlur(28))
    canvas.paste(Image.new('RGB', (W, H), (0x7F, 0x9A, 0x90)), (0, 0), shadow)
    canvas.paste(shot, (left, top), mask)
    ImageDraw.Draw(canvas).rounded_rectangle([left - 1, top - 1, left + sw, top + sh], radius=49, outline=(0xB9, 0xC9, 0xC2), width=2)
    canvas.save(path, optimize=True)


def main(captures):
    gfx = os.path.join(OUT, 'graphics'); os.makedirs(gfx, exist_ok=True)
    store_icon(os.path.join(gfx, 'icon-512.png'))
    for lang, tagline in TAGLINES.items():
        feature_graphic(os.path.join(gfx, f'feature-graphic-{PLAY_LANG[lang]}.png'), tagline)
    for lang, caps in CAPTIONS.items():
        dst = os.path.join(OUT, 'screenshots', PLAY_LANG[lang]); os.makedirs(dst, exist_ok=True)
        for i, (name, caption) in enumerate(caps.items(), 1):
            screenshot(os.path.join(captures, lang, name + '.png'), os.path.join(dst, f'{i:02d}.png'), caption)


if __name__ == '__main__':
    main(sys.argv[1])
