import sys
from PIL import Image, ImageDraw, ImageFont
# stack.py out cols "label=file" ... : the pictures under captions, `cols` in a row.
F = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 40)
out, cols = sys.argv[1], int(sys.argv[2])
cells = []
for a in sys.argv[3:]:
    t, f = a.split("=", 1)
    box = None
    if "|" in f:
        f, b = f.split("|"); box = [int(v) for v in b.split(",")]
    im = Image.open(f).convert("RGB")
    if box:
        x, y, w, h, s = box
        im = im.crop((x, y, x + w, y + h)).resize((w * s, h * s), Image.NEAREST)
    cells.append((t, im))
W = max(i.width for _, i in cells); H = max(i.height for _, i in cells); B = 64; G = 10
rows = (len(cells) + cols - 1) // cols
S = Image.new("RGB", (cols * W + (cols - 1) * G, rows * (H + B)), (24, 24, 28))
d = ImageDraw.Draw(S)
for n, (t, i) in enumerate(cells):
    x, y = (n % cols) * (W + G), (n // cols) * (H + B)
    d.text((x + 20, y + 8), t, font=F, fill=(240, 236, 224))
    S.paste(i, (x, y + B))
S.save(out); print(out, S.size)
