"""Draws two original flat illustrations (an owl and a kitten) for the
sample works, at 1000x1000 on white. Usage: draw_samples.py OUT_DIR"""
import sys
from PIL import Image, ImageDraw

out = sys.argv[1]
S = 1000


def owl():
    im = Image.new('RGB', (S, S), 'white')
    d = ImageDraw.Draw(im)
    body, belly, dark = (176, 120, 84), (243, 214, 170), (92, 58, 40)
    # ear tufts
    d.polygon([(250, 250), (330, 120), (400, 260)], fill=body)
    d.polygon([(750, 250), (670, 120), (600, 260)], fill=body)
    # body
    d.ellipse((200, 180, 800, 900), fill=body)
    d.ellipse((310, 470, 690, 860), fill=belly)
    # belly feathers
    for row, y in enumerate((560, 640, 720)):
        for i in range(3 - (row == 2)):
            x = 400 + i * 100 + (50 if row % 2 else 0)
            d.arc((x - 35, y - 30, x + 35, y + 30), 20, 160, fill=(214, 170, 120), width=14)
    # wings
    d.ellipse((150, 420, 300, 780), fill=dark)
    d.ellipse((700, 420, 850, 780), fill=dark)
    # eyes
    for cx in (390, 610):
        d.ellipse((cx - 115, 280, cx + 115, 510), fill='white')
        d.ellipse((cx - 115, 280, cx + 115, 510), outline=dark, width=18)
        d.ellipse((cx - 55, 340, cx + 55, 450), fill=(40, 30, 30))
        d.ellipse((cx - 20, 355, cx + 12, 387), fill='white')
    # beak
    d.polygon([(460, 470), (540, 470), (500, 560)], fill=(255, 176, 59))
    # feet
    for cx in (420, 580):
        for dx in (-30, 0, 30):
            d.ellipse((cx + dx - 18, 870, cx + dx + 18, 920), fill=(255, 176, 59))
    # branch
    d.rounded_rectangle((120, 895, 880, 950), radius=25, fill=(120, 84, 60))
    d.ellipse((800, 860, 900, 910), fill=(108, 197, 160))
    return im


def kitten():
    im = Image.new('RGB', (S, S), 'white')
    d = ImageDraw.Draw(im)
    fur, stripe, cream, ink = (255, 179, 102), (226, 128, 54), (255, 236, 210), (74, 47, 42)
    # ears
    d.polygon([(220, 360), (270, 110), (450, 280)], fill=fur)
    d.polygon([(780, 360), (730, 110), (550, 280)], fill=fur)
    d.polygon([(265, 320), (290, 180), (400, 285)], fill=(255, 150, 170))
    d.polygon([(735, 320), (710, 180), (600, 285)], fill=(255, 150, 170))
    # head
    d.ellipse((160, 220, 840, 860), fill=fur)
    # forehead stripes
    for x0, w in ((440, 36), (482, 36), (524, 36)):
        d.rounded_rectangle((x0, 240, x0 + w, 360), radius=18, fill=stripe)
    # side stripes
    for y in (500, 570):
        d.rounded_rectangle((160, y, 260, y + 32), radius=16, fill=stripe)
        d.rounded_rectangle((740, y, 840, y + 32), radius=16, fill=stripe)
    # muzzle
    d.ellipse((350, 560, 650, 790), fill=cream)
    # eyes
    for cx in (360, 640):
        d.ellipse((cx - 70, 430, cx + 70, 580), fill=ink)
        d.ellipse((cx - 30, 450, cx + 5, 490), fill='white')
    # cheeks
    d.ellipse((215, 590, 315, 660), fill=(255, 140, 160))
    d.ellipse((685, 590, 785, 660), fill=(255, 140, 160))
    # nose and mouth
    d.polygon([(470, 610), (530, 610), (500, 645)], fill=(232, 86, 108))
    d.arc((430, 620, 500, 690), 10, 170, fill=ink, width=14)
    d.arc((500, 620, 570, 690), 10, 170, fill=ink, width=14)
    return im


owl().save(f'{out}/owl.png')
kitten().save(f'{out}/kitten.png')
print('ok')
